using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

namespace WinterCoop.DotaBridge
{
    public sealed class NetconResult
    {
        public bool Ok;
        public bool Connected;
        public int StatusCode;
        public string Command;
        public string Response;
        public int ElapsedMs;
        public string Error;
    }

    public sealed class LogTailResult
    {
        public bool Exists;
        public string Path;
        public long RequestedOffset;
        public long NextOffset;
        public long FileSize;
        public bool Truncated;
        public List<string> Lines;
        public int LuaErrorCount;
        public List<string> LuaErrors;
        public int FileOpenErrorCount;
        public List<string> FileOpenErrors;
        public List<string> Probes;
        public List<string> AutotestEvents;
    }

    public sealed class DotaControl
    {
        private const int AF_INET = 2;
        private const int TCP_TABLE_OWNER_PID_LISTENER = 3;
        private const uint ERROR_INSUFFICIENT_BUFFER = 122;
        private const uint LOOPBACK_NET_ORDER = 0x0100007F; // 127.0.0.1 in network byte order
        private const long MAX_RUN_FILE_BYTES = 25L * 1024L * 1024L;
        private static readonly Regex WcLineStartRegex = new Regex(
            @"^(?:\d{1,2}/\d{1,2}\s+\d{2}:\d{2}:\d{2}\s+)?(?:\[(?:VScript|PanoramaScript|Server)\]\s+)?\[WC\]",
            RegexOptions.Compiled);

        [StructLayout(LayoutKind.Sequential)]
        private struct MIB_TCPROW_OWNER_PID
        {
            public uint dwState;
            public uint dwLocalAddr;
            public uint dwLocalPort;
            public uint dwRemoteAddr;
            public uint dwRemotePort;
            public uint dwOwningPid;
        }

        [DllImport("iphlpapi.dll", SetLastError = true)]
        private static extern uint GetExtendedTcpTable(IntPtr pTcpTable, ref int dwOutBufLen, bool sort, int ipVersion, int tblClass, uint reserved);

        private readonly BridgeConfig _config;
        private readonly object _lock = new object();
        private readonly string _runsRoot;

        private int _spawnedPid;
        private DateTime? _launchUtc;
        private string _lastLaunchArgs = "";
        private int _activeNetconPort;
        private bool _lastNetconConnected;
        private string _activeRunId = "";

        public DotaControl(BridgeConfig config)
        {
            _config = config;
            _activeNetconPort = config.NetconPort;
            _runsRoot = Path.Combine(config.DataDir, "runs");
        }

        public string DotaRoot { get { return _config.DotaRoot ?? ""; } }
        public int SpawnedPid { get { lock (_lock) { return _spawnedPid; } } }
        public int ActiveNetconPort { get { lock (_lock) { return _activeNetconPort; } } }
        public bool LastNetconConnected { get { lock (_lock) { return _lastNetconConnected; } } }
        public string ActiveRunId { get { lock (_lock) { return _activeRunId; } } }
        public string RunsRoot { get { return _runsRoot; } }

        public string GetConsoleLogPath()
        {
            if (!string.IsNullOrEmpty(_config.ConsoleLogOverride))
            {
                return _config.ConsoleLogOverride;
            }
            if (!string.IsNullOrEmpty(_config.DotaRoot))
            {
                return Path.Combine(_config.DotaRoot, "game", "dota", "console.log");
            }
            return "";
        }

        public string GetScreenshotsDir()
        {
            if (!string.IsNullOrEmpty(_config.DotaRoot))
            {
                return Path.Combine(_config.DotaRoot, "game", "dota", "screenshots");
            }
            return "";
        }

        public string GetDotaExePath()
        {
            if (string.IsNullOrEmpty(_config.DotaRoot))
            {
                return "";
            }
            return Path.Combine(_config.DotaRoot, "game", "bin", "win64", "dota2.exe");
        }

        public Dictionary<string, object> GetDotaStatus()
        {
            Dictionary<string, object> s = new Dictionary<string, object>();
            int pid;
            DateTime? launchUtc;
            string lastArgs;
            int netconPort;
            lock (_lock)
            {
                pid = _spawnedPid;
                launchUtc = _launchUtc;
                lastArgs = _lastLaunchArgs;
                netconPort = _activeNetconPort;
            }

            bool spawnedAlive = false;
            if (pid > 0)
            {
                try
                {
                    using (Process p = Process.GetProcessById(pid))
                    {
                        spawnedAlive = (!p.HasExited && string.Equals(p.ProcessName, "dota2", StringComparison.OrdinalIgnoreCase));
                    }
                }
                catch
                {
                    spawnedAlive = false;
                }
            }

            int[] dotaPids = new int[0];
            try
            {
                Process[] procs = Process.GetProcessesByName("dota2");
                dotaPids = new int[procs.Length];
                for (int i = 0; i < procs.Length; i++)
                {
                    dotaPids[i] = procs[i].Id;
                    procs[i].Dispose();
                }
            }
            catch { }

            s["dota_root"] = DotaRoot;
            s["dota_exe_exists"] = (!string.IsNullOrEmpty(GetDotaExePath()) && File.Exists(GetDotaExePath()));
            s["spawned_pid"] = pid;
            s["spawned_alive"] = spawnedAlive;
            s["dota2_pids"] = dotaPids;
            s["launch_utc"] = launchUtc.HasValue ? launchUtc.Value.ToString("o") : null;
            s["last_launch_args"] = lastArgs;
            s["netcon_port"] = netconPort;
            s["console_log_path"] = GetConsoleLogPath();
            s["console_log_exists"] = (!string.IsNullOrEmpty(GetConsoleLogPath()) && File.Exists(GetConsoleLogPath()));
            s["active_run_id"] = ActiveRunId;
            return s;
        }

        public bool Launch(
            string addon,
            string map,
            int width,
            int height,
            int netconPort,
            string autotestCase,
            bool svCheats,
            double? hostTimescale,
            bool novid,
            bool nojoy,
            List<string> extraFlags,
            out int httpStatus,
            out Dictionary<string, object> payload)
        {
            payload = new Dictionary<string, object>();
            if (netconPort <= 0) netconPort = _config.NetconPort;
            if (netconPort != _config.NetconPort)
            {
                httpStatus = 400;
                payload["ok"] = false;
                payload["error"] = "netcon_port_override_forbidden";
                return false;
            }
            if (width <= 0) width = 1280;
            if (height <= 0) height = 720;

            string argString;
            string flagError;
            if (!SecurityManager.TryBuildSafeDotaArgs(
                addon, map, width, height, _config.NetconPort, autotestCase, svCheats, hostTimescale, novid, nojoy, extraFlags,
                out argString, out flagError))
            {
                httpStatus = 400;
                payload["ok"] = false;
                payload["error"] = flagError;
                return false;
            }
            netconPort = _config.NetconPort;

            string exePath = GetDotaExePath();
            if (string.IsNullOrEmpty(exePath) || !File.Exists(exePath))
            {
                httpStatus = 400;
                payload["ok"] = false;
                payload["error"] = "dota2_exe_not_found";
                payload["expected_path"] = exePath;
                return false;
            }

            try
            {
                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = exePath;
                psi.Arguments = argString;
                psi.WorkingDirectory = Path.GetDirectoryName(exePath);
                psi.UseShellExecute = false;

                using (Process proc = Process.Start(psi))
                {
                    if (proc == null)
                    {
                        httpStatus = 500;
                        payload["ok"] = false;
                        payload["error"] = "process_start_returned_null";
                        return false;
                    }

                    int startedPid = proc.Id;
                    lock (_lock)
                    {
                        _spawnedPid = startedPid;
                        _launchUtc = DateTime.UtcNow;
                        _lastLaunchArgs = argString;
                        _activeNetconPort = netconPort;
                    }

                    httpStatus = 200;
                    payload["ok"] = true;
                    payload["pid"] = startedPid;
                    payload["netcon_port"] = netconPort;
                    payload["args"] = argString;
                    return true;
                }
            }
            catch (Exception ex)
            {
                httpStatus = 500;
                payload["ok"] = false;
                payload["error"] = "launch_failed";
                payload["detail"] = ex.Message;
                return false;
            }
        }

        public Dictionary<string, object> Stop(out int httpStatus)
        {
            Dictionary<string, object> res = new Dictionary<string, object>();
            int pid;
            lock (_lock) { pid = _spawnedPid; }

            bool sentQuit = false;
            bool exitedGracefully = false;
            bool killedForced = false;

            if (pid > 0)
            {
                try
                {
                    using (Process proc = Process.GetProcessById(pid))
                    {
                        if (!proc.HasExited && string.Equals(proc.ProcessName, "dota2", StringComparison.OrdinalIgnoreCase))
                        {
                            NetconResult qr = SendConsoleCommand("quit", 400);
                            sentQuit = qr.Connected;

                            exitedGracefully = proc.WaitForExit(5000);
                            if (!exitedGracefully && !proc.HasExited)
                            {
                                // Double check process name strictly before Kill()
                                proc.Refresh();
                                if (string.Equals(proc.ProcessName, "dota2", StringComparison.OrdinalIgnoreCase))
                                {
                                    proc.Kill();
                                    proc.WaitForExit(3000);
                                    killedForced = true;
                                }
                            }
                        }
                        else
                        {
                            exitedGracefully = true;
                        }
                    }
                }
                catch (ArgumentException)
                {
                    exitedGracefully = true;
                }
                catch (Exception ex)
                {
                    httpStatus = 500;
                    res["ok"] = false;
                    res["error"] = "stop_failed";
                    res["detail"] = ex.Message;
                    return res;
                }
            }

            lock (_lock)
            {
                _spawnedPid = 0;
                _lastNetconConnected = false;
            }

            httpStatus = 200;
            res["ok"] = true;
            res["stopped_pid"] = pid;
            res["sent_quit"] = sentQuit;
            res["exited_gracefully"] = exitedGracefully;
            res["killed_forced"] = killedForced;
            return res;
        }

        private static int FindTcpListenerOwnerPid(int targetPort)
        {
            int bufSize = 0;
            uint ret = GetExtendedTcpTable(IntPtr.Zero, ref bufSize, false, AF_INET, TCP_TABLE_OWNER_PID_LISTENER, 0);
            if (ret != ERROR_INSUFFICIENT_BUFFER && ret != 0)
            {
                return -1;
            }

            int exactLoopbackPid = -1;
            int wildcardPid = -1;
            for (int attempt = 0; attempt < 3; attempt++)
            {
                if (bufSize <= 0) bufSize = 16384;
                bufSize += 4096;
                IntPtr buffer = Marshal.AllocHGlobal(bufSize);
                try
                {
                    ret = GetExtendedTcpTable(buffer, ref bufSize, false, AF_INET, TCP_TABLE_OWNER_PID_LISTENER, 0);
                    if (ret == ERROR_INSUFFICIENT_BUFFER) continue;
                    if (ret != 0) return -1;

                    int rowCount = Marshal.ReadInt32(buffer);
                    int rowSize = Marshal.SizeOf(typeof(MIB_TCPROW_OWNER_PID));
                    IntPtr rowPtr = IntPtr.Add(buffer, 4);
                    for (int i = 0; i < rowCount; i++)
                    {
                        MIB_TCPROW_OWNER_PID row = (MIB_TCPROW_OWNER_PID)Marshal.PtrToStructure(rowPtr, typeof(MIB_TCPROW_OWNER_PID));
                        rowPtr = IntPtr.Add(rowPtr, rowSize);
                        int port = (int)(((row.dwLocalPort & 0xFF) << 8) | ((row.dwLocalPort >> 8) & 0xFF));
                        if (port != targetPort) continue;

                        if (row.dwLocalAddr == LOOPBACK_NET_ORDER)
                        {
                            exactLoopbackPid = (int)row.dwOwningPid;
                            break;
                        }
                        if (row.dwLocalAddr == 0)
                        {
                            wildcardPid = (int)row.dwOwningPid;
                        }
                    }
                    break;
                }
                finally
                {
                    Marshal.FreeHGlobal(buffer);
                }
            }
            return exactLoopbackPid > 0 ? exactLoopbackPid : wildcardPid;
        }

        private bool VerifyNetconPortOwner(int port, out int statusCode, out string error)
        {
            statusCode = 200;
            error = null;

            int ownerPid = FindTcpListenerOwnerPid(port);
            if (ownerPid <= 0)
            {
                statusCode = 502;
                error = "netcon_not_listening";
                return false;
            }

            try
            {
                using (Process p = Process.GetProcessById(ownerPid))
                {
                    if (p.HasExited)
                    {
                        statusCode = 502;
                        error = "netcon_not_listening";
                        return false;
                    }
                    if (_config.TestTargetPid > 0)
                    {
                        bool isTestMatch = (ownerPid == _config.TestTargetPid) ||
                                           (_config.TestNetconPid > 0 && ownerPid == _config.TestNetconPid) ||
                                           string.Equals(p.ProcessName, "dota2", StringComparison.OrdinalIgnoreCase);
                        if (!isTestMatch)
                        {
                            statusCode = 403;
                            error = "netcon_port_not_owned_by_dota";
                            return false;
                        }
                        return true;
                    }
                    if (!string.Equals(p.ProcessName, "dota2", StringComparison.OrdinalIgnoreCase))
                    {
                        statusCode = 403;
                        error = "netcon_port_not_owned_by_dota";
                        return false;
                    }
                    return true;
                }
            }
            catch
            {
                statusCode = 403;
                error = "netcon_port_not_owned_by_dota";
                return false;
            }
        }

        public bool ProbeNetconConnected()
        {
            int port = ActiveNetconPort;
            int ownerStatus;
            string ownerErr;
            // Refuse to probe any localhost port not owned by dota2 (or allowed test mock)
            if (!VerifyNetconPortOwner(port, out ownerStatus, out ownerErr))
            {
                lock (_lock) { _lastNetconConnected = false; }
                return false;
            }
            try
            {
                using (TcpClient client = new TcpClient())
                {
                    IAsyncResult ar = client.BeginConnect("127.0.0.1", port, null, null);
                    bool ok = ar.AsyncWaitHandle.WaitOne(150);
                    if (ok && client.Connected)
                    {
                        client.EndConnect(ar);
                        lock (_lock) { _lastNetconConnected = true; }
                        return true;
                    }
                }
            }
            catch { }
            lock (_lock) { _lastNetconConnected = false; }
            return false;
        }

        public static byte[] BuildVConsole2CommandPacket(string command, byte versionLow)
        {
            if (command == null) throw new ArgumentNullException("command");
            for (int i = 0; i < command.Length; i++)
            {
                if (command[i] < 32 || command[i] > 126)
                {
                    throw new ArgumentException("vconsole_command_non_ascii");
                }
            }
            byte[] text = Encoding.ASCII.GetBytes(command);
            int totalLen = 13 + text.Length;
            if (totalLen > 65535)
            {
                throw new ArgumentException("vconsole_command_too_large");
            }
            byte[] packet = new byte[totalLen];
            packet[0] = (byte)'C';
            packet[1] = (byte)'M';
            packet[2] = (byte)'N';
            packet[3] = (byte)'D';
            packet[4] = 0x00;
            packet[5] = versionLow;
            packet[6] = 0x00;
            packet[7] = 0x00;
            packet[8] = (byte)((totalLen >> 8) & 0xFF);
            packet[9] = (byte)(totalLen & 0xFF);
            packet[10] = 0x00;
            packet[11] = 0x00;
            Buffer.BlockCopy(text, 0, packet, 12, text.Length);
            packet[totalLen - 1] = 0x00;
            return packet;
        }

        private static void ReadExact(NetworkStream stream, byte[] buf, int offset, int count, DateTime deadlineUtc)
        {
            int got = 0;
            while (got < count)
            {
                int remMs = (int)(deadlineUtc - DateTime.UtcNow).TotalMilliseconds;
                if (remMs <= 0)
                {
                    throw new IOException("vconsole_read_timeout");
                }
                stream.ReadTimeout = remMs;
                int n = stream.Read(buf, offset + got, count - got);
                if (n <= 0)
                {
                    throw new IOException("vconsole_closed");
                }
                got += n;
            }
        }

        private void ExecuteVConsole2Command(NetworkStream stream, string command, int timeoutMs, long logStart, NetconResult res, Stopwatch sw)
        {
            DateTime handshakeDeadline = DateTime.UtcNow.AddMilliseconds(Math.Max(timeoutMs, 500));
            byte[] header = new byte[10];
            ReadExact(stream, header, 0, header.Length, handshakeDeadline);
            if (header[0] != (byte)'A' || header[1] != (byte)'I' || header[2] != (byte)'N' || header[3] != (byte)'F' ||
                header[4] != 0x00 || header[5] != 0xD4)
            {
                throw new IOException("unexpected_vconsole_version");
            }

            int pktLen = ((int)header[8] << 8) | (int)header[9];
            if (pktLen != 0 && pktLen < 10)
            {
                throw new IOException("invalid_vconsole_packet_length");
            }
            if (pktLen > 10)
            {
                int remaining = pktLen - 10;
                byte[] drain = new byte[Math.Min(remaining, 4096)];
                while (remaining > 0)
                {
                    int chunk = Math.Min(remaining, drain.Length);
                    ReadExact(stream, drain, 0, chunk, handshakeDeadline);
                    remaining -= chunk;
                }
            }

            byte[] packet = BuildVConsole2CommandPacket(command, header[5]);
            stream.Write(packet, 0, packet.Length);
            stream.Flush();

            // NEVER expose raw VConsole binary/text output.
            res.Response = "";

            string[] requiredMarkers;
            if (SecurityManager.TryGetVScriptAckMarkers(command, out requiredMarkers) && requiredMarkers != null && requiredMarkers.Length > 0)
            {
                bool confirmed = false;
                byte[] discard = new byte[2048];
                long baseOffset = logStart;
                long pollOffset = logStart;
                DateTime ackDeadline = DateTime.UtcNow.AddMilliseconds(1500);
                while (!confirmed)
                {
                    // Drain/discard any incoming VConsole bytes to prevent TCP backpressure without leaking them.
                    int drained = 0;
                    try
                    {
                        stream.ReadTimeout = 50;
                        while (drained < 65536 && stream.DataAvailable)
                        {
                            int n = stream.Read(discard, 0, discard.Length);
                            if (n <= 0) break;
                            drained += n;
                        }
                    }
                    catch (IOException)
                    {
                        // Non-blocking discard drain timed out or peer reset; proceed to console.log poll.
                    }

                    long prevPoll = pollOffset;
                    LogTailResult lt = ReadLogs(pollOffset, 65536, "", false);
                    for (int i = 0; i < lt.Lines.Count && !confirmed; i++)
                    {
                        string line = lt.Lines[i];
                        for (int m = 0; m < requiredMarkers.Length; m++)
                        {
                            if (line.Contains(requiredMarkers[m]))
                            {
                                confirmed = true;
                                break;
                            }
                        }
                    }
                    if (confirmed || DateTime.UtcNow >= ackDeadline)
                    {
                        break;
                    }
                    if (lt.Truncated)
                    {
                        baseOffset = 0;
                        pollOffset = Math.Max(0, lt.NextOffset - 256);
                    }
                    else if (lt.NextOffset > prevPoll)
                    {
                        pollOffset = Math.Max(baseOffset, lt.NextOffset - 256);
                    }

                    bool hasMore = (lt.NextOffset < lt.FileSize && (lt.Truncated || lt.NextOffset > prevPoll + 256));
                    if (hasMore)
                    {
                        continue;
                    }
                    Thread.Sleep(50);
                }

                if (!confirmed)
                {
                    res.Ok = false;
                    res.StatusCode = 504;
                    res.Error = "missing_vscript_ack";
                    res.ElapsedMs = (int)sw.ElapsedMilliseconds;
                    return;
                }
            }

            res.Ok = true;
            res.StatusCode = 200;
            res.ElapsedMs = (int)sw.ElapsedMilliseconds;
        }

        public NetconResult SendConsoleCommand(string command, int timeoutMs)
        {
            NetconResult res = new NetconResult();
            res.Command = command ?? "";
            res.Response = "";
            res.StatusCode = 502;

            int valStatus;
            string valError;
            if (!SecurityManager.ValidateConsoleCommand(command, _config.AllowRawConsole, out valStatus, out valError))
            {
                res.Ok = false;
                res.StatusCode = valStatus;
                res.Error = valError;
                return res;
            }

            if (timeoutMs < 200) timeoutMs = 200;
            if (timeoutMs > 800) timeoutMs = 800;

            bool useVConsole2 = string.Equals(_config.GetEffectiveVConsoleProtocol(), "vconsole2", StringComparison.Ordinal);
            long logStart = useVConsole2 ? GetCurrentLogSize() : 0;

            int port = ActiveNetconPort;
            int ownerStatus;
            string ownerError;
            if (!VerifyNetconPortOwner(port, out ownerStatus, out ownerError))
            {
                lock (_lock) { _lastNetconConnected = false; }
                res.Ok = false;
                res.Connected = false;
                res.StatusCode = ownerStatus;
                res.Error = ownerError;
                return res;
            }

            Stopwatch sw = Stopwatch.StartNew();

            try
            {
                using (TcpClient client = new TcpClient())
                {
                    client.NoDelay = true;
                    IAsyncResult ar = client.BeginConnect("127.0.0.1", port, null, null);
                    if (!ar.AsyncWaitHandle.WaitOne(1500))
                    {
                        lock (_lock) { _lastNetconConnected = false; }
                        res.Ok = false;
                        res.Connected = false;
                        res.StatusCode = 502;
                        res.Error = "netcon_connect_timeout";
                        res.ElapsedMs = (int)sw.ElapsedMilliseconds;
                        return res;
                    }
                    client.EndConnect(ar);
                    lock (_lock) { _lastNetconConnected = true; }
                    res.Connected = true;

                    NetworkStream stream = client.GetStream();
                    if (useVConsole2)
                    {
                        ExecuteVConsole2Command(stream, command.Trim(), timeoutMs, logStart, res, sw);
                        return res;
                    }

                    byte[] payload = Encoding.UTF8.GetBytes(command + "\r\n");
                    stream.Write(payload, 0, payload.Length);
                    stream.Flush();

                    MemoryStream ms = new MemoryStream();
                    byte[] buf = new byte[4096];
                    DateTime deadline = DateTime.UtcNow.AddMilliseconds(timeoutMs);
                    DateTime idleDeadline = deadline;
                    bool gotAny = false;

                    while (DateTime.UtcNow < deadline && (!gotAny || DateTime.UtcNow < idleDeadline))
                    {
                        if (stream.DataAvailable)
                        {
                            int n = stream.Read(buf, 0, buf.Length);
                            if (n <= 0) break;
                            ms.Write(buf, 0, n);
                            gotAny = true;
                            idleDeadline = DateTime.UtcNow.AddMilliseconds(100);
                            if (ms.Length >= 65536) break;
                        }
                        else
                        {
                            // Detect peer graceful close
                            if (gotAny && client.Client.Poll(0, SelectMode.SelectRead) && client.Client.Available == 0)
                            {
                                break;
                            }
                            Thread.Sleep(15);
                        }
                    }

                    res.Response = Encoding.UTF8.GetString(ms.ToArray());
                    res.Ok = true;
                    res.StatusCode = 200;
                    res.ElapsedMs = (int)sw.ElapsedMilliseconds;
                    return res;
                }
            }
            catch (IOException ioEx)
            {
                lock (_lock) { _lastNetconConnected = false; }
                res.Ok = false;
                res.Connected = false;
                res.Response = "";
                res.StatusCode = 502;
                res.Error = (ioEx.Message == "unexpected_vconsole_version" ||
                             ioEx.Message == "invalid_vconsole_packet_length" ||
                             ioEx.Message == "vconsole_closed" ||
                             ioEx.Message == "vconsole_read_timeout")
                    ? ioEx.Message
                    : ("netcon_error: " + ioEx.Message);
                res.ElapsedMs = (int)sw.ElapsedMilliseconds;
                return res;
            }
            catch (Exception ex)
            {
                lock (_lock) { _lastNetconConnected = false; }
                res.Ok = false;
                res.Connected = false;
                res.Response = "";
                res.StatusCode = 502;
                res.Error = "netcon_error: " + ex.Message;
                res.ElapsedMs = (int)sw.ElapsedMilliseconds;
                return res;
            }
        }

        public LogTailResult ReadLogs(long sinceOffset, int maxBytes, string filter)
        {
            return ReadLogs(sinceOffset, maxBytes, filter, false);
        }

        public LogTailResult ReadLogs(long sinceOffset, int maxBytes, string filter, bool wcLinesOnly)
        {
            LogTailResult res = new LogTailResult();
            res.Lines = new List<string>();
            res.LuaErrors = new List<string>();
            res.FileOpenErrors = new List<string>();
            res.Probes = new List<string>();
            res.AutotestEvents = new List<string>();
            res.RequestedOffset = sinceOffset < 0 ? 0 : sinceOffset;

            if (maxBytes <= 0) maxBytes = 65536;
            if (maxBytes > 262144) maxBytes = 262144;

            string logPath = GetConsoleLogPath();
            res.Path = logPath;
            if (string.IsNullOrEmpty(logPath) || !File.Exists(logPath))
            {
                res.Exists = false;
                return res;
            }
            res.Exists = true;

            using (FileStream fs = new FileStream(logPath, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
            {
                long fileLen = fs.Length;
                res.FileSize = fileLen;
                long offset = res.RequestedOffset;
                if (fileLen < offset)
                {
                    offset = 0;
                    res.Truncated = true;
                }
                fs.Seek(offset, SeekOrigin.Begin);
                int toRead = (int)Math.Min((long)maxBytes, fileLen - offset);
                byte[] buffer = new byte[toRead];
                int totalRead = 0;
                while (totalRead < toRead)
                {
                    int n = fs.Read(buffer, totalRead, toRead - totalRead);
                    if (n <= 0) break;
                    totalRead += n;
                }
                res.NextOffset = offset + totalRead;

                string text = Encoding.UTF8.GetString(buffer, 0, totalRead);
                string[] rawLines = text.Replace("\r\n", "\n").Replace('\r', '\n').Split('\n');
                bool hasFilter = !string.IsNullOrEmpty(filter);

                for (int i = 0; i < rawLines.Length; i++)
                {
                    string line = rawLines[i];
                    if (i == rawLines.Length - 1 && line.Length == 0) continue;

                    bool isWcLine = WcLineStartRegex.IsMatch(line);

                    if (line.IndexOf("Script Runtime Error", StringComparison.OrdinalIgnoreCase) >= 0 ||
                        line.IndexOf("[WC] ERROR", StringComparison.OrdinalIgnoreCase) >= 0 ||
                        line.IndexOf("[WC][ERROR]", StringComparison.OrdinalIgnoreCase) >= 0)
                    {
                        res.LuaErrorCount++;
                        if ((!wcLinesOnly || isWcLine) && res.LuaErrors.Count < 100) res.LuaErrors.Add(line);
                    }
                    if (line.IndexOf("ERROR_FILEOPEN", StringComparison.OrdinalIgnoreCase) >= 0)
                    {
                        res.FileOpenErrorCount++;
                        if ((!wcLinesOnly || isWcLine) && res.FileOpenErrors.Count < 100) res.FileOpenErrors.Add(line);
                    }
                    if ((!wcLinesOnly || isWcLine) && line.IndexOf("[WC][PROBE]", StringComparison.Ordinal) >= 0)
                    {
                        res.Probes.Add(line);
                    }
                    if ((!wcLinesOnly || isWcLine) && line.IndexOf("[WC][AUTOTEST]", StringComparison.Ordinal) >= 0)
                    {
                        res.AutotestEvents.Add(line);
                    }

                    if ((!wcLinesOnly || isWcLine) &&
                        (!hasFilter || line.IndexOf(filter, StringComparison.OrdinalIgnoreCase) >= 0))
                    {
                        res.Lines.Add(line);
                    }
                }
            }

            return res;
        }

        private static bool PathHasReparsePoint(string path, string stopAtRoot)
        {
            if (string.IsNullOrEmpty(path)) return false;
            string rootNorm = string.IsNullOrEmpty(stopAtRoot)
                ? ""
                : Path.GetFullPath(stopAtRoot).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
            string cur = Path.GetFullPath(path).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);

            while (!string.IsNullOrEmpty(cur))
            {
                if (File.Exists(cur) || Directory.Exists(cur))
                {
                    try
                    {
                        if ((File.GetAttributes(cur) & FileAttributes.ReparsePoint) != 0)
                        {
                            return true;
                        }
                    }
                    catch
                    {
                        return true;
                    }
                }
                if (!string.IsNullOrEmpty(rootNorm) && string.Equals(cur, rootNorm, StringComparison.OrdinalIgnoreCase))
                {
                    break;
                }
                string parent = Path.GetDirectoryName(cur);
                if (string.IsNullOrEmpty(parent) || string.Equals(parent, cur, StringComparison.OrdinalIgnoreCase))
                {
                    break;
                }
                cur = parent.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
            }
            return false;
        }

        private string GetRunDir(string runId)
        {
            string rootFull = Path.GetFullPath(_runsRoot);
            if (!rootFull.EndsWith(Path.DirectorySeparatorChar.ToString()))
            {
                rootFull += Path.DirectorySeparatorChar;
            }
            string candidate = Path.GetFullPath(Path.Combine(rootFull, runId));
            if (!candidate.StartsWith(rootFull, StringComparison.OrdinalIgnoreCase))
            {
                return "";
            }
            return candidate;
        }

        private long GetCurrentLogSize()
        {
            string logPath = GetConsoleLogPath();
            if (string.IsNullOrEmpty(logPath) || !File.Exists(logPath)) return 0;
            try { return new FileInfo(logPath).Length; } catch { return 0; }
        }

        public Dictionary<string, object> StartRun(string requestedRunId, string testCase, string agentId, string note, out int httpStatus)
        {
            Dictionary<string, object> res = new Dictionary<string, object>();
            string runId = requestedRunId;
            if (string.IsNullOrWhiteSpace(runId))
            {
                byte[] rand = new byte[2];
                using (RNGCryptoServiceProvider rng = new RNGCryptoServiceProvider())
                {
                    rng.GetBytes(rand);
                }
                runId = DateTime.UtcNow.ToString("yyyyMMdd_HHmmss") + "_" + SecurityManager.ToLowerHex(rand);
            }
            if (!SecurityManager.IsValidSafeId(runId))
            {
                httpStatus = 400;
                res["ok"] = false;
                res["error"] = "invalid_run_id";
                return res;
            }

            string runDir = GetRunDir(runId);
            if (string.IsNullOrEmpty(runDir) || PathHasReparsePoint(runDir, _runsRoot))
            {
                httpStatus = 403;
                res["ok"] = false;
                res["error"] = "invalid_or_reparse_run_dir";
                return res;
            }
            string framesDir = Path.Combine(runDir, "frames");
            Directory.CreateDirectory(framesDir);

            long startOffset = GetCurrentLogSize();
            Dictionary<string, object> manifest = new Dictionary<string, object>();
            manifest["run_id"] = runId;
            manifest["status"] = "running";
            manifest["test_case"] = testCase ?? "";
            manifest["agent_id"] = agentId ?? "";
            manifest["note"] = note ?? "";
            manifest["started_utc"] = DateTime.UtcNow.ToString("o");
            manifest["start_log_offset"] = startOffset;
            manifest["frames"] = new List<object>();

            string manifestPath = Path.Combine(runDir, "manifest.json");
            File.WriteAllText(manifestPath, JsonUtil.Serialize(manifest), new UTF8Encoding(false));

            lock (_lock) { _activeRunId = runId; }

            httpStatus = 200;
            res["ok"] = true;
            res["run_id"] = runId;
            res["run_dir"] = runDir;
            res["start_log_offset"] = startOffset;
            return res;
        }

        public bool SaveRunFrame(string runId, string frameName, byte[] imageBytes, string ext, string tier, double nonBlackRatio, out string savedRelPath, out string error)
        {
            savedRelPath = null;
            error = null;
            if (!SecurityManager.IsValidSafeId(runId))
            {
                error = "invalid_run_id";
                return false;
            }
            if (string.IsNullOrWhiteSpace(frameName))
            {
                frameName = "frame_" + DateTime.UtcNow.ToString("HHmmss_fff");
            }
            if (!SecurityManager.IsValidSafeId(frameName))
            {
                error = "invalid_frame_name";
                return false;
            }
            if (ext != ".jpg" && ext != ".png") ext = ".jpg";
            string fileName = frameName;
            if (!fileName.EndsWith(".jpg", StringComparison.OrdinalIgnoreCase) && !fileName.EndsWith(".png", StringComparison.OrdinalIgnoreCase))
            {
                fileName = fileName + ext;
            }

            string runDir = GetRunDir(runId);
            if (string.IsNullOrEmpty(runDir) || !Directory.Exists(runDir))
            {
                error = "run_not_found";
                return false;
            }
            if (PathHasReparsePoint(runDir, _runsRoot))
            {
                error = "reparse_point_blocked";
                return false;
            }

            lock (_lock)
            {
                string framesDir = Path.Combine(runDir, "frames");
                Directory.CreateDirectory(framesDir);
                string fullPath = Path.Combine(framesDir, fileName);
                if (PathHasReparsePoint(fullPath, _runsRoot))
                {
                    error = "reparse_point_blocked";
                    return false;
                }
                File.WriteAllBytes(fullPath, imageBytes);
                savedRelPath = "frames/" + fileName;

                string manifestPath = Path.Combine(runDir, "manifest.json");
                if (File.Exists(manifestPath))
                {
                    Dictionary<string, object> manifest = JsonUtil.ParseObject(File.ReadAllText(manifestPath, Encoding.UTF8));
                    List<object> frames = new List<object>();
                    object rawFrames;
                    if (manifest.TryGetValue("frames", out rawFrames))
                    {
                        object[] arr = rawFrames as object[];
                        if (arr != null) frames.AddRange(arr);
                        System.Collections.ArrayList al = rawFrames as System.Collections.ArrayList;
                        if (al != null) { for (int i = 0; i < al.Count; i++) frames.Add(al[i]); }
                    }
                    Dictionary<string, object> entry = new Dictionary<string, object>();
                    entry["path"] = savedRelPath;
                    entry["tier"] = tier;
                    entry["non_black_ratio"] = Math.Round(nonBlackRatio, 4);
                    entry["size_bytes"] = imageBytes.Length;
                    entry["captured_utc"] = DateTime.UtcNow.ToString("o");
                    frames.Add(entry);
                    manifest["frames"] = frames;
                    File.WriteAllText(manifestPath, JsonUtil.Serialize(manifest), new UTF8Encoding(false));
                }
            }
            return true;
        }

        public Dictionary<string, object> FinishRun(string runId, string outcome, string summary, out int httpStatus)
        {
            Dictionary<string, object> res = new Dictionary<string, object>();
            if (string.IsNullOrWhiteSpace(runId))
            {
                runId = ActiveRunId;
            }
            if (!SecurityManager.IsValidSafeId(runId))
            {
                httpStatus = 400;
                res["ok"] = false;
                res["error"] = "invalid_run_id";
                return res;
            }

            string runDir = GetRunDir(runId);
            if (string.IsNullOrEmpty(runDir) || PathHasReparsePoint(runDir, _runsRoot))
            {
                httpStatus = 403;
                res["ok"] = false;
                res["error"] = "reparse_point_blocked";
                return res;
            }
            string manifestPath = Path.Combine(runDir, "manifest.json");
            if (!Directory.Exists(runDir) || !File.Exists(manifestPath))
            {
                httpStatus = 404;
                res["ok"] = false;
                res["error"] = "run_not_found";
                return res;
            }

            Dictionary<string, object> manifest;
            lock (_lock)
            {
                manifest = JsonUtil.ParseObject(File.ReadAllText(manifestPath, Encoding.UTF8));
            }
            long startOffset = 0;
            if (JsonUtil.HasKey(manifest, "start_log_offset"))
            {
                startOffset = Convert.ToInt64(manifest["start_log_offset"]);
            }

            // Capture console.log slice up to 262 KB chunks (max 1 MB total)
            StringBuilder logBuilder = new StringBuilder();
            List<string> probes = new List<string>();
            int luaErrors = 0;
            int fileOpenErrors = 0;
            long cursor = startOffset;
            bool wcLinesOnly = string.Equals(_config.PilotPolicy, "vconsole_pilot", StringComparison.Ordinal);
            for (int chunk = 0; chunk < 4; chunk++)
            {
                LogTailResult lt = ReadLogs(cursor, 262144, null, wcLinesOnly);
                if (!lt.Exists) break;
                for (int i = 0; i < lt.Lines.Count; i++)
                {
                    logBuilder.AppendLine(lt.Lines[i]);
                }
                probes.AddRange(lt.Probes);
                luaErrors += lt.LuaErrorCount;
                fileOpenErrors += lt.FileOpenErrorCount;
                if (lt.NextOffset <= cursor || lt.NextOffset >= lt.FileSize)
                {
                    cursor = lt.NextOffset;
                    break;
                }
                cursor = lt.NextOffset;
            }

            File.WriteAllText(Path.Combine(runDir, "console.log"), logBuilder.ToString(), new UTF8Encoding(false));

            StringBuilder probesBuilder = new StringBuilder();
            for (int i = 0; i < probes.Count; i++)
            {
                Dictionary<string, object> obj = new Dictionary<string, object>();
                obj["raw"] = probes[i];
                int braceIdx = probes[i].IndexOf('{');
                if (braceIdx >= 0)
                {
                    try
                    {
                        obj["data"] = JsonUtil.ParseObject(probes[i].Substring(braceIdx));
                    }
                    catch { }
                }
                probesBuilder.AppendLine(JsonUtil.Serialize(obj));
            }
            File.WriteAllText(Path.Combine(runDir, "probes.jsonl"), probesBuilder.ToString(), new UTF8Encoding(false));

            List<string> files = new List<string>();
            string[] allFiles = Directory.GetFiles(runDir, "*", SearchOption.AllDirectories);
            string prefix = Path.GetFullPath(runDir);
            if (!prefix.EndsWith(Path.DirectorySeparatorChar.ToString())) prefix += Path.DirectorySeparatorChar;
            for (int i = 0; i < allFiles.Length; i++)
            {
                string full = Path.GetFullPath(allFiles[i]);
                if (full.StartsWith(prefix, StringComparison.OrdinalIgnoreCase))
                {
                    files.Add(full.Substring(prefix.Length).Replace('\\', '/'));
                }
            }
            files.Sort(StringComparer.OrdinalIgnoreCase);

            lock (_lock)
            {
                manifest["status"] = "finished";
                manifest["finished_utc"] = DateTime.UtcNow.ToString("o");
                manifest["outcome"] = outcome ?? "completed";
                manifest["summary"] = summary ?? "";
                manifest["end_log_offset"] = cursor;
                manifest["lua_error_count"] = luaErrors;
                manifest["fileopen_error_count"] = fileOpenErrors;
                manifest["probe_count"] = probes.Count;
                manifest["files"] = files;
                File.WriteAllText(manifestPath, JsonUtil.Serialize(manifest), new UTF8Encoding(false));
                if (string.Equals(_activeRunId, runId, StringComparison.Ordinal))
                {
                    _activeRunId = "";
                }
            }

            httpStatus = 200;
            res["ok"] = true;
            res["run_id"] = runId;
            res["manifest"] = manifest;
            return res;
        }

        public Dictionary<string, object> ListRuns()
        {
            Dictionary<string, object> res = new Dictionary<string, object>();
            List<object> list = new List<object>();
            if (Directory.Exists(_runsRoot) && !PathHasReparsePoint(_runsRoot, _runsRoot))
            {
                string[] dirs = Directory.GetDirectories(_runsRoot);
                Array.Sort(dirs, StringComparer.OrdinalIgnoreCase);
                for (int i = dirs.Length - 1; i >= 0; i--)
                {
                    if (PathHasReparsePoint(dirs[i], _runsRoot)) continue;
                    string manifestPath = Path.Combine(dirs[i], "manifest.json");
                    if (File.Exists(manifestPath) && !PathHasReparsePoint(manifestPath, _runsRoot))
                    {
                        try
                        {
                            Dictionary<string, object> m = JsonUtil.ParseObject(File.ReadAllText(manifestPath, Encoding.UTF8));
                            list.Add(m);
                        }
                        catch { }
                    }
                }
            }
            res["ok"] = true;
            res["runs"] = list;
            return res;
        }

        public bool ReadRunFile(string runId, string rawRelPath, out byte[] bytes, out string contentType, out int httpStatus, out string error)
        {
            bytes = null;
            contentType = "application/octet-stream";
            error = null;

            if (!SecurityManager.IsValidSafeId(runId))
            {
                httpStatus = 400;
                error = "invalid_run_id";
                return false;
            }
            string runDir = GetRunDir(runId);
            if (string.IsNullOrEmpty(runDir) || !Directory.Exists(runDir))
            {
                httpStatus = 404;
                error = "run_not_found";
                return false;
            }
            if (PathHasReparsePoint(runDir, _runsRoot))
            {
                httpStatus = 403;
                error = "reparse_point_blocked";
                return false;
            }

            string fullPath;
            string normRel;
            string pathErr;
            if (!SecurityManager.TryValidateRelativePath(rawRelPath, runDir, out fullPath, out normRel, out pathErr))
            {
                httpStatus = 403;
                error = pathErr;
                return false;
            }
            if (!File.Exists(fullPath))
            {
                httpStatus = 404;
                error = "file_not_found";
                return false;
            }
            if (PathHasReparsePoint(fullPath, _runsRoot))
            {
                httpStatus = 403;
                error = "reparse_point_blocked";
                return false;
            }

            using (FileStream fs = new FileStream(fullPath, FileMode.Open, FileAccess.Read, FileShare.Read))
            {
                if (fs.Length > MAX_RUN_FILE_BYTES)
                {
                    httpStatus = 413;
                    error = "file_too_large";
                    return false;
                }
                int len = (int)fs.Length;
                byte[] buf = new byte[len];
                int read = 0;
                while (read < len)
                {
                    int n = fs.Read(buf, read, len - read);
                    if (n <= 0) break;
                    read += n;
                }
                if (read != len)
                {
                    byte[] exact = new byte[read];
                    Array.Copy(buf, 0, exact, 0, read);
                    bytes = exact;
                }
                else
                {
                    bytes = buf;
                }
            }
            string ext = Path.GetExtension(fullPath).ToLowerInvariant();
            if (ext == ".jpg" || ext == ".jpeg") contentType = "image/jpeg";
            else if (ext == ".png") contentType = "image/png";
            else if (ext == ".json") contentType = "application/json; charset=utf-8";
            else if (ext == ".jsonl" || ext == ".log" || ext == ".txt") contentType = "text/plain; charset=utf-8";
            httpStatus = 200;
            return true;
        }
    }
}
