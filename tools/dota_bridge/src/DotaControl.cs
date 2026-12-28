using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text;
using System.Threading;

namespace WinterCoop.DotaBridge
{
    public sealed class NetconResult
    {
        public bool Ok;
        public bool Connected;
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
                    Process p = Process.GetProcessById(pid);
                    spawnedAlive = (!p.HasExited && string.Equals(p.ProcessName, "dota2", StringComparison.OrdinalIgnoreCase));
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
            if (width <= 0) width = 1280;
            if (height <= 0) height = 720;

            string argString;
            string flagError;
            if (!SecurityManager.TryBuildSafeDotaArgs(
                addon, map, width, height, netconPort, autotestCase, svCheats, hostTimescale, novid, nojoy, extraFlags,
                out argString, out flagError))
            {
                httpStatus = 400;
                payload["ok"] = false;
                payload["error"] = flagError;
                return false;
            }

            // Re-extract effective netcon port if overridden via extraFlags
            string[] tokens = argString.Split(' ');
            for (int i = 0; i + 1 < tokens.Length; i++)
            {
                if (tokens[i] == "-netconport")
                {
                    int parsedPort;
                    if (int.TryParse(tokens[i + 1], out parsedPort))
                    {
                        netconPort = parsedPort;
                    }
                }
            }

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

                Process proc = Process.Start(psi);
                if (proc == null)
                {
                    httpStatus = 500;
                    payload["ok"] = false;
                    payload["error"] = "process_start_returned_null";
                    return false;
                }

                lock (_lock)
                {
                    _spawnedPid = proc.Id;
                    _launchUtc = DateTime.UtcNow;
                    _lastLaunchArgs = argString;
                    _activeNetconPort = netconPort;
                }

                httpStatus = 200;
                payload["ok"] = true;
                payload["pid"] = proc.Id;
                payload["netcon_port"] = netconPort;
                payload["args"] = argString;
                return true;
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
                    Process proc = Process.GetProcessById(pid);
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

        public bool ProbeNetconConnected()
        {
            int port = ActiveNetconPort;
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

        public NetconResult SendConsoleCommand(string command, int timeoutMs)
        {
            NetconResult res = new NetconResult();
            res.Command = command ?? "";
            res.Response = "";

            if (string.IsNullOrWhiteSpace(command))
            {
                res.Ok = false;
                res.Error = "command_empty";
                return res;
            }
            if (command.Length > 1024)
            {
                res.Ok = false;
                res.Error = "command_too_long";
                return res;
            }
            if (command.IndexOf('\r') >= 0 || command.IndexOf('\n') >= 0 || command.IndexOf('\0') >= 0)
            {
                res.Ok = false;
                res.Error = "command_contains_control_chars";
                return res;
            }

            if (timeoutMs < 200) timeoutMs = 200;
            if (timeoutMs > 800) timeoutMs = 800;

            int port = ActiveNetconPort;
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
                        res.Error = "netcon_connect_timeout";
                        res.ElapsedMs = (int)sw.ElapsedMilliseconds;
                        return res;
                    }
                    client.EndConnect(ar);
                    lock (_lock) { _lastNetconConnected = true; }
                    res.Connected = true;

                    NetworkStream stream = client.GetStream();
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
                    res.ElapsedMs = (int)sw.ElapsedMilliseconds;
                    return res;
                }
            }
            catch (Exception ex)
            {
                lock (_lock) { _lastNetconConnected = false; }
                res.Ok = false;
                res.Connected = false;
                res.Error = "netcon_error: " + ex.Message;
                res.ElapsedMs = (int)sw.ElapsedMilliseconds;
                return res;
            }
        }

        public LogTailResult ReadLogs(long sinceOffset, int maxBytes, string filter)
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

                    if (line.IndexOf("Script Runtime Error", StringComparison.OrdinalIgnoreCase) >= 0 ||
                        line.IndexOf("[WC] ERROR", StringComparison.OrdinalIgnoreCase) >= 0 ||
                        line.IndexOf("[WC][ERROR]", StringComparison.OrdinalIgnoreCase) >= 0)
                    {
                        res.LuaErrorCount++;
                        if (res.LuaErrors.Count < 100) res.LuaErrors.Add(line);
                    }
                    if (line.IndexOf("ERROR_FILEOPEN", StringComparison.OrdinalIgnoreCase) >= 0)
                    {
                        res.FileOpenErrorCount++;
                        if (res.FileOpenErrors.Count < 100) res.FileOpenErrors.Add(line);
                    }
                    if (line.IndexOf("[WC][PROBE]", StringComparison.Ordinal) >= 0)
                    {
                        res.Probes.Add(line);
                    }
                    if (line.IndexOf("[WC][AUTOTEST]", StringComparison.Ordinal) >= 0)
                    {
                        res.AutotestEvents.Add(line);
                    }

                    if (!hasFilter || line.IndexOf(filter, StringComparison.OrdinalIgnoreCase) >= 0)
                    {
                        res.Lines.Add(line);
                    }
                }
            }

            return res;
        }

        private string GetRunDir(string runId)
        {
            return Path.Combine(_runsRoot, runId);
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
            if (!Directory.Exists(runDir))
            {
                error = "run_not_found";
                return false;
            }

            lock (_lock)
            {
                string framesDir = Path.Combine(runDir, "frames");
                Directory.CreateDirectory(framesDir);
                string fullPath = Path.Combine(framesDir, fileName);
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
            for (int chunk = 0; chunk < 4; chunk++)
            {
                LogTailResult lt = ReadLogs(cursor, 262144, null);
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
            if (Directory.Exists(_runsRoot))
            {
                string[] dirs = Directory.GetDirectories(_runsRoot);
                Array.Sort(dirs, StringComparer.OrdinalIgnoreCase);
                for (int i = dirs.Length - 1; i >= 0; i--)
                {
                    string manifestPath = Path.Combine(dirs[i], "manifest.json");
                    if (File.Exists(manifestPath))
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
            if (!Directory.Exists(runDir))
            {
                httpStatus = 404;
                error = "run_not_found";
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

            bytes = File.ReadAllBytes(fullPath);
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
