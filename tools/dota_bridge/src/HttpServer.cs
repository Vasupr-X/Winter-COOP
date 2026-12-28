using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

namespace WinterCoop.DotaBridge
{
    public sealed class HttpServer : IDisposable
    {
        private const int MAX_HEADER_BYTES = 32768;
        private const int MAX_BODY_BYTES = 2 * 1024 * 1024;
        private const int MAX_CONCURRENT_CLIENTS = 32;
        private const int HEADER_DEADLINE_MS = 5000;
        private const int BODY_DEADLINE_MS = 10000;
        private const int SOCKET_TIMEOUT_MS = 10000;

        private sealed class HttpRequest
        {
            public string Method;
            public string RawTarget;
            public string Path;
            public Dictionary<string, string> QueryRaw;
            public Dictionary<string, string> Headers;
            public byte[] Body;
            public string ClientIp;
        }

        private readonly BridgeConfig _config;
        private readonly SecurityManager _security;
        private readonly LeaseQueue _leases;
        private readonly KillSwitch _killSwitch;
        private readonly DotaControl _dota;
        private readonly CaptureManager _capture;
        private readonly InputController _input;
        private readonly object _consoleLock = new object();
        private readonly SemaphoreSlim _clientSlots = new SemaphoreSlim(MAX_CONCURRENT_CLIENTS, MAX_CONCURRENT_CLIENTS);

        private TcpListener _listener;
        private Thread _acceptThread;
        private volatile bool _running;

        public HttpServer(
            BridgeConfig config,
            SecurityManager security,
            LeaseQueue leases,
            KillSwitch killSwitch,
            DotaControl dota,
            CaptureManager capture,
            InputController input)
        {
            _config = config;
            _security = security;
            _leases = leases;
            _killSwitch = killSwitch;
            _dota = dota;
            _capture = capture;
            _input = input;
        }

        public void Start()
        {
            if (_running) return;
            _listener = new TcpListener(_security.ValidatedBindIp, _config.Port);
            _listener.Start(64);
            _running = true;

            _acceptThread = new Thread(new ThreadStart(AcceptLoop));
            _acceptThread.IsBackground = true;
            _acceptThread.Name = "WcHttpAccept";
            _acceptThread.Start();
        }

        public void Stop()
        {
            _running = false;
            try { if (_listener != null) _listener.Stop(); } catch { }
            if (_acceptThread != null)
            {
                try { _acceptThread.Join(2000); } catch { }
            }
        }

        public void Dispose()
        {
            Stop();
        }

        private void AcceptLoop()
        {
            while (_running)
            {
                TcpClient client = null;
                try
                {
                    client = _listener.AcceptTcpClient();
                }
                catch (SocketException)
                {
                    if (!_running) break;
                    continue;
                }
                catch (ObjectDisposedException)
                {
                    break;
                }
                catch
                {
                    if (!_running) break;
                    continue;
                }

                if (!_clientSlots.Wait(0))
                {
                    try { client.Close(); } catch { }
                    continue;
                }

                TcpClient captured = client;
                try
                {
                    ThreadPool.QueueUserWorkItem(delegate(object state)
                    {
                        HandleClient(captured);
                    });
                }
                catch
                {
                    _clientSlots.Release();
                    try { captured.Close(); } catch { }
                }
            }
        }

        private void HandleClient(TcpClient client)
        {
            Stopwatch sw = Stopwatch.StartNew();
            string clientIp = "unknown";
            string routeLabel = "-";
            string methodLabel = "-";
            int statusCode = 500;
            string leaseLog = "-";

            try
            {
                using (client)
                {
                    client.NoDelay = true;
                    client.ReceiveTimeout = SOCKET_TIMEOUT_MS;
                    client.SendTimeout = SOCKET_TIMEOUT_MS;

                    IPEndPoint remote = client.Client.RemoteEndPoint as IPEndPoint;
                    if (remote == null || !_security.IsPeerAllowed(remote.Address))
                    {
                        clientIp = remote != null ? remote.Address.ToString() : "null";
                        statusCode = 403;
                        LogAudit(clientIp, "-", "CONNECT", "/", 403, (int)sw.ElapsedMilliseconds, "peer_blocked");
                        return;
                    }
                    IPAddress norm = SecurityManager.NormalizeIpv4(remote.Address);
                    clientIp = norm != null ? norm.ToString() : remote.Address.ToString();

                    NetworkStream stream = client.GetStream();
                    HttpRequest req;
                    byte[] leftover;
                    int contentLength;
                    string parseErr;
                    int parseStatus;
                    if (!TryReadHeaders(stream, clientIp, out req, out leftover, out contentLength, out parseStatus, out parseErr))
                    {
                        statusCode = parseStatus;
                        SendJsonError(stream, parseStatus, parseErr, null);
                        LogAudit(clientIp, "-", "BAD", "/", parseStatus, (int)sw.ElapsedMilliseconds, parseErr);
                        return;
                    }

                    methodLabel = req.Method;
                    routeLabel = req.Path;
                    leaseLog = _leases.GetActiveLeaseIdForLog();

                    // Session expiry guard (BEFORE 100 Continue & body read!)
                    if (_security.IsExpired)
                    {
                        statusCode = 503;
                        SendJsonError(stream, 503, "session_ttl_expired", null);
                        LogAudit(clientIp, leaseLog, methodLabel, routeLabel, 503, (int)sw.ElapsedMilliseconds, "ttl_expired");
                        return;
                    }

                    // Mandatory Bearer Token Auth on EVERY endpoint (constant-time compare, BEFORE 100 Continue & body read!)
                    string authHeader = GetHeader(req, "Authorization");
                    if (!_security.ValidateAuthorizationHeader(authHeader))
                    {
                        statusCode = 401;
                        SendJsonError(stream, 401, "unauthorized", null);
                        LogAudit(clientIp, leaseLog, methodLabel, routeLabel, 401, (int)sw.ElapsedMilliseconds, "bad_token");
                        return;
                    }

                    if (!TryReadBody(stream, req, leftover, contentLength, out parseStatus, out parseErr))
                    {
                        statusCode = parseStatus;
                        SendJsonError(stream, parseStatus, parseErr, null);
                        LogAudit(clientIp, leaseLog, methodLabel, routeLabel, parseStatus, (int)sw.ElapsedMilliseconds, parseErr);
                        return;
                    }

                    string extraNote = "";
                    statusCode = RouteRequest(stream, req, out extraNote);
                    leaseLog = _leases.GetActiveLeaseIdForLog();
                    LogAudit(clientIp, leaseLog, methodLabel, routeLabel, statusCode, (int)sw.ElapsedMilliseconds, extraNote);
                }
            }
            catch (IOException)
            {
                // Client disconnected mid-request
            }
            catch (Exception ex)
            {
                LogAudit(clientIp, leaseLog, methodLabel, routeLabel, statusCode, (int)sw.ElapsedMilliseconds, "unhandled:" + ex.Message);
            }
            finally
            {
                _clientSlots.Release();
            }
        }

        private static bool TryReadHeaders(NetworkStream stream, string clientIp, out HttpRequest req, out byte[] leftover, out int contentLength, out int errorStatus, out string errorCode)
        {
            req = null;
            leftover = new byte[0];
            contentLength = 0;
            errorStatus = 400;
            errorCode = "bad_request";

            MemoryStream headerBuf = new MemoryStream();
            byte[] readBuf = new byte[4096];
            int headerEndIndex = -1;
            int headerTotalLen = 0;
            Stopwatch headerSw = Stopwatch.StartNew();

            while (headerEndIndex < 0)
            {
                int remaining = HEADER_DEADLINE_MS - (int)headerSw.ElapsedMilliseconds;
                if (remaining <= 0)
                {
                    errorStatus = 408;
                    errorCode = "header_timeout";
                    return false;
                }
                stream.ReadTimeout = remaining;
                int n;
                try
                {
                    n = stream.Read(readBuf, 0, readBuf.Length);
                }
                catch (IOException)
                {
                    errorStatus = 408;
                    errorCode = "header_timeout";
                    return false;
                }
                if (n <= 0)
                {
                    errorStatus = 400;
                    errorCode = "empty_request";
                    return false;
                }
                headerBuf.Write(readBuf, 0, n);
                headerTotalLen += n;
                if (headerTotalLen > MAX_HEADER_BYTES)
                {
                    errorStatus = 431;
                    errorCode = "headers_too_large";
                    return false;
                }
                byte[] snap = headerBuf.GetBuffer();
                headerEndIndex = FindHeaderTerminator(snap, headerTotalLen);
            }

            byte[] allInitial = headerBuf.ToArray();
            string headerText = Encoding.ASCII.GetString(allInitial, 0, headerEndIndex);
            string[] lines = headerText.Split(new string[] { "\r\n" }, StringSplitOptions.None);
            if (lines.Length == 0 || string.IsNullOrWhiteSpace(lines[0]))
            {
                return false;
            }

            string[] startParts = lines[0].Split(' ');
            if (startParts.Length < 2)
            {
                return false;
            }

            HttpRequest r = new HttpRequest();
            r.Method = startParts[0].Trim().ToUpperInvariant();
            r.RawTarget = startParts[1].Trim();
            r.ClientIp = clientIp;
            r.Headers = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            r.QueryRaw = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);

            int qIdx = r.RawTarget.IndexOf('?');
            if (qIdx >= 0)
            {
                r.Path = r.RawTarget.Substring(0, qIdx);
                string qStr = r.RawTarget.Substring(qIdx + 1);
                string[] pairs = qStr.Split('&');
                for (int i = 0; i < pairs.Length; i++)
                {
                    if (string.IsNullOrEmpty(pairs[i])) continue;
                    int eq = pairs[i].IndexOf('=');
                    string k = eq >= 0 ? pairs[i].Substring(0, eq) : pairs[i];
                    string v = eq >= 0 ? pairs[i].Substring(eq + 1) : "";
                    try { k = Uri.UnescapeDataString(k.Replace('+', ' ')); } catch { }
                    r.QueryRaw[k] = v;
                }
            }
            else
            {
                r.Path = r.RawTarget;
            }

            if (r.Path.Length > 1 && r.Path.EndsWith("/"))
            {
                r.Path = r.Path.TrimEnd('/');
            }

            for (int i = 1; i < lines.Length; i++)
            {
                string line = lines[i];
                if (string.IsNullOrEmpty(line)) continue;
                int colon = line.IndexOf(':');
                if (colon <= 0) continue;
                string hk = line.Substring(0, colon).Trim();
                string hv = line.Substring(colon + 1).Trim();
                r.Headers[hk] = hv;
            }

            // Reject Transfer-Encoding: chunked explicitly to keep framing strict and simple
            string te;
            if (r.Headers.TryGetValue("Transfer-Encoding", out te) && !string.IsNullOrEmpty(te))
            {
                errorStatus = 411;
                errorCode = "chunked_encoding_unsupported";
                return false;
            }

            string clStr;
            if (r.Headers.TryGetValue("Content-Length", out clStr) && !string.IsNullOrEmpty(clStr))
            {
                if (!int.TryParse(clStr, NumberStyles.Integer, CultureInfo.InvariantCulture, out contentLength) || contentLength < 0)
                {
                    errorStatus = 400;
                    errorCode = "invalid_content_length";
                    return false;
                }
                if (contentLength > MAX_BODY_BYTES)
                {
                    errorStatus = 413;
                    errorCode = "payload_too_large";
                    return false;
                }
            }

            int bodyStart = headerEndIndex + 4;
            int alreadyRead = allInitial.Length - bodyStart;
            if (alreadyRead > 0)
            {
                leftover = new byte[alreadyRead];
                Array.Copy(allInitial, bodyStart, leftover, 0, alreadyRead);
            }

            req = r;
            return true;
        }

        private static bool TryReadBody(NetworkStream stream, HttpRequest req, byte[] leftover, int contentLength, out int errorStatus, out string errorCode)
        {
            errorStatus = 400;
            errorCode = "bad_request";

            string expect;
            if (req.Headers.TryGetValue("Expect", out expect) && expect.IndexOf("100-continue", StringComparison.OrdinalIgnoreCase) >= 0)
            {
                byte[] cont = Encoding.ASCII.GetBytes("HTTP/1.1 100 Continue\r\n\r\n");
                stream.Write(cont, 0, cont.Length);
                stream.Flush();
            }

            byte[] body = new byte[contentLength];
            int copied = Math.Min(leftover.Length, contentLength);
            if (copied > 0)
            {
                Array.Copy(leftover, 0, body, 0, copied);
            }

            Stopwatch bodySw = Stopwatch.StartNew();
            while (copied < contentLength)
            {
                int remaining = BODY_DEADLINE_MS - (int)bodySw.ElapsedMilliseconds;
                if (remaining <= 0)
                {
                    errorStatus = 408;
                    errorCode = "body_timeout";
                    return false;
                }
                stream.ReadTimeout = remaining;
                int n;
                try
                {
                    n = stream.Read(body, copied, contentLength - copied);
                }
                catch (IOException)
                {
                    errorStatus = 408;
                    errorCode = "body_timeout";
                    return false;
                }
                if (n <= 0)
                {
                    errorStatus = 400;
                    errorCode = "truncated_body";
                    return false;
                }
                copied += n;
            }
            req.Body = body;
            return true;
        }

        private static int FindHeaderTerminator(byte[] buf, int length)
        {
            for (int i = 0; i <= length - 4; i++)
            {
                if (buf[i] == 13 && buf[i + 1] == 10 && buf[i + 2] == 13 && buf[i + 3] == 10)
                {
                    return i;
                }
            }
            return -1;
        }

        private static string GetHeader(HttpRequest req, string name)
        {
            string v;
            if (req.Headers.TryGetValue(name, out v)) return v;
            return "";
        }

        private static string GetQueryDecoded(HttpRequest req, string name, string defaultValue)
        {
            string raw;
            if (!req.QueryRaw.TryGetValue(name, out raw)) return defaultValue;
            try
            {
                return Uri.UnescapeDataString(raw.Replace('+', ' '));
            }
            catch
            {
                return raw;
            }
        }

        private static string GetQueryRaw(HttpRequest req, string name, string defaultValue)
        {
            string raw;
            if (!req.QueryRaw.TryGetValue(name, out raw)) return defaultValue;
            return raw;
        }

        private static Dictionary<string, object> ReadJsonBody(HttpRequest req)
        {
            if (req.Body == null || req.Body.Length == 0)
            {
                return new Dictionary<string, object>(StringComparer.OrdinalIgnoreCase);
            }
            string text = Encoding.UTF8.GetString(req.Body);
            return JsonUtil.ParseObject(text);
        }

        private bool RequireLease(NetworkStream stream, HttpRequest req, out int status)
        {
            string leaseId = GetHeader(req, "X-WC-Lease-Id");
            Dictionary<string, object> conflict;
            if (!_leases.ValidateActiveLease(leaseId, out conflict))
            {
                status = 409;
                SendJson(stream, 409, conflict);
                return false;
            }
            status = 200;
            return true;
        }

        private bool CheckKillBlocked(NetworkStream stream, out int status)
        {
            if (_killSwitch.KillSwitchTripped)
            {
                status = 503;
                Dictionary<string, object> p = new Dictionary<string, object>();
                p["ok"] = false;
                p["error"] = "kill_switch_tripped";
                p["reason"] = _killSwitch.KillReason;
                p["killed_utc"] = _killSwitch.KilledUtc.HasValue ? _killSwitch.KilledUtc.Value.ToString("o") : null;
                SendJson(stream, 503, p);
                return true;
            }
            status = 200;
            return false;
        }

        [DllImport("user32.dll")]
        private static extern IntPtr GetForegroundWindow();

        private bool LiveDotaForeground()
        {
            IntPtr hwnd;
            int pid;
            string name;
            string error;
            return _killSwitch.HooksActive &&
                   !_killSwitch.InputPausedByHuman &&
                   !_killSwitch.KillSwitchTripped &&
                   _capture.ResolveTargetWindow(out hwnd, out pid, out name, out error) &&
                   _capture.VerifyTargetWindow(hwnd, pid) &&
                   GetForegroundWindow() == hwnd;
        }

        private bool CheckLiveForegroundOrLocked(NetworkStream stream, string pauseReason, out int status, out string note)
        {
            if (LiveDotaForeground())
            {
                status = 200;
                note = "";
                return true;
            }
            if (_killSwitch.IsArmedForTargetFocus)
            {
                status = 423;
                note = "armed_waiting_for_dota_focus";
                SendJsonError(stream, 423, "armed_waiting_for_dota_focus", null);
                return false;
            }
            _killSwitch.PauseInputByHuman(pauseReason);
            status = 423;
            note = pauseReason;
            SendJsonError(stream, 423, pauseReason, null);
            return false;
        }

        private int RouteRequest(NetworkStream stream, HttpRequest req, out string note)
        {
            note = "";
            string p = req.Path.ToLowerInvariant();
            string m = req.Method;
            string policy = _config.PilotPolicy ?? "vconsole_pilot";
            bool isStrictCapture = string.Equals(policy, "strict_capture", StringComparison.Ordinal);
            bool isVConsolePilot = string.Equals(policy, "vconsole_pilot", StringComparison.Ordinal);
            int status;

            try
            {
                // --- Policy Gate: strict_capture (matches bb816b5) ---
                if (isStrictCapture && p != "/health" && p != "/kill")
                {
                    if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                    if (!CheckLiveForegroundOrLocked(stream, "owner_or_focus", out status, out note))
                    {
                        return status;
                    }
                    if (m != "GET" || p != "/capture" || _config.TestTargetPid != 0 ||
                        GetQueryDecoded(req, "run_id", "") != "" ||
                        GetQueryDecoded(req, "name", "") != "" ||
                        (GetQueryDecoded(req, "mode", "auto") ?? "auto").Trim().ToLowerInvariant() == "dota_jpeg")
                    {
                        note = "pilot_read_only";
                        SendJsonError(stream, 403, "pilot_read_only", null);
                        return 403;
                    }
                }

                // --- Policy Gate: vconsole_pilot (hard-block all OS input & process control) ---
                if (isVConsolePilot)
                {
                    if (p.StartsWith("/input/", StringComparison.Ordinal) ||
                        p == "/input" ||
                        p == "/dota/launch" ||
                        p == "/dota/stop" ||
                        p == "/dota/restart")
                    {
                        note = "pilot_policy_denied";
                        SendJsonError(stream, 403, "pilot_policy_denied", "disabled_by_vconsole_pilot");
                        return 403;
                    }
                }

                // --- Health / Status / Logs (Read-only, no lease required) ---
                if (m == "GET" && p == "/health")
                {
                    bool netconLive = _dota.ProbeNetconConnected();
                    Dictionary<string, object> res = new Dictionary<string, object>();
                    res["ok"] = true;
                    res["bind_ip"] = _security.ValidatedBindIp.ToString();
                    res["port"] = _config.Port;
                    res["pilot_policy"] = policy;
                    res["vconsole_protocol"] = _config.GetEffectiveVConsoleProtocol();
                    res["netcon_connected"] = netconLive;
                    res["kill_switch_tripped"] = _killSwitch.KillSwitchTripped;
                    res["input_paused_by_human"] = _killSwitch.InputPausedByHuman;
                    res["armed_for_dota_focus"] = _killSwitch.IsArmedForTargetFocus;
                    res["hooks_active"] = _killSwitch.HooksActive;
                    res["test_mode"] = (_config.TestTargetPid > 0);
                    res["ttl_remaining_sec"] = Math.Max(0, Math.Round((_security.ExpiresUtc - DateTime.UtcNow).TotalSeconds, 1));
                    res["busy"] = _leases.HasActiveLease();
                    SendJson(stream, 200, res);
                    return 200;
                }

                if (m == "GET" && p == "/status")
                {
                    Dictionary<string, object> res = new Dictionary<string, object>();
                    res["ok"] = true;
                    res["started_utc"] = _security.StartedUtc.ToString("o");
                    res["expires_utc"] = _security.ExpiresUtc.ToString("o");
                    res["ttl_remaining_sec"] = Math.Max(0, Math.Round((_security.ExpiresUtc - DateTime.UtcNow).TotalSeconds, 1));
                    res["bind_ip"] = _security.ValidatedBindIp.ToString();
                    res["port"] = _config.Port;
                    res["pilot_policy"] = policy;
                    res["vconsole_protocol"] = _config.GetEffectiveVConsoleProtocol();
                    res["allow_remote_resume"] = _config.AllowRemoteResume;
                    res["test_target_pid"] = _config.TestTargetPid;
                    res["kill_switch_tripped"] = _killSwitch.KillSwitchTripped;
                    res["kill_reason"] = _killSwitch.KillReason;
                    res["input_paused_by_human"] = _killSwitch.InputPausedByHuman;
                    res["input_pause_reason"] = _killSwitch.InputPausedReason;
                    res["armed_for_dota_focus"] = _killSwitch.IsArmedForTargetFocus;
                    res["hooks_active"] = _killSwitch.HooksActive;
                    res["hook_error"] = _killSwitch.HookError;
                    res["netcon_connected"] = _dota.ProbeNetconConnected();
                    res["dota"] = _dota.GetDotaStatus();
                    res["lease"] = _leases.GetStatus();
                    SendJson(stream, 200, res);
                    return 200;
                }

                if (m == "GET" && p == "/logs")
                {
                    long sinceOffset = 0;
                    int maxBytes = 65536;
                    long.TryParse(GetQueryDecoded(req, "since_offset", "0"), NumberStyles.Integer, CultureInfo.InvariantCulture, out sinceOffset);
                    int.TryParse(GetQueryDecoded(req, "max_bytes", "65536"), NumberStyles.Integer, CultureInfo.InvariantCulture, out maxBytes);
                    string filter = GetQueryDecoded(req, "filter", "");
                    LogTailResult lt = _dota.ReadLogs(sinceOffset, maxBytes, filter, isVConsolePilot);

                    Dictionary<string, object> res = new Dictionary<string, object>();
                    res["ok"] = true;
                    res["exists"] = lt.Exists;
                    res["path"] = lt.Path;
                    res["requested_offset"] = lt.RequestedOffset;
                    res["next_offset"] = lt.NextOffset;
                    res["file_size"] = lt.FileSize;
                    res["truncated"] = lt.Truncated;
                    res["lines"] = lt.Lines;
                    res["lua_errors"] = lt.LuaErrorCount;
                    res["lua_error_samples"] = lt.LuaErrors;
                    res["fileopen_errors"] = lt.FileOpenErrorCount;
                    res["fileopen_error_samples"] = lt.FileOpenErrors;
                    res["probes"] = lt.Probes;
                    res["autotest_events"] = lt.AutotestEvents;
                    SendJson(stream, 200, res);
                    return 200;
                }

                // --- Kill Switch (No lease required!) ---
                if (m == "POST" && p == "/kill")
                {
                    Dictionary<string, object> body = ReadJsonBody(req);
                    string reason = JsonUtil.GetString(body, "reason", "api_kill");
                    _killSwitch.Trip(reason);
                    note = "KILL:" + reason;
                    Dictionary<string, object> res = new Dictionary<string, object>();
                    res["ok"] = true;
                    res["kill_switch_tripped"] = true;
                    res["reason"] = _killSwitch.KillReason;
                    SendJson(stream, 200, res);
                    return 200;
                }

                // --- Lease Queue (No lease required) ---
                if (m == "GET" && p == "/lease/status")
                {
                    SendJson(stream, 200, _leases.GetStatus());
                    return 200;
                }

                if (m == "POST" && p == "/lease/acquire")
                {
                    if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                    Dictionary<string, object> body = ReadJsonBody(req);
                    string agentId = JsonUtil.GetString(body, "agent_id", "");
                    string purpose = JsonUtil.GetString(body, "purpose", "");
                    int ttlSec = JsonUtil.GetInt(body, "ttl_sec", 120);
                    int waitSec = JsonUtil.GetInt(body, "wait_sec", 0);
                    string ticketId = JsonUtil.GetString(body, "ticket_id", "");
                    LeaseAcquireResult lr = _leases.Acquire(agentId, purpose, ttlSec, waitSec, ticketId);
                    note = "agent=" + agentId + " state=" + JsonUtil.GetString(lr.Payload, "state", "err");
                    SendJson(stream, lr.HttpStatus, lr.Payload);
                    return lr.HttpStatus;
                }

                if (m == "POST" && p == "/lease/heartbeat")
                {
                    Dictionary<string, object> body = ReadJsonBody(req);
                    string leaseId = JsonUtil.GetString(body, "lease_id", GetHeader(req, "X-WC-Lease-Id"));
                    int? extendSec = JsonUtil.HasKey(body, "extend_sec") ? (int?)JsonUtil.GetInt(body, "extend_sec", 120) : null;
                    LeaseAcquireResult lr = _leases.Heartbeat(leaseId, extendSec);
                    SendJson(stream, lr.HttpStatus, lr.Payload);
                    return lr.HttpStatus;
                }

                if (m == "POST" && p == "/lease/release")
                {
                    Dictionary<string, object> body = ReadJsonBody(req);
                    string leaseId = JsonUtil.GetString(body, "lease_id", GetHeader(req, "X-WC-Lease-Id"));
                    LeaseAcquireResult lr = _leases.Release(leaseId);
                    object promoted = lr.Payload.ContainsKey("promoted_agent_id") ? lr.Payload["promoted_agent_id"] : null;
                    note = promoted != null ? ("promoted=" + promoted) : "released";
                    SendJson(stream, lr.HttpStatus, lr.Payload);
                    return lr.HttpStatus;
                }

                // --- Run Artifacts (Read-only list/file do NOT require lease) ---
                if (m == "GET" && p == "/run/list")
                {
                    SendJson(stream, 200, _dota.ListRuns());
                    return 200;
                }

                if (m == "GET" && p == "/run/file")
                {
                    string runId = GetQueryDecoded(req, "run_id", "");
                    string relPathRaw = GetQueryRaw(req, "path", "");
                    byte[] bytes;
                    string ctype;
                    string err;
                    int fsStatus;
                    if (!_dota.ReadRunFile(runId, relPathRaw, out bytes, out ctype, out fsStatus, out err))
                    {
                        note = err;
                        SendJsonError(stream, fsStatus, err, null);
                        return fsStatus;
                    }
                    SendBinary(stream, 200, ctype, bytes, null);
                    return 200;
                }

                if (m == "POST" && p == "/run/start")
                {
                    if (!RequireLease(stream, req, out status)) { note = "lease_denied"; return status; }
                    Dictionary<string, object> body = ReadJsonBody(req);
                    string runId = JsonUtil.GetString(body, "run_id", "");
                    string testCase = JsonUtil.GetString(body, "test_case", "");
                    string agentId = JsonUtil.GetString(body, "agent_id", "");
                    string runNote = JsonUtil.GetString(body, "note", "");
                    Dictionary<string, object> res = _dota.StartRun(runId, testCase, agentId, runNote, out status);
                    note = "run=" + JsonUtil.GetString(res, "run_id", "-");
                    SendJson(stream, status, res);
                    return status;
                }

                if (m == "POST" && p == "/run/finish")
                {
                    if (!RequireLease(stream, req, out status)) { note = "lease_denied"; return status; }
                    Dictionary<string, object> body = ReadJsonBody(req);
                    string runId = JsonUtil.GetString(body, "run_id", "");
                    string outcome = JsonUtil.GetString(body, "outcome", "completed");
                    string summary = JsonUtil.GetString(body, "summary", "");
                    Dictionary<string, object> res = _dota.FinishRun(runId, outcome, summary, out status);
                    note = "run=" + JsonUtil.GetString(res, "run_id", "-");
                    SendJson(stream, status, res);
                    return status;
                }

                // --- Capture (GET /capture; lease required when saving into a run folder OR using Netcon dota_jpeg!) ---
                if (m == "GET" && p == "/capture")
                {
                    if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                    string mode = (GetQueryDecoded(req, "mode", "auto") ?? "auto").Trim().ToLowerInvariant();
                    string format = GetQueryDecoded(req, "format", "jpeg");
                    int quality = 82;
                    int.TryParse(GetQueryDecoded(req, "quality", "82"), NumberStyles.Integer, CultureInfo.InvariantCulture, out quality);
                    string runId = GetQueryDecoded(req, "run_id", "");
                    string saveName = GetQueryDecoded(req, "name", "");
                    bool wantsSave = (!string.IsNullOrEmpty(saveName) || !string.IsNullOrEmpty(runId));

                    if (isVConsolePilot || isStrictCapture)
                    {
                        if (mode == "dota_jpeg")
                        {
                            note = "pilot_policy_denied";
                            SendJsonError(stream, 403, "pilot_policy_denied", "dota_jpeg_disabled_in_pilot");
                            return 403;
                        }
                        if (mode != "wgc" && mode != "printwindow" && mode != "auto")
                        {
                            note = "invalid_capture_mode";
                            SendJsonError(stream, 400, "invalid_capture_mode", null);
                            return 400;
                        }
                        if (!CheckLiveForegroundOrLocked(stream, "owner_or_focus", out status, out note))
                        {
                            return status;
                        }
                    }

                    if (wantsSave || mode == "dota_jpeg")
                    {
                        if (!RequireLease(stream, req, out status)) { note = "lease_denied"; return status; }
                    }
                    bool allowDotaJpegFallback = !isVConsolePilot && !isStrictCapture && _leases.MatchesActiveLease(GetHeader(req, "X-WC-Lease-Id"));

                    CaptureResult cr;
                    string capErr;
                    if (!_capture.CaptureFrame(mode, format, quality, allowDotaJpegFallback, out cr, out status, out capErr))
                    {
                        note = capErr;
                        SendJsonError(stream, status, capErr, null);
                        return status;
                    }

                    if ((isVConsolePilot || isStrictCapture) && !CheckLiveForegroundOrLocked(stream, "focus_lost", out status, out note))
                    {
                        return status;
                    }

                    Dictionary<string, string> extraHeaders = new Dictionary<string, string>();
                    extraHeaders["X-WC-Capture-Tier"] = cr.Tier;
                    extraHeaders["X-WC-Width"] = cr.Width.ToString(CultureInfo.InvariantCulture);
                    extraHeaders["X-WC-Height"] = cr.Height.ToString(CultureInfo.InvariantCulture);
                    extraHeaders["X-WC-NonBlack-Ratio"] = cr.NonBlackRatio.ToString("0.0000", CultureInfo.InvariantCulture);
                    if (!string.IsNullOrEmpty(cr.FallbackNotes))
                    {
                        extraHeaders["X-WC-Fallback-Notes"] = SanitizeHeaderValue(cr.FallbackNotes);
                    }

                    if (wantsSave)
                    {
                        string targetRun = string.IsNullOrEmpty(runId) ? _dota.ActiveRunId : runId;
                        string savedRel;
                        string saveErr;
                        if (!_dota.SaveRunFrame(targetRun, saveName, cr.Bytes, cr.Extension, cr.Tier, cr.NonBlackRatio, out savedRel, out saveErr))
                        {
                            note = "save_failed:" + saveErr;
                            SendJsonError(stream, 400, saveErr, null);
                            return 400;
                        }
                        extraHeaders["X-WC-Saved-Path"] = savedRel;
                    }

                    note = "tier=" + cr.Tier + " nb=" + cr.NonBlackRatio.ToString("0.00", CultureInfo.InvariantCulture);
                    SendBinary(stream, 200, cr.ContentType, cr.Bytes, extraHeaders);
                    return 200;
                }

                // --- Burst Capture + Contact Sheet (GET /capture/burst) ---
                if (m == "GET" && p == "/capture/burst")
                {
                    if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                    if (!RequireLease(stream, req, out status)) { note = "lease_denied"; return status; }
                    string mode = (GetQueryDecoded(req, "mode", "auto") ?? "auto").Trim().ToLowerInvariant();
                    if (mode == "dota_jpeg")
                    {
                        note = "pilot_policy_denied";
                        SendJsonError(stream, 403, "pilot_policy_denied", "dota_jpeg_not_allowed_in_burst");
                        return 403;
                    }
                    if (mode != "wgc" && mode != "printwindow" && mode != "auto")
                    {
                        note = "invalid_capture_mode";
                        SendJsonError(stream, 400, "invalid_capture_mode", null);
                        return 400;
                    }

                    int count;
                    if (!int.TryParse(GetQueryDecoded(req, "count", "6"), NumberStyles.Integer, CultureInfo.InvariantCulture, out count))
                    {
                        note = "invalid_burst_param";
                        SendJsonError(stream, 400, "invalid_burst_param", "count");
                        return 400;
                    }
                    if (count < 2) count = 2;
                    if (count > 12) count = 12;

                    int intervalMs;
                    if (!int.TryParse(GetQueryDecoded(req, "interval_ms", "350"), NumberStyles.Integer, CultureInfo.InvariantCulture, out intervalMs))
                    {
                        note = "invalid_burst_param";
                        SendJsonError(stream, 400, "invalid_burst_param", "interval_ms");
                        return 400;
                    }
                    if (intervalMs < 150) intervalMs = 150;
                    if (intervalMs > 2000) intervalMs = 2000;

                    int quality;
                    if (!int.TryParse(GetQueryDecoded(req, "quality", "78"), NumberStyles.Integer, CultureInfo.InvariantCulture, out quality))
                    {
                        note = "invalid_burst_param";
                        SendJsonError(stream, 400, "invalid_burst_param", "quality");
                        return 400;
                    }

                    if ((count - 1) * intervalMs > 10000)
                    {
                        note = "burst_budget_exceeded";
                        SendJsonError(stream, 400, "burst_budget_exceeded", "total burst interval must be <= 10000ms");
                        return 400;
                    }

                    string runId = GetQueryDecoded(req, "run_id", "");
                    string prefix = GetQueryDecoded(req, "prefix", "burst");
                    if (string.IsNullOrWhiteSpace(prefix)) prefix = "burst";
                    if (!SecurityManager.IsValidSafeId(prefix) || prefix.Length > 48)
                    {
                        note = "invalid_prefix";
                        SendJsonError(stream, 400, "invalid_prefix", null);
                        return 400;
                    }

                    string sheetParam = (GetQueryDecoded(req, "sheet", "1") ?? "1").Trim().ToLowerInvariant();
                    bool wantsSheet = (sheetParam != "0" && sheetParam != "false");
                    bool saveToRun = !string.IsNullOrEmpty(runId);

                    if (saveToRun)
                    {
                        if (!SecurityManager.IsValidSafeId(runId))
                        {
                            note = "invalid_run_id";
                            SendJsonError(stream, 400, "invalid_run_id", null);
                            return 400;
                        }
                    }

                    if (isVConsolePilot && !CheckLiveForegroundOrLocked(stream, "owner_or_focus", out status, out note))
                    {
                        return status;
                    }

                    List<BurstFrameData> collected = new List<BurstFrameData>(count);
                    List<object> frameManifest = new List<object>(count);
                    DateTime burstStartUtc = DateTime.UtcNow;
                    int prevTMs = -1;
                    string lastTier = "";
                    double nbSum = 0.0;

                    for (int i = 0; i < count; i++)
                    {
                        if (i > 0)
                        {
                            int targetMs = i * intervalMs;
                            while (true)
                            {
                                if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                                if (isVConsolePilot && !CheckLiveForegroundOrLocked(stream, "focus_lost", out status, out note))
                                {
                                    return status;
                                }
                                int elapsedNow = (int)Math.Round((DateTime.UtcNow - burstStartUtc).TotalMilliseconds);
                                if (elapsedNow >= targetMs || elapsedNow >= 10000) break;
                                int sleepMs = Math.Min(25, targetMs - elapsedNow);
                                if (sleepMs > 0) Thread.Sleep(sleepMs);
                            }
                            int budgetNow = (int)Math.Round((DateTime.UtcNow - burstStartUtc).TotalMilliseconds);
                            if (budgetNow >= 10000 && collected.Count > 0) break;
                        }

                        if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                        if (isVConsolePilot && !CheckLiveForegroundOrLocked(stream, "focus_lost", out status, out note))
                        {
                            return status;
                        }

                        CaptureResult cr;
                        int capStatus;
                        string capErr;
                        if (!_capture.CaptureFrame(mode, "jpeg", quality, false, out cr, out capStatus, out capErr))
                        {
                            note = capErr;
                            SendJsonError(stream, capStatus, capErr, null);
                            return capStatus;
                        }

                        int tMs = (int)Math.Round((DateTime.UtcNow - burstStartUtc).TotalMilliseconds);
                        if (tMs < 0) tMs = 0;
                        if (tMs <= prevTMs) tMs = prevTMs + 1;
                        prevTMs = tMs;

                        if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                        if (isVConsolePilot && !CheckLiveForegroundOrLocked(stream, "focus_lost", out status, out note))
                        {
                            return status;
                        }

                        string savedRel = "";
                        if (saveToRun)
                        {
                            string frameName = string.Format(CultureInfo.InvariantCulture, "{0}_{1:D2}_{2}ms", prefix, i + 1, tMs);
                            string saveErr;
                            if (!_dota.SaveRunFrame(runId, frameName, cr.Bytes, cr.Extension, cr.Tier, cr.NonBlackRatio, out savedRel, out saveErr))
                            {
                                note = "save_failed:" + saveErr;
                                SendJsonError(stream, 400, saveErr, null);
                                return 400;
                            }
                        }

                        BurstFrameData fd = new BurstFrameData();
                        fd.Index = i + 1;
                        fd.TMs = tMs;
                        fd.Bytes = cr.Bytes;
                        fd.Extension = cr.Extension;
                        fd.Tier = cr.Tier;
                        fd.NonBlackRatio = cr.NonBlackRatio;
                        fd.SavedPath = savedRel;
                        collected.Add(fd);

                        Dictionary<string, object> fe = new Dictionary<string, object>();
                        fe["index"] = fd.Index;
                        fe["t_ms"] = fd.TMs;
                        fe["non_black"] = Math.Round(fd.NonBlackRatio, 4);
                        fe["path"] = savedRel;
                        frameManifest.Add(fe);

                        lastTier = cr.Tier;
                        nbSum += cr.NonBlackRatio;
                    }

                    string sheetPath = "";
                    if (wantsSheet && collected.Count > 0)
                    {
                        byte[] sheetBytes;
                        int sheetW;
                        int sheetH;
                        string sheetErr;
                        if (!CaptureManager.ComposeContactSheet(collected, quality, out sheetBytes, out sheetW, out sheetH, out sheetErr))
                        {
                            note = "sheet_failed:" + sheetErr;
                            SendJsonError(stream, 500, "contact_sheet_failed", sheetErr);
                            return 500;
                        }
                        if (saveToRun)
                        {
                            string saveErr;
                            double avgNb = nbSum / (double)collected.Count;
                            if (!_dota.SaveRunFrame(runId, prefix + "_sheet", sheetBytes, ".jpg", lastTier, avgNb, out sheetPath, out saveErr))
                            {
                                note = "sheet_save_failed:" + saveErr;
                                SendJsonError(stream, 400, saveErr, null);
                                return 400;
                            }
                        }
                    }

                    Dictionary<string, object> burstRes = new Dictionary<string, object>();
                    burstRes["ok"] = true;
                    burstRes["count"] = collected.Count;
                    burstRes["tier"] = lastTier;
                    burstRes["frames"] = frameManifest;
                    burstRes["sheet_path"] = sheetPath;
                    note = "burst=" + collected.Count + " tier=" + lastTier;
                    SendJson(stream, 200, burstRes);
                    return 200;
                }

                // --- Dota Lifecycle ---
                if (m == "POST" && (p == "/dota/launch" || p == "/dota/restart"))
                {
                    if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                    if (!RequireLease(stream, req, out status)) { note = "lease_denied"; return status; }
                    Dictionary<string, object> body = ReadJsonBody(req);
                    string addon = JsonUtil.GetString(body, "addon", "");
                    string map = JsonUtil.GetString(body, "map", "");
                    int width = JsonUtil.GetInt(body, "width", 1280);
                    int height = JsonUtil.GetInt(body, "height", 720);
                    int netconPort = _config.NetconPort;
                    if (JsonUtil.HasKey(body, "netcon_port"))
                    {
                        int reqPort = JsonUtil.GetInt(body, "netcon_port", _config.NetconPort);
                        if (reqPort != _config.NetconPort)
                        {
                            note = "netcon_port_override_forbidden";
                            SendJsonError(stream, 400, "netcon_port_override_forbidden", "netcon_port is pinned to server --netcon-port");
                            return 400;
                        }
                    }
                    string autotestCase = JsonUtil.GetString(body, "autotest_case", "");
                    bool svCheats = JsonUtil.GetBool(body, "sv_cheats", false);
                    double? timescale = JsonUtil.HasKey(body, "host_timescale") ? (double?)JsonUtil.GetDouble(body, "host_timescale", 1.0) : null;
                    bool novid = JsonUtil.GetBool(body, "novid", true);
                    bool nojoy = JsonUtil.GetBool(body, "nojoy", true);
                    List<string> extraFlags = JsonUtil.GetStringList(body, "extra_flags");

                    if (p == "/dota/restart")
                    {
                        int stopStatus;
                        _dota.Stop(out stopStatus);
                    }

                    Dictionary<string, object> res;
                    _dota.Launch(addon, map, width, height, netconPort, autotestCase, svCheats, timescale, novid, nojoy, extraFlags, out status, out res);
                    SendJson(stream, status, res);
                    return status;
                }

                if (m == "POST" && p == "/dota/stop")
                {
                    if (!RequireLease(stream, req, out status)) { note = "lease_denied"; return status; }
                    Dictionary<string, object> res = _dota.Stop(out status);
                    SendJson(stream, status, res);
                    return status;
                }

                // --- Netcon / VConsole2 Console ---
                if (m == "POST" && p == "/console")
                {
                    if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                    Dictionary<string, object> body = ReadJsonBody(req);
                    string cmd = JsonUtil.GetString(body, "command", "");
                    int timeoutMs = JsonUtil.GetInt(body, "timeout_ms", 400);

                    if (isVConsolePilot)
                    {
                        string canonicalCmd;
                        int pStatus;
                        string pErr;
                        if (!SecurityManager.ValidatePilotConsoleCommand(cmd, out canonicalCmd, out pStatus, out pErr))
                        {
                            note = "pilot_policy_denied";
                            SendJsonError(stream, pStatus == 400 ? 400 : 403, pStatus == 400 ? pErr : "pilot_policy_denied", pErr);
                            return pStatus == 400 ? 400 : 403;
                        }
                        cmd = canonicalCmd;
                    }

                    if (!RequireLease(stream, req, out status)) { note = "lease_denied"; return status; }
                    NetconResult nc = _dota.SendConsoleCommand(cmd, timeoutMs);

                    Dictionary<string, object> res = new Dictionary<string, object>();
                    res["ok"] = nc.Ok;
                    res["connected"] = nc.Connected;
                    res["command"] = nc.Command;
                    res["response"] = isVConsolePilot ? "" : nc.Response;
                    res["elapsed_ms"] = nc.ElapsedMs;
                    res["error"] = nc.Error;
                    status = nc.Ok ? 200 : (nc.StatusCode >= 400 ? nc.StatusCode : 502);
                    note = nc.Ok ? "ok" : (nc.Error ?? "err");
                    SendJson(stream, status, res);
                    return status;
                }

                // --- Input Controller ---
                if (m == "POST" && p == "/input/resume")
                {
                    if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                    if (!_config.AllowRemoteResume)
                    {
                        note = "remote_resume_disabled";
                        SendJsonError(stream, 403, "remote_resume_disabled_use_local_console", null);
                        return 403;
                    }
                    if (!RequireLease(stream, req, out status)) { note = "lease_denied"; return status; }
                    _killSwitch.ResumeInput("remote_resume");
                    Dictionary<string, object> res = new Dictionary<string, object>();
                    res["ok"] = true;
                    res["input_paused_by_human"] = false;
                    SendJson(stream, 200, res);
                    return 200;
                }

                if (m == "POST" && p == "/input/move")
                {
                    if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                    if (!RequireLease(stream, req, out status)) { note = "lease_denied"; return status; }
                    Dictionary<string, object> body = ReadJsonBody(req);
                    bool useNorm = JsonUtil.HasKey(body, "nx") || JsonUtil.HasKey(body, "ny");
                    double x = useNorm ? JsonUtil.GetDouble(body, "nx", 0.5) : JsonUtil.GetDouble(body, "x", 0);
                    double y = useNorm ? JsonUtil.GetDouble(body, "ny", 0.5) : JsonUtil.GetDouble(body, "y", 0);
                    bool focus = JsonUtil.GetBool(body, "focus", false);
                    Dictionary<string, object> res = _input.Move(useNorm, x, y, focus, out status);
                    SendJson(stream, status, res);
                    return status;
                }

                if (m == "POST" && p == "/input/click")
                {
                    if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                    if (!RequireLease(stream, req, out status)) { note = "lease_denied"; return status; }
                    Dictionary<string, object> body = ReadJsonBody(req);
                    string button = JsonUtil.GetString(body, "button", "left");
                    bool hasNorm = JsonUtil.HasKey(body, "nx") || JsonUtil.HasKey(body, "ny");
                    bool hasPx = JsonUtil.HasKey(body, "x") || JsonUtil.HasKey(body, "y");
                    bool hasCoords = hasNorm || hasPx;
                    double x = hasNorm ? JsonUtil.GetDouble(body, "nx", 0.5) : JsonUtil.GetDouble(body, "x", 0);
                    double y = hasNorm ? JsonUtil.GetDouble(body, "ny", 0.5) : JsonUtil.GetDouble(body, "y", 0);
                    int count = JsonUtil.GetInt(body, "count", 1);
                    bool focus = JsonUtil.GetBool(body, "focus", false);
                    Dictionary<string, object> res = _input.Click(button, hasCoords, hasNorm, x, y, count, focus, out status);
                    SendJson(stream, status, res);
                    return status;
                }

                if (m == "POST" && p == "/input/key")
                {
                    if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                    if (!RequireLease(stream, req, out status)) { note = "lease_denied"; return status; }
                    Dictionary<string, object> body = ReadJsonBody(req);
                    string key = JsonUtil.GetString(body, "key", "");
                    List<string> mods = JsonUtil.GetStringList(body, "modifiers");
                    string action = JsonUtil.GetString(body, "action", "tap");
                    int durationMs = JsonUtil.GetInt(body, "duration_ms", 50);
                    bool focus = JsonUtil.GetBool(body, "focus", false);
                    Dictionary<string, object> res = _input.Key(key, mods, action, durationMs, focus, out status);
                    note = key + ":" + action;
                    SendJson(stream, status, res);
                    return status;
                }

                if (m == "POST" && p == "/input/hold")
                {
                    if (CheckKillBlocked(stream, out status)) { note = "kill_blocked"; return status; }
                    if (!RequireLease(stream, req, out status)) { note = "lease_denied"; return status; }
                    Dictionary<string, object> body = ReadJsonBody(req);
                    string key = JsonUtil.GetString(body, "key", "");
                    List<string> mods = JsonUtil.GetStringList(body, "modifiers");
                    int holdMs = JsonUtil.GetInt(body, "hold_ms", 500);
                    bool focus = JsonUtil.GetBool(body, "focus", false);
                    List<InputMoveStep> moves = ParseMoveSteps(body);
                    Dictionary<string, object> res = _input.Hold(key, mods, holdMs, moves, focus, out status);
                    note = key + ":" + holdMs + "ms";
                    SendJson(stream, status, res);
                    return status;
                }

                SendJsonError(stream, 404, "not_found", p);
                return 404;
            }
            catch (ArgumentException ex)
            {
                note = "bad_arg:" + ex.Message;
                SendJsonError(stream, 400, "invalid_request", ex.Message);
                return 400;
            }
        }

        private static List<InputMoveStep> ParseMoveSteps(Dictionary<string, object> body)
        {
            List<InputMoveStep> list = new List<InputMoveStep>();
            object raw;
            if (!body.TryGetValue("moves", out raw) || raw == null) return list;

            object[] arr = raw as object[];
            System.Collections.ArrayList al = raw as System.Collections.ArrayList;
            int count = arr != null ? arr.Length : (al != null ? al.Count : 0);
            for (int i = 0; i < count; i++)
            {
                object item = arr != null ? arr[i] : al[i];
                Dictionary<string, object> rawDict = item as Dictionary<string, object>;
                if (rawDict == null) continue;
                Dictionary<string, object> stepDict = new Dictionary<string, object>(StringComparer.OrdinalIgnoreCase);
                foreach (KeyValuePair<string, object> kv in rawDict) stepDict[kv.Key] = kv.Value;

                InputMoveStep st = new InputMoveStep();
                st.TimeMs = JsonUtil.GetInt(stepDict, "t_ms", 0);
                st.UseNormalized = JsonUtil.HasKey(stepDict, "nx") || JsonUtil.HasKey(stepDict, "ny");
                st.X = st.UseNormalized ? JsonUtil.GetDouble(stepDict, "nx", 0.5) : JsonUtil.GetDouble(stepDict, "x", 0);
                st.Y = st.UseNormalized ? JsonUtil.GetDouble(stepDict, "ny", 0.5) : JsonUtil.GetDouble(stepDict, "y", 0);
                list.Add(st);
            }
            return list;
        }

        private static string SanitizeHeaderValue(string v)
        {
            if (string.IsNullOrEmpty(v)) return "";
            StringBuilder sb = new StringBuilder(v.Length);
            for (int i = 0; i < v.Length && sb.Length < 240; i++)
            {
                char ch = v[i];
                if (ch == '\r' || ch == '\n' || ch == '\t') sb.Append(' ');
                else if (ch >= 32 && ch <= 126) sb.Append(ch);
                else sb.Append('?');
            }
            return sb.ToString();
        }

        private static void SendJson(NetworkStream stream, int statusCode, object payload)
        {
            byte[] body = Encoding.UTF8.GetBytes(JsonUtil.Serialize(payload));
            SendBinary(stream, statusCode, "application/json; charset=utf-8", body, null);
        }

        private static void SendJsonError(NetworkStream stream, int statusCode, string code, string detail)
        {
            Dictionary<string, object> err = new Dictionary<string, object>();
            err["ok"] = false;
            err["error"] = code;
            if (!string.IsNullOrEmpty(detail)) err["detail"] = detail;
            SendJson(stream, statusCode, err);
        }

        private static void SendBinary(NetworkStream stream, int statusCode, string contentType, byte[] body, Dictionary<string, string> extraHeaders)
        {
            if (body == null) body = new byte[0];
            StringBuilder sb = new StringBuilder();
            sb.AppendFormat("HTTP/1.1 {0} {1}\r\n", statusCode, ReasonPhrase(statusCode));
            sb.AppendFormat("Content-Type: {0}\r\n", contentType);
            sb.AppendFormat("Content-Length: {0}\r\n", body.Length);
            sb.Append("Connection: close\r\n");
            sb.Append("Cache-Control: no-store\r\n");
            sb.Append("X-Content-Type-Options: nosniff\r\n");
            if (extraHeaders != null)
            {
                foreach (KeyValuePair<string, string> kv in extraHeaders)
                {
                    sb.AppendFormat("{0}: {1}\r\n", kv.Key, SanitizeHeaderValue(kv.Value));
                }
            }
            sb.Append("\r\n");
            byte[] headerBytes = Encoding.ASCII.GetBytes(sb.ToString());
            stream.Write(headerBytes, 0, headerBytes.Length);
            if (body.Length > 0)
            {
                stream.Write(body, 0, body.Length);
            }
            stream.Flush();
        }

        private static string ReasonPhrase(int code)
        {
            switch (code)
            {
                case 200: return "OK";
                case 202: return "Accepted";
                case 400: return "Bad Request";
                case 401: return "Unauthorized";
                case 403: return "Forbidden";
                case 404: return "Not Found";
                case 408: return "Request Timeout";
                case 409: return "Conflict";
                case 411: return "Length Required";
                case 413: return "Payload Too Large";
                case 423: return "Locked";
                case 431: return "Request Header Fields Too Large";
                case 502: return "Bad Gateway";
                case 503: return "Service Unavailable";
                case 504: return "Gateway Timeout";
                default: return "Error";
            }
        }

        private static string SanitizeLogText(string value, int maxLen)
        {
            if (string.IsNullOrEmpty(value)) return "";
            StringBuilder sb = new StringBuilder(Math.Min(value.Length, maxLen));
            for (int i = 0; i < value.Length && sb.Length < maxLen; i++)
            {
                char ch = value[i];
                if (ch == '\r' || ch == '\n' || ch == '\t' || ch == '\x1b') sb.Append(' ');
                else if (ch < 32 || ch == 127) sb.Append('?');
                else sb.Append(ch);
            }
            return sb.ToString();
        }

        private void LogAudit(string clientIp, string leaseLog, string method, string path, int status, int elapsedMs, string note)
        {
            lock (_consoleLock)
            {
                ConsoleColor prev = Console.ForegroundColor;
                if (_killSwitch.KillSwitchTripped || status >= 500) Console.ForegroundColor = ConsoleColor.Red;
                else if (path.StartsWith("/lease", StringComparison.OrdinalIgnoreCase)) Console.ForegroundColor = ConsoleColor.Cyan;
                else if (status >= 400) Console.ForegroundColor = ConsoleColor.Yellow;
                else Console.ForegroundColor = ConsoleColor.Green;

                string ts = DateTime.Now.ToString("HH:mm:ss.fff");
                string safeNote = SanitizeLogText(note, 300);
                string line = string.Format("[{0}] {1} [{2}] {3} {4} -> {5} ({6}ms){7}",
                    ts,
                    SanitizeLogText(clientIp, 64),
                    SanitizeLogText(leaseLog, 80),
                    SanitizeLogText(method, 16),
                    SanitizeLogText(path, 200),
                    status,
                    elapsedMs,
                    string.IsNullOrEmpty(safeNote) ? "" : (" | " + safeNote));
                Console.WriteLine(line);
                Console.ForegroundColor = prev;
            }
        }
    }
}
