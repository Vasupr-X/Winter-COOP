using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Security;
using System.Security.AccessControl;
using System.Security.Cryptography;
using System.Security.Principal;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

namespace WinterCoop.DotaBridge
{
    public sealed class BridgeConfig
    {
        public string BindIp;
        public int Port;
        public int TtlMinutes;
        public string DotaRoot;
        public string ConsoleLogOverride;
        public int NetconPort;
        public List<IPAddress> AllowPeers;
        public bool AllowRemoteResume;
        public bool NoHooks;
        public int TestTargetPid;
        public int TestNetconPid;
        public bool AllowRawConsole;
        public string PilotPolicy;
        public string VConsoleProtocol;
        public string DataDir;
        public string TokenFile;

        public BridgeConfig()
        {
            BindIp = "127.0.0.1";
            Port = 17890;
            TtlMinutes = 30;
            DotaRoot = "";
            ConsoleLogOverride = "";
            NetconPort = 29000;
            AllowPeers = new List<IPAddress>();
            AllowRemoteResume = false;
            NoHooks = false;
            TestTargetPid = 0;
            TestNetconPid = 0;
            AllowRawConsole = false;
            PilotPolicy = "vconsole_pilot";
            VConsoleProtocol = "";

            string localAppData = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            if (string.IsNullOrEmpty(localAppData))
            {
                localAppData = Path.GetTempPath();
            }
            DataDir = Path.Combine(localAppData, "WinterCoopBridge");
            TokenFile = Path.Combine(DataDir, "session.token");
        }

        public string GetEffectiveVConsoleProtocol()
        {
            if (!string.IsNullOrEmpty(VConsoleProtocol))
            {
                return VConsoleProtocol;
            }
            return TestTargetPid == 0 ? "vconsole2" : "plaintext";
        }
    }

    public static class JsonUtil
    {
        private static JavaScriptSerializer CreateSerializer()
        {
            JavaScriptSerializer serializer = new JavaScriptSerializer();
            serializer.MaxJsonLength = 4 * 1024 * 1024;
            return serializer;
        }

        public static string Serialize(object obj)
        {
            return CreateSerializer().Serialize(obj);
        }

        public static Dictionary<string, object> ParseObject(string json)
        {
            if (string.IsNullOrWhiteSpace(json))
            {
                return new Dictionary<string, object>(StringComparer.OrdinalIgnoreCase);
            }
            object parsed = CreateSerializer().DeserializeObject(json);
            Dictionary<string, object> dict = parsed as Dictionary<string, object>;
            if (dict == null)
            {
                throw new ArgumentException("JSON body must be an object");
            }
            Dictionary<string, object> result = new Dictionary<string, object>(StringComparer.OrdinalIgnoreCase);
            foreach (KeyValuePair<string, object> kv in dict)
            {
                result[kv.Key] = kv.Value;
            }
            return result;
        }

        public static string GetString(Dictionary<string, object> dict, string key, string defaultValue)
        {
            object value;
            if (dict == null || !dict.TryGetValue(key, out value) || value == null)
            {
                return defaultValue;
            }
            return Convert.ToString(value, CultureInfo.InvariantCulture);
        }

        public static bool HasKey(Dictionary<string, object> dict, string key)
        {
            return dict != null && dict.ContainsKey(key) && dict[key] != null;
        }

        public static int GetInt(Dictionary<string, object> dict, string key, int defaultValue)
        {
            object value;
            if (dict == null || !dict.TryGetValue(key, out value) || value == null)
            {
                return defaultValue;
            }
            if (value is int) return (int)value;
            if (value is long) return (int)(long)value;
            if (value is decimal) return (int)(decimal)value;
            if (value is double) return (int)(double)value;
            int parsed;
            if (int.TryParse(Convert.ToString(value, CultureInfo.InvariantCulture), NumberStyles.Integer, CultureInfo.InvariantCulture, out parsed))
            {
                return parsed;
            }
            throw new ArgumentException(string.Format("Invalid integer for field '{0}'", key));
        }

        public static double GetDouble(Dictionary<string, object> dict, string key, double defaultValue)
        {
            object value;
            if (dict == null || !dict.TryGetValue(key, out value) || value == null)
            {
                return defaultValue;
            }
            if (value is double) return (double)value;
            if (value is float) return (double)(float)value;
            if (value is decimal) return (double)(decimal)value;
            if (value is int) return (double)(int)value;
            if (value is long) return (double)(long)value;
            double parsed;
            if (double.TryParse(Convert.ToString(value, CultureInfo.InvariantCulture), NumberStyles.Float, CultureInfo.InvariantCulture, out parsed))
            {
                return parsed;
            }
            throw new ArgumentException(string.Format("Invalid number for field '{0}'", key));
        }

        public static bool GetBool(Dictionary<string, object> dict, string key, bool defaultValue)
        {
            object value;
            if (dict == null || !dict.TryGetValue(key, out value) || value == null)
            {
                return defaultValue;
            }
            if (value is bool) return (bool)value;
            bool parsed;
            if (bool.TryParse(Convert.ToString(value, CultureInfo.InvariantCulture), out parsed))
            {
                return parsed;
            }
            throw new ArgumentException(string.Format("Invalid boolean for field '{0}'", key));
        }

        public static List<string> GetStringList(Dictionary<string, object> dict, string key)
        {
            List<string> list = new List<string>();
            object value;
            if (dict == null || !dict.TryGetValue(key, out value) || value == null)
            {
                return list;
            }
            object[] arr = value as object[];
            if (arr != null)
            {
                for (int i = 0; i < arr.Length; i++)
                {
                    if (arr[i] != null)
                    {
                        list.Add(Convert.ToString(arr[i], CultureInfo.InvariantCulture));
                    }
                }
                return list;
            }
            System.Collections.ArrayList al = value as System.Collections.ArrayList;
            if (al != null)
            {
                for (int i = 0; i < al.Count; i++)
                {
                    if (al[i] != null)
                    {
                        list.Add(Convert.ToString(al[i], CultureInfo.InvariantCulture));
                    }
                }
                return list;
            }
            string single = value as string;
            if (single != null)
            {
                list.Add(single);
            }
            return list;
        }
    }

    public sealed class SecurityManager
    {
        private static readonly Regex SafeIdRegex = new Regex("^[A-Za-z0-9][A-Za-z0-9_.-]{0,63}$", RegexOptions.Compiled);
        private static readonly Regex AlnumTokenRegex = new Regex("^[A-Za-z0-9_-]{1,64}$", RegexOptions.Compiled);
        private static readonly Regex AutotestCaseRegex = new Regex("^[A-Za-z0-9_.-]{1,64}$", RegexOptions.Compiled);
        private static readonly char[] ForbiddenMetaChars = new char[] { ';', '&', '|', '`', '$', '"', '\'', '<', '>', '\r', '\n', '\0' };
        private static readonly char[] ForbiddenConsoleMetaChars = new char[] { ';', '&', '|', '`', '$', '\r', '\n', '\0' };
        private static readonly char[] ForbiddenConsoleArgChars = new char[] { ';', '&', '|', '`', '$', '"', '\'', '<', '>', '\\', '\r', '\n', '\0' };
        private static readonly HashSet<string> ReservedDeviceNames = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
        {
            "CON", "PRN", "AUX", "NUL",
            "COM1", "COM2", "COM3", "COM4", "COM5", "COM6", "COM7", "COM8", "COM9",
            "LPT1", "LPT2", "LPT3", "LPT4", "LPT5", "LPT6", "LPT7", "LPT8", "LPT9"
        };
        private static readonly HashSet<string> ExplicitForbiddenConsoleVerbs = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
        {
            "bind", "unbind", "unbindall", "alias", "exec", "con_logfile", "host_writeconfig", "connect"
        };

        private readonly BridgeConfig _config;
        private readonly IPAddress _validatedBindIp;
        private readonly byte[] _sessionTokenBytes;
        private readonly string _sessionTokenHex;
        private readonly DateTime _startedUtc;
        private readonly DateTime _expiresUtc;
        private bool _tokenWritten;

        public SecurityManager(BridgeConfig config)
        {
            if (config == null) throw new ArgumentNullException("config");
            _config = config;

            if (config.TtlMinutes < 1 || config.TtlMinutes > 180)
            {
                throw new SecurityException("TTL minutes must be between 1 and 180");
            }
            if (config.Port < 1024 || config.Port > 65535)
            {
                throw new SecurityException("Bridge port must be between 1024 and 65535");
            }
            if (config.NetconPort < 1024 || config.NetconPort > 65535)
            {
                throw new SecurityException("Netcon port must be between 1024 and 65535");
            }

            string policy = string.IsNullOrWhiteSpace(config.PilotPolicy) ? "vconsole_pilot" : config.PilotPolicy.Trim().ToLowerInvariant();
            if (policy != "vconsole_pilot" && policy != "strict_capture" && policy != "full")
            {
                throw new SecurityException(string.Format("Invalid --pilot-policy '{0}' (expected vconsole_pilot, strict_capture, or full)", config.PilotPolicy));
            }
            config.PilotPolicy = policy;

            string proto = string.IsNullOrWhiteSpace(config.VConsoleProtocol) ? "" : config.VConsoleProtocol.Trim().ToLowerInvariant();
            if (proto != "" && proto != "vconsole2" && proto != "plaintext")
            {
                throw new SecurityException(string.Format("Invalid --vconsole-protocol '{0}' (expected vconsole2 or plaintext)", config.VConsoleProtocol));
            }
            config.VConsoleProtocol = proto;

            if (config.AllowRawConsole && config.PilotPolicy != "full")
            {
                throw new SecurityException("--allow-raw-console is forbidden unless --pilot-policy full is explicitly set");
            }

            _validatedBindIp = ValidateBindIp(config.BindIp);

            // Validate optional --allow-peers list strictly (must still stay within 127.0.0.1 or 100.64.0.0/10)
            for (int i = 0; i < config.AllowPeers.Count; i++)
            {
                IPAddress peer = NormalizeIpv4(config.AllowPeers[i]);
                if (peer == null || (!IsLoopback127(peer) && !IsTailscaleCgnat(peer)))
                {
                    throw new SecurityException(string.Format("Refusing non-local/non-Tailscale peer IP in --allow-peers: {0}", config.AllowPeers[i]));
                }
                config.AllowPeers[i] = peer;
            }

            // Generate 256-bit ephemeral bearer token
            byte[] raw = new byte[32];
            using (RNGCryptoServiceProvider rng = new RNGCryptoServiceProvider())
            {
                rng.GetBytes(raw);
            }
            _sessionTokenHex = ToLowerHex(raw);
            _sessionTokenBytes = Encoding.ASCII.GetBytes(_sessionTokenHex);

            _startedUtc = DateTime.UtcNow;
            _expiresUtc = _startedUtc.AddMinutes(config.TtlMinutes);
        }

        public IPAddress ValidatedBindIp { get { return _validatedBindIp; } }
        public DateTime StartedUtc { get { return _startedUtc; } }
        public DateTime ExpiresUtc { get { return _expiresUtc; } }
        public bool IsExpired { get { return DateTime.UtcNow >= _expiresUtc; } }
        public string TokenPrefix { get { return _sessionTokenHex.Substring(0, 8); } }

        public static string ToLowerHex(byte[] data)
        {
            char[] hex = new char[data.Length * 2];
            const string digits = "0123456789abcdef";
            for (int i = 0; i < data.Length; i++)
            {
                hex[i * 2] = digits[(data[i] >> 4) & 0xF];
                hex[i * 2 + 1] = digits[data[i] & 0xF];
            }
            return new string(hex);
        }

        public static IPAddress NormalizeIpv4(IPAddress addr)
        {
            if (addr == null) return null;
            if (addr.AddressFamily == AddressFamily.InterNetwork)
            {
                return addr;
            }
            if (addr.IsIPv4MappedToIPv6)
            {
                return addr.MapToIPv4();
            }
            return null;
        }

        public static bool IsLoopback127(IPAddress ip)
        {
            ip = NormalizeIpv4(ip);
            if (ip == null) return false;
            byte[] b = ip.GetAddressBytes();
            return b.Length == 4 && b[0] == 127 && b[1] == 0 && b[2] == 0 && b[3] == 1;
        }

        public static bool IsTailscaleCgnat(IPAddress ip)
        {
            ip = NormalizeIpv4(ip);
            if (ip == null) return false;
            byte[] b = ip.GetAddressBytes();
            // 100.64.0.0/10 => 100.64.0.0 .. 100.127.255.255
            return b.Length == 4 && b[0] == 100 && b[1] >= 64 && b[1] <= 127;
        }

        public static bool IsAssignedToLocalInterface(IPAddress targetIp)
        {
            targetIp = NormalizeIpv4(targetIp);
            if (targetIp == null) return false;
            NetworkInterface[] nics = NetworkInterface.GetAllNetworkInterfaces();
            for (int i = 0; i < nics.Length; i++)
            {
                IPInterfaceProperties props = nics[i].GetIPProperties();
                UnicastIPAddressInformationCollection addrs = props.UnicastAddresses;
                for (int j = 0; j < addrs.Count; j++)
                {
                    IPAddress candidate = NormalizeIpv4(addrs[j].Address);
                    if (candidate != null && candidate.Equals(targetIp))
                    {
                        return true;
                    }
                }
            }
            return false;
        }

        public static IPAddress ValidateBindIp(string bindIp)
        {
            if (string.IsNullOrWhiteSpace(bindIp))
            {
                throw new SecurityException("Bind IP cannot be empty");
            }
            string trimmed = bindIp.Trim();
            if (trimmed == "0.0.0.0" || trimmed == "*" || trimmed == "+" || trimmed == "::" || trimmed == "[::]")
            {
                throw new SecurityException(string.Format("HARD REFUSAL: wildcard bind '{0}' is forbidden", trimmed));
            }
            IPAddress parsed;
            if (!IPAddress.TryParse(trimmed, out parsed))
            {
                throw new SecurityException(string.Format("HARD REFUSAL: invalid bind IP '{0}'", trimmed));
            }
            IPAddress ipv4 = NormalizeIpv4(parsed);
            if (ipv4 == null)
            {
                throw new SecurityException(string.Format("HARD REFUSAL: only IPv4 127.0.0.1 or local 100.64.0.0/10 is allowed (got '{0}')", trimmed));
            }
            if (IsLoopback127(ipv4))
            {
                return ipv4;
            }
            if (!IsTailscaleCgnat(ipv4))
            {
                throw new SecurityException(string.Format("HARD REFUSAL: bind IP '{0}' is outside 127.0.0.1 and Tailscale CGNAT 100.64.0.0/10", ipv4));
            }
            if (!IsAssignedToLocalInterface(ipv4))
            {
                throw new SecurityException(string.Format("HARD REFUSAL: Tailscale IP '{0}' is not assigned to any local network interface", ipv4));
            }
            return ipv4;
        }

        public bool IsPeerAllowed(IPAddress remoteAddress)
        {
            IPAddress ipv4 = NormalizeIpv4(remoteAddress);
            if (ipv4 == null) return false;

            bool inSafeRange = IsLoopback127(ipv4) || IsTailscaleCgnat(ipv4);
            if (!inSafeRange) return false;

            if (_config.AllowPeers != null && _config.AllowPeers.Count > 0)
            {
                for (int i = 0; i < _config.AllowPeers.Count; i++)
                {
                    if (_config.AllowPeers[i].Equals(ipv4))
                    {
                        return true;
                    }
                }
                return false;
            }
            return true;
        }

        public void WriteSessionTokenFile()
        {
            string fullPath = Path.GetFullPath(_config.TokenFile);
            string dir = Path.GetDirectoryName(fullPath);
            if (string.IsNullOrEmpty(dir))
            {
                throw new SecurityException("Invalid token file path");
            }
            EnsureNotInsideGitRepo(dir);

            bool createdDir = false;
            if (!Directory.Exists(dir))
            {
                Directory.CreateDirectory(dir);
                createdDir = true;
            }
            FileAttributes dirAttrs = File.GetAttributes(dir);
            if ((dirAttrs & FileAttributes.ReparsePoint) != 0)
            {
                throw new SecurityException(string.Format("HARD REFUSAL: token directory '{0}' is a reparse point", dir));
            }
            if (ShouldRestrictDirectoryAcl(dir, createdDir))
            {
                RestrictDirectoryToCurrentUser(dir);
            }

            if (File.Exists(fullPath))
            {
                FileAttributes existingAttrs = File.GetAttributes(fullPath);
                if ((existingAttrs & FileAttributes.ReparsePoint) != 0)
                {
                    throw new SecurityException(string.Format("HARD REFUSAL: token file '{0}' is a reparse point", fullPath));
                }
                File.Delete(fullPath);
            }

            FileSecurity fileSecurity = BuildCurrentUserFileSecurity();
            byte[] tokenBytes = new UTF8Encoding(false).GetBytes(_sessionTokenHex);
            using (FileStream fs = new FileStream(
                fullPath,
                FileMode.CreateNew,
                FileSystemRights.FullControl,
                FileShare.None,
                4096,
                FileOptions.None,
                fileSecurity))
            {
                fs.Write(tokenBytes, 0, tokenBytes.Length);
                fs.Flush();
            }
            _tokenWritten = true;
        }

        private static bool ShouldRestrictDirectoryAcl(string dir, bool createdDir)
        {
            string full = Path.GetFullPath(dir).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
            string leaf = Path.GetFileName(full);
            if (!string.Equals(leaf, "WinterCoopBridge", StringComparison.OrdinalIgnoreCase))
            {
                return false;
            }
            if (IsSharedSystemFolder(full))
            {
                return false;
            }
            // Dedicated WinterCoopBridge folder (created or already owned)
            if (createdDir)
            {
                return true;
            }
            string localAppData = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            if (!string.IsNullOrEmpty(localAppData))
            {
                string expectedDefault = Path.GetFullPath(Path.Combine(localAppData, "WinterCoopBridge")).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
                if (string.Equals(full, expectedDefault, StringComparison.OrdinalIgnoreCase))
                {
                    return true;
                }
            }
            return false;
        }

        private static bool IsSharedSystemFolder(string fullDir)
        {
            Environment.SpecialFolder[] shared = new Environment.SpecialFolder[]
            {
                Environment.SpecialFolder.Desktop,
                Environment.SpecialFolder.DesktopDirectory,
                Environment.SpecialFolder.MyDocuments,
                Environment.SpecialFolder.UserProfile,
                Environment.SpecialFolder.LocalApplicationData,
                Environment.SpecialFolder.ApplicationData,
                Environment.SpecialFolder.CommonApplicationData,
                Environment.SpecialFolder.Windows,
                Environment.SpecialFolder.System
            };
            string norm = Path.GetFullPath(fullDir).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
            string tempNorm = Path.GetFullPath(Path.GetTempPath()).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
            if (string.Equals(norm, tempNorm, StringComparison.OrdinalIgnoreCase)) return true;
            if (string.Equals(norm, Path.GetPathRoot(norm).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar), StringComparison.OrdinalIgnoreCase)) return true;
            for (int i = 0; i < shared.Length; i++)
            {
                string p = Environment.GetFolderPath(shared[i]);
                if (!string.IsNullOrEmpty(p))
                {
                    string sp = Path.GetFullPath(p).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
                    if (string.Equals(norm, sp, StringComparison.OrdinalIgnoreCase)) return true;
                }
            }
            return false;
        }

        public void DeleteSessionTokenFile()
        {
            if (!_tokenWritten) return;
            try
            {
                if (File.Exists(_config.TokenFile))
                {
                    File.Delete(_config.TokenFile);
                }
            }
            catch
            {
                // Best-effort cleanup on shutdown
            }
            _tokenWritten = false;
        }

        private static void EnsureNotInsideGitRepo(string dir)
        {
            DirectoryInfo cur = new DirectoryInfo(dir);
            while (cur != null)
            {
                string gitPath = Path.Combine(cur.FullName, ".git");
                if (Directory.Exists(gitPath) || File.Exists(gitPath))
                {
                    throw new SecurityException(string.Format("HARD REFUSAL: token file directory '{0}' is inside a Git repository", dir));
                }
                cur = cur.Parent;
            }
        }

        private static void RestrictDirectoryToCurrentUser(string dir)
        {
            SecurityIdentifier currentUser = WindowsIdentity.GetCurrent().User;
            DirectorySecurity security = new DirectorySecurity();
            security.SetAccessRuleProtection(true, false);
            FileSystemAccessRule rule = new FileSystemAccessRule(
                currentUser,
                FileSystemRights.FullControl,
                InheritanceFlags.ContainerInherit | InheritanceFlags.ObjectInherit,
                PropagationFlags.None,
                AccessControlType.Allow);
            security.AddAccessRule(rule);
            Directory.SetAccessControl(dir, security);
        }

        private static FileSecurity BuildCurrentUserFileSecurity()
        {
            SecurityIdentifier currentUser = WindowsIdentity.GetCurrent().User;
            FileSecurity security = new FileSecurity();
            security.SetAccessRuleProtection(true, false);
            FileSystemAccessRule rule = new FileSystemAccessRule(
                currentUser,
                FileSystemRights.FullControl,
                AccessControlType.Allow);
            security.AddAccessRule(rule);
            return security;
        }

        public bool ValidateAuthorizationHeader(string authHeader)
        {
            if (string.IsNullOrEmpty(authHeader)) return false;
            const string prefix = "Bearer ";
            if (authHeader.Length <= prefix.Length) return false;
            if (!authHeader.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)) return false;

            string candidate = authHeader.Substring(prefix.Length).Trim();
            byte[] candidateBytes = Encoding.ASCII.GetBytes(candidate);
            return ConstantTimeEquals(_sessionTokenBytes, candidateBytes);
        }

        public static bool ConstantTimeEquals(byte[] expected, byte[] actual)
        {
            if (expected == null || actual == null) return false;
            int diff = expected.Length ^ actual.Length;
            int maxLen = expected.Length > actual.Length ? expected.Length : actual.Length;
            for (int i = 0; i < maxLen; i++)
            {
                byte a = i < expected.Length ? expected[i] : (byte)0;
                byte b = i < actual.Length ? actual[i] : (byte)0;
                diff |= (a ^ b);
            }
            return diff == 0;
        }

        public static bool ConstantTimeEqualsString(string expected, string actual)
        {
            if (expected == null || actual == null) return false;
            return ConstantTimeEquals(Encoding.UTF8.GetBytes(expected), Encoding.UTF8.GetBytes(actual));
        }

        public static bool ContainsForbiddenMetaChars(string value)
        {
            if (string.IsNullOrEmpty(value)) return false;
            return value.IndexOfAny(ForbiddenMetaChars) >= 0;
        }

        public static bool IsReservedDeviceName(string segment)
        {
            if (string.IsNullOrEmpty(segment)) return false;
            int dot = segment.IndexOf('.');
            string stem = (dot >= 0 ? segment.Substring(0, dot) : segment).TrimEnd(' ', '.');
            return ReservedDeviceNames.Contains(stem);
        }

        public static bool IsValidSafeId(string id)
        {
            if (string.IsNullOrEmpty(id)) return false;
            if (id.Contains("..")) return false;
            if (id.EndsWith(" ") || id.EndsWith(".")) return false;
            if (IsReservedDeviceName(id)) return false;
            return SafeIdRegex.IsMatch(id);
        }

        public static bool ValidateConsoleCommand(string cmd, bool allowRawConsole, out int httpStatus, out string error)
        {
            httpStatus = 200;
            error = null;

            if (string.IsNullOrWhiteSpace(cmd))
            {
                httpStatus = 400;
                error = "command_empty";
                return false;
            }
            if (cmd.Length > 1024)
            {
                httpStatus = 400;
                error = "command_too_long";
                return false;
            }
            if (cmd.IndexOf('\r') >= 0 || cmd.IndexOf('\n') >= 0 || cmd.IndexOf('\0') >= 0)
            {
                httpStatus = 403;
                error = "command_contains_control_chars";
                return false;
            }

            if (allowRawConsole)
            {
                return true;
            }

            if (cmd.IndexOfAny(ForbiddenConsoleMetaChars) >= 0)
            {
                httpStatus = 403;
                error = "command_forbidden_metachars";
                return false;
            }
            for (int i = 0; i < cmd.Length; i++)
            {
                if (cmd[i] < 32 || cmd[i] > 126)
                {
                    httpStatus = 403;
                    error = "command_contains_non_ascii_or_control";
                    return false;
                }
            }

            string trimmed = cmd.Trim();
            string[] tokens = trimmed.Split(new char[] { ' ', '\t' }, StringSplitOptions.RemoveEmptyEntries);
            if (tokens.Length == 0)
            {
                httpStatus = 400;
                error = "command_empty";
                return false;
            }

            string verb = tokens[0].ToLowerInvariant();
            if (ExplicitForbiddenConsoleVerbs.Contains(verb) || verb.StartsWith("script_", StringComparison.Ordinal))
            {
                httpStatus = 403;
                error = "command_forbidden:" + verb;
                return false;
            }

            if (verb == "jpeg" || verb == "status" || verb == "quit")
            {
                if (tokens.Length != 1)
                {
                    httpStatus = 403;
                    error = "command_unexpected_args:" + verb;
                    return false;
                }
                return true;
            }
            if (verb == "sv_cheats")
            {
                if (tokens.Length != 2 || (tokens[1] != "0" && tokens[1] != "1"))
                {
                    httpStatus = 403;
                    error = "sv_cheats_only_0_or_1_allowed";
                    return false;
                }
                return true;
            }
            if (verb == "host_timescale")
            {
                double ts;
                if (tokens.Length != 2 ||
                    !double.TryParse(tokens[1], NumberStyles.Float, CultureInfo.InvariantCulture, out ts) ||
                    double.IsNaN(ts) || double.IsInfinity(ts) || ts < 0.1 || ts > 4.0)
                {
                    httpStatus = 403;
                    error = "host_timescale_out_of_range_0.1_4.0";
                    return false;
                }
                return true;
            }
            if (verb == "dota_launch_custom_game")
            {
                if (tokens.Length != 3 || !IsValidAlnumToken(tokens[1]) || !IsValidAlnumToken(tokens[2]))
                {
                    httpStatus = 403;
                    error = "invalid_dota_launch_custom_game_args";
                    return false;
                }
                return true;
            }
            if (verb == "wc_tt" || verb == "wc_cmd" || verb == "wc_probe" || verb == "wc_autotest" || verb == "echo")
            {
                for (int i = 1; i < tokens.Length; i++)
                {
                    if (tokens[i].IndexOfAny(ForbiddenConsoleArgChars) >= 0)
                    {
                        httpStatus = 403;
                        error = "command_forbidden_arg_chars";
                        return false;
                    }
                }
                return true;
            }

            httpStatus = 403;
            error = "command_not_allowlisted:" + verb;
            return false;
        }

        public static bool IsValidAutotestCase(string caseName)
        {
            if (string.IsNullOrEmpty(caseName)) return false;
            if (ContainsForbiddenMetaChars(caseName) || caseName.Contains("..")) return false;
            if (caseName.StartsWith(".") || caseName.EndsWith(".")) return false;
            return AutotestCaseRegex.IsMatch(caseName);
        }

        public static bool ValidatePilotConsoleCommand(string cmd, out string canonicalCmd, out int httpStatus, out string error)
        {
            canonicalCmd = null;
            if (!ValidateConsoleCommand(cmd, false, out httpStatus, out error))
            {
                return false;
            }
            string[] tokens = cmd.Trim().Split(new char[] { ' ', '\t' }, StringSplitOptions.RemoveEmptyEntries);
            if (tokens.Length == 1 && string.Equals(tokens[0], "wc_probe", StringComparison.OrdinalIgnoreCase))
            {
                canonicalCmd = "wc_probe";
                httpStatus = 200;
                error = null;
                return true;
            }
            if (tokens.Length == 2 && string.Equals(tokens[0], "wc_autotest", StringComparison.OrdinalIgnoreCase))
            {
                string arg = tokens[1];
                if (string.Equals(arg, "stop", StringComparison.OrdinalIgnoreCase))
                {
                    canonicalCmd = "wc_autotest stop";
                    httpStatus = 200;
                    error = null;
                    return true;
                }
                if (IsValidAutotestCase(arg))
                {
                    canonicalCmd = "wc_autotest " + arg;
                    httpStatus = 200;
                    error = null;
                    return true;
                }
            }
            httpStatus = 403;
            error = "pilot_policy_denied";
            return false;
        }

        public static bool TryGetVScriptAckMarkers(string command, out string[] markers)
        {
            markers = null;
            if (string.IsNullOrWhiteSpace(command)) return false;
            string[] tokens = command.Trim().Split(new char[] { ' ', '\t' }, StringSplitOptions.RemoveEmptyEntries);
            if (tokens.Length == 0) return false;
            string verb = tokens[0].ToLowerInvariant();
            if (verb == "wc_probe")
            {
                markers = new string[] { "[WC][PROBE] {" };
                return true;
            }
            if (verb == "wc_autotest" && tokens.Length >= 2)
            {
                string arg = tokens[1];
                if (string.Equals(arg, "stop", StringComparison.OrdinalIgnoreCase))
                {
                    markers = new string[] { "[WC][AUTOTEST] CASE_DONE", "[WC][AUTOTEST] STOPPED" };
                }
                else if (Regex.IsMatch(arg, @"^capture_ack\.[0-9]+-[0-9]+$"))
                {
                    markers = new string[] { "[WC][AUTOTEST] CAPTURE_ACK token=" + arg.Substring("capture_ack.".Length) + " accepted" };
                }
                else
                {
                    markers = new string[] { "[WC][AUTOTEST] CASE_START case=" + arg };
                }
                return true;
            }
            if (verb == "wc_tt" && tokens.Length >= 2)
            {
                markers = new string[] { "[WC][AUTOTEST] TT_RESULT" };
                return true;
            }
            if (verb == "wc_cmd" && tokens.Length >= 2)
            {
                markers = new string[] { "[WC][AUTOTEST] CMD_DONE" };
                return true;
            }
            return false;
        }

        public static bool IsValidAlnumToken(string token)
        {
            if (string.IsNullOrEmpty(token)) return false;
            if (ContainsForbiddenMetaChars(token)) return false;
            return AlnumTokenRegex.IsMatch(token);
        }

        public static bool TryValidateRelativePath(string rawRelPath, string baseDir, out string fullResolvedPath, out string normalizedRelPath, out string error)
        {
            fullResolvedPath = null;
            normalizedRelPath = null;
            error = null;

            if (string.IsNullOrWhiteSpace(rawRelPath))
            {
                error = "path_empty";
                return false;
            }
            if (ContainsForbiddenMetaChars(rawRelPath))
            {
                error = "path_forbidden_chars";
                return false;
            }

            string decoded = rawRelPath;
            try
            {
                decoded = Uri.UnescapeDataString(rawRelPath);
                // Guard against double-encoded traversal
                string decodedTwice = Uri.UnescapeDataString(decoded);
                if (decodedTwice.IndexOf("..", StringComparison.Ordinal) >= 0 || decodedTwice.IndexOf(':') >= 0)
                {
                    error = "path_traversal_blocked";
                    return false;
                }
            }
            catch
            {
                error = "path_encoding_invalid";
                return false;
            }

            if (ContainsForbiddenMetaChars(decoded) || decoded.Contains("%") || decoded.Contains(":") || Path.IsPathRooted(decoded))
            {
                error = "path_traversal_blocked";
                return false;
            }

            string unified = decoded.Replace('\\', '/');
            if (unified.StartsWith("/") || unified.EndsWith("/"))
            {
                error = "path_traversal_blocked";
                return false;
            }

            string[] segments = unified.Split('/');
            for (int i = 0; i < segments.Length; i++)
            {
                string seg = segments[i];
                if (string.IsNullOrEmpty(seg) || seg == "." || seg == ".." || seg.Contains(".."))
                {
                    error = "path_traversal_blocked";
                    return false;
                }
                if (seg.EndsWith(" ") || seg.EndsWith(".") || IsReservedDeviceName(seg))
                {
                    error = "path_reserved_device_name";
                    return false;
                }
                if (seg.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0)
                {
                    error = "path_invalid_chars";
                    return false;
                }
            }

            string baseFull = Path.GetFullPath(baseDir);
            if (!baseFull.EndsWith(Path.DirectorySeparatorChar.ToString()))
            {
                baseFull = baseFull + Path.DirectorySeparatorChar;
            }
            string candidate = Path.GetFullPath(Path.Combine(baseFull, string.Join(Path.DirectorySeparatorChar.ToString(), segments)));
            if (!candidate.StartsWith(baseFull, StringComparison.OrdinalIgnoreCase))
            {
                error = "path_escapes_root";
                return false;
            }

            fullResolvedPath = candidate;
            normalizedRelPath = string.Join("/", segments);
            return true;
        }

        public static bool TryBuildSafeDotaArgs(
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
            out string argString,
            out string error)
        {
            argString = null;
            error = null;

            if (!IsValidAlnumToken(addon))
            {
                error = "invalid_addon_name";
                return false;
            }
            if (!IsValidAlnumToken(map))
            {
                error = "invalid_map_name";
                return false;
            }
            if (width < 640 || width > 3840)
            {
                error = "width_out_of_range_640_3840";
                return false;
            }
            if (height < 480 || height > 2160)
            {
                error = "height_out_of_range_480_2160";
                return false;
            }
            if (netconPort < 1024 || netconPort > 65535)
            {
                error = "netcon_port_out_of_range_1024_65535";
                return false;
            }
            if (!string.IsNullOrEmpty(autotestCase))
            {
                if (ContainsForbiddenMetaChars(autotestCase) || autotestCase.Contains("..") || !AutotestCaseRegex.IsMatch(autotestCase))
                {
                    error = "invalid_autotest_case";
                    return false;
                }
            }
            if (hostTimescale.HasValue)
            {
                if (double.IsNaN(hostTimescale.Value) || double.IsInfinity(hostTimescale.Value) || hostTimescale.Value < 0.1 || hostTimescale.Value > 4.0)
                {
                    error = "host_timescale_out_of_range_0.1_4.0";
                    return false;
                }
            }

            // Validate any extraFlags strictly against allowlist
            List<string> validatedExtras = new List<string>();
            if (extraFlags != null)
            {
                int i = 0;
                while (i < extraFlags.Count)
                {
                    string tok = extraFlags[i];
                    if (string.IsNullOrWhiteSpace(tok) || ContainsForbiddenMetaChars(tok))
                    {
                        error = string.Format("forbidden_flag_or_metachar:{0}", tok ?? "");
                        return false;
                    }
                    tok = tok.Trim();
                    string low = tok.ToLowerInvariant();
                    if (low == "-insecure" || low == "-console" || low == "-condebug" || low == "-windowed" || low == "-noborder" || low == "-novid" || low == "-nojoy")
                    {
                        if (!validatedExtras.Contains(low)) validatedExtras.Add(low);
                        i++;
                    }
                    else if (low == "-w" || low == "-h" || low == "-netconport")
                    {
                        if (i + 1 >= extraFlags.Count) { error = "missing_value_for_" + low; return false; }
                        int num;
                        if (!int.TryParse(extraFlags[i + 1], NumberStyles.Integer, CultureInfo.InvariantCulture, out num))
                        {
                            error = "invalid_numeric_value_for_" + low;
                            return false;
                        }
                        if (low == "-w" && (num < 640 || num > 3840)) { error = "width_out_of_range_640_3840"; return false; }
                        if (low == "-h" && (num < 480 || num > 2160)) { error = "height_out_of_range_480_2160"; return false; }
                        if (low == "-netconport")
                        {
                            if (num < 1024 || num > 65535) { error = "netcon_port_out_of_range_1024_65535"; return false; }
                            if (num != netconPort) { error = "netcon_port_override_forbidden"; return false; }
                        }
                        if (low == "-w") width = num;
                        else if (low == "-h") height = num;
                        i += 2;
                    }
                    else if (low == "+sv_cheats")
                    {
                        if (i + 1 >= extraFlags.Count || extraFlags[i + 1].Trim() != "1")
                        {
                            error = "only_sv_cheats_1_allowed";
                            return false;
                        }
                        svCheats = true;
                        i += 2;
                    }
                    else if (low == "+host_timescale")
                    {
                        if (i + 1 >= extraFlags.Count) { error = "missing_value_for_host_timescale"; return false; }
                        double ts;
                        if (!double.TryParse(extraFlags[i + 1], NumberStyles.Float, CultureInfo.InvariantCulture, out ts) || double.IsNaN(ts) || double.IsInfinity(ts) || ts < 0.1 || ts > 4.0)
                        {
                            error = "host_timescale_out_of_range_0.1_4.0";
                            return false;
                        }
                        hostTimescale = ts;
                        i += 2;
                    }
                    else if (low == "+wc_autotest_case")
                    {
                        if (i + 1 >= extraFlags.Count) { error = "missing_value_for_wc_autotest_case"; return false; }
                        string tc = extraFlags[i + 1].Trim();
                        if (ContainsForbiddenMetaChars(tc) || tc.Contains("..") || !AutotestCaseRegex.IsMatch(tc))
                        {
                            error = "invalid_autotest_case";
                            return false;
                        }
                        autotestCase = tc;
                        i += 2;
                    }
                    else if (low == "+dota_launch_custom_game")
                    {
                        if (i + 2 >= extraFlags.Count) { error = "missing_args_for_dota_launch_custom_game"; return false; }
                        string ea = extraFlags[i + 1].Trim();
                        string em = extraFlags[i + 2].Trim();
                        if (!IsValidAlnumToken(ea) || !IsValidAlnumToken(em))
                        {
                            error = "invalid_custom_game_tokens";
                            return false;
                        }
                        addon = ea;
                        map = em;
                        i += 3;
                    }
                    else
                    {
                        error = string.Format("disallowed_launch_flag:{0}", tok);
                        return false;
                    }
                }
            }

            // Always hard-force safe local custom-game flags
            List<string> args = new List<string>();
            args.Add("-insecure");
            args.Add("-console");
            args.Add("-condebug");
            args.Add("-windowed");
            args.Add("-noborder");
            if (novid || validatedExtras.Contains("-novid")) args.Add("-novid");
            if (nojoy || validatedExtras.Contains("-nojoy")) args.Add("-nojoy");
            args.Add("-w");
            args.Add(width.ToString(CultureInfo.InvariantCulture));
            args.Add("-h");
            args.Add(height.ToString(CultureInfo.InvariantCulture));
            args.Add("-netconport");
            args.Add(netconPort.ToString(CultureInfo.InvariantCulture));
            args.Add("+dota_launch_custom_game");
            args.Add(addon);
            args.Add(map);
            if (!string.IsNullOrEmpty(autotestCase))
            {
                args.Add("+wc_autotest_case");
                args.Add(autotestCase);
            }
            if (svCheats)
            {
                args.Add("+sv_cheats");
                args.Add("1");
            }
            if (hostTimescale.HasValue)
            {
                args.Add("+host_timescale");
                args.Add(hostTimescale.Value.ToString("0.###", CultureInfo.InvariantCulture));
            }

            argString = string.Join(" ", args.ToArray());
            return true;
        }
    }
}
