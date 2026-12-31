using System;
using System.Globalization;
using System.Net;
using System.Runtime.InteropServices;
using System.Security;
using System.Threading;

namespace WinterCoop.DotaBridge
{
    public static class Program
    {
        [DllImport("user32.dll")]
        private static extern bool SetProcessDPIAware();

        private static readonly ManualResetEventSlim ShutdownEvent = new ManualResetEventSlim(false);

        public static int Main(string[] args)
        {
            try { SetProcessDPIAware(); } catch { }

            BridgeConfig config;
            try
            {
                bool showHelp;
                config = ParseArgs(args, out showHelp);
                if (showHelp)
                {
                    PrintUsage();
                    return 0;
                }
            }
            catch (Exception ex)
            {
                Console.ForegroundColor = ConsoleColor.Red;
                Console.Error.WriteLine("[FATAL] Argument error: " + ex.Message);
                Console.ResetColor();
                return 2;
            }

            SecurityManager security = null;
            KillSwitch killSwitch = null;
            InputController input = null;
            HttpServer server = null;

            try
            {
                // Fail closed immediately on invalid bind IP, TTL, ports, or --allow-peers
                security = new SecurityManager(config);
                security.WriteSessionTokenFile();

                LeaseQueue leases = new LeaseQueue();
                DotaControl dota = new DotaControl(config);
                CaptureManager capture = new CaptureManager(config, dota);
                killSwitch = new KillSwitch(!config.NoHooks, config.AllowRemoteResume);
                input = new InputController(capture, killSwitch);

                killSwitch.ActiveLeaseCheck = delegate() { return leases.HasActiveLeaseFast; };
                killSwitch.ActiveLeaseIdGetter = delegate() { return leases.ActiveLeaseIdFast; };
                killSwitch.TargetForegroundChecker = delegate(IntPtr h)
                {
                    IntPtr th;
                    int pid;
                    string n, e;
                    return h != IntPtr.Zero &&
                        capture.ResolveTargetWindow(out th, out pid, out n, out e) &&
                        th == h &&
                        capture.VerifyTargetWindow(th, pid);
                };
                leases.OnNewLeaseGranted = delegate(string leaseId, string agentId)
                {
                    string prefix = agentId + ":" + leaseId.Substring(0, Math.Min(8, leaseId.Length));
                    killSwitch.NotifyNewLeaseGranted(prefix, agentId);
                };
                killSwitch.OnKillTripped = delegate(string reason)
                {
                    input.ReleaseAllHeldKeys();
                    leases.AbortAllOnKill();
                    Console.ForegroundColor = ConsoleColor.Red;
                    Console.WriteLine("============================================================");
                    Console.WriteLine("  KILL SWITCH TRIPPED: " + reason);
                    Console.WriteLine("  All held keys released; mutating & capture endpoints 503.");
                    Console.WriteLine("  Restart bridge to resume.");
                    Console.WriteLine("============================================================");
                    Console.ResetColor();
                };
                killSwitch.OnInputPaused = delegate(string reason)
                {
                    input.ReleaseAllHeldKeys();
                    Console.ForegroundColor = ConsoleColor.Yellow;
                    string hint = config.AllowRemoteResume
                        ? "Press Enter or R to resume (or acquire a new lease)."
                        : "Press Enter or R in local console to resume (remote resume disabled).";
                    Console.WriteLine("[PAUSE] Input paused by human (" + reason + "). " + hint);
                    Console.ResetColor();
                };

                server = new HttpServer(config, security, leases, killSwitch, dota, capture, input);
                server.Start();

                Console.CancelKeyPress += delegate(object sender, ConsoleCancelEventArgs e)
                {
                    e.Cancel = true;
                    ShutdownEvent.Set();
                };

                PrintBanner(config, security, killSwitch);

                if (!config.NoHooks && killSwitch.HooksActive)
                {
                    Console.WriteLine("[BRIDGE] ARMED (15s): click/Alt-Tab into Dota 2 window now to activate remote testing! (Any later focus switch, key press, or mouse move >80px pauses immediately.)");
                    killSwitch.ArmForTargetFocus(15);
                }

                // Interactive console listener (only when not redirected)
                if (!Console.IsInputRedirected)
                {
                    Thread consoleThread = new Thread(delegate()
                    {
                        while (!ShutdownEvent.IsSet)
                        {
                            try
                            {
                                string line = Console.ReadLine();
                                if (line == null) break;
                                string trimmed = line.Trim().ToLowerInvariant();
                                if (trimmed == "q" || trimmed == "quit" || trimmed == "exit")
                                {
                                    ShutdownEvent.Set();
                                    break;
                                }
                                if (killSwitch.KillSwitchTripped)
                                {
                                    Console.WriteLine("[INFO] Kill switch is irreversible. Press Q or Ctrl+C and restart.");
                                }
                                else if (trimmed == "" || trimmed == "r" || trimmed == "resume")
                                {
                                    if (!config.NoHooks && killSwitch.HooksActive)
                                    {
                                        Console.WriteLine("[BRIDGE] ARMED (15s): click/Alt-Tab into Dota 2 window now to activate remote testing! (Any later focus switch, key press, or mouse move >80px pauses immediately.)");
                                        killSwitch.ArmForTargetFocus(15);
                                    }
                                    else if (killSwitch.InputPausedByHuman)
                                    {
                                        killSwitch.ResumeInput("local_console");
                                        Console.ForegroundColor = ConsoleColor.Green;
                                        Console.WriteLine("[OK] Remote input resumed by local console.");
                                        Console.ResetColor();
                                    }
                                }
                            }
                            catch
                            {
                                break;
                            }
                        }
                    });
                    consoleThread.IsBackground = true;
                    consoleThread.Start();
                }

                // Wait until Ctrl+C / Q / TTL expiry
                while (!ShutdownEvent.Wait(1000))
                {
                    if (security.IsExpired)
                    {
                        Console.ForegroundColor = ConsoleColor.Yellow;
                        Console.WriteLine("[TTL] Session TTL expired. Shutting down cleanly.");
                        Console.ResetColor();
                        break;
                    }
                }
                return 0;
            }
            catch (SecurityException ex)
            {
                Console.ForegroundColor = ConsoleColor.Red;
                Console.Error.WriteLine("[SECURITY REFUSAL] " + ex.Message);
                Console.ResetColor();
                return 3;
            }
            catch (Exception ex)
            {
                Console.ForegroundColor = ConsoleColor.Red;
                Console.Error.WriteLine("[FATAL] " + ex.GetType().Name + ": " + ex.Message);
                Console.ResetColor();
                return 1;
            }
            finally
            {
                if (server != null) { try { server.Dispose(); } catch { } }
                if (input != null) { try { input.Dispose(); } catch { } }
                if (killSwitch != null) { try { killSwitch.Dispose(); } catch { } }
                if (security != null) { try { security.DeleteSessionTokenFile(); } catch { } }
            }
        }

        private static BridgeConfig ParseArgs(string[] args, out bool showHelp)
        {
            showHelp = false;
            BridgeConfig c = new BridgeConfig();
            for (int i = 0; i < args.Length; i++)
            {
                string a = args[i];
                if (a == "--help" || a == "-h" || a == "/?")
                {
                    showHelp = true;
                    return c;
                }
                else if (a == "--bind")
                {
                    c.BindIp = RequireValue(args, ref i, a);
                }
                else if (a == "--port")
                {
                    c.Port = ParseIntArg(RequireValue(args, ref i, a), a);
                }
                else if (a == "--ttl-minutes")
                {
                    c.TtlMinutes = ParseIntArg(RequireValue(args, ref i, a), a);
                }
                else if (a == "--dota-root")
                {
                    c.DotaRoot = RequireValue(args, ref i, a);
                }
                else if (a == "--console-log")
                {
                    c.ConsoleLogOverride = RequireValue(args, ref i, a);
                }
                else if (a == "--netcon-port")
                {
                    c.NetconPort = ParseIntArg(RequireValue(args, ref i, a), a);
                }
                else if (a == "--allow-peers")
                {
                    string raw = RequireValue(args, ref i, a);
                    string[] parts = raw.Split(',');
                    for (int j = 0; j < parts.Length; j++)
                    {
                        string pt = parts[j].Trim();
                        if (string.IsNullOrEmpty(pt)) continue;
                        IPAddress ip;
                        if (!IPAddress.TryParse(pt, out ip))
                        {
                            throw new ArgumentException("Invalid IP in --allow-peers: " + pt);
                        }
                        c.AllowPeers.Add(ip);
                    }
                }
                else if (a == "--token-file")
                {
                    c.TokenFile = RequireValue(args, ref i, a);
                }
                else if (a == "--data-dir")
                {
                    c.DataDir = RequireValue(args, ref i, a);
                }
                else if (a == "--allow-remote-resume")
                {
                    c.AllowRemoteResume = true;
                }
                else if (a == "--allow-raw-console")
                {
                    c.AllowRawConsole = true;
                }
                else if (a == "--pilot-policy")
                {
                    c.PilotPolicy = RequireValue(args, ref i, a).Trim().ToLowerInvariant();
                }
                else if (a == "--vconsole-protocol")
                {
                    c.VConsoleProtocol = RequireValue(args, ref i, a).Trim().ToLowerInvariant();
                }
                else if (a == "--no-hooks")
                {
                    c.NoHooks = true;
                }
                else if (a == "--test-target-pid")
                {
                    c.TestTargetPid = ParseIntArg(RequireValue(args, ref i, a), a);
                    if (c.TestTargetPid <= 0) throw new ArgumentException("--test-target-pid must be > 0");
                }
                else if (a == "--test-netcon-pid")
                {
                    c.TestNetconPid = ParseIntArg(RequireValue(args, ref i, a), a);
                    if (c.TestNetconPid <= 0) throw new ArgumentException("--test-netcon-pid must be > 0");
                }
                else
                {
                    throw new ArgumentException("Unknown argument: " + a);
                }
            }
            return c;
        }

        private static string RequireValue(string[] args, ref int i, string flag)
        {
            if (i + 1 >= args.Length)
            {
                throw new ArgumentException("Missing value for " + flag);
            }
            i++;
            return args[i];
        }

        private static int ParseIntArg(string raw, string flag)
        {
            int val;
            if (!int.TryParse(raw, NumberStyles.Integer, CultureInfo.InvariantCulture, out val))
            {
                throw new ArgumentException("Invalid integer for " + flag + ": " + raw);
            }
            return val;
        }

        private static void PrintBanner(BridgeConfig c, SecurityManager sec, KillSwitch ks)
        {
            Console.ForegroundColor = ConsoleColor.Cyan;
            Console.WriteLine("============================================================");
            Console.WriteLine("  Winter Coop Autonomous Dota 2 Test Bridge (WcDotaBridge)");
            Console.WriteLine("============================================================");
            Console.ResetColor();
            Console.WriteLine(string.Format("  Listen URL   : http://{0}:{1}", sec.ValidatedBindIp, c.Port));
            Console.WriteLine(string.Format("  Token File   : {0} (prefix: {1}...)", c.TokenFile, sec.TokenPrefix));
            Console.WriteLine(string.Format("  Data / Runs  : {0}", c.DataDir));
            Console.WriteLine(string.Format("  Dota Root    : {0}", string.IsNullOrEmpty(c.DotaRoot) ? "(not set)" : c.DotaRoot));
            Console.WriteLine(string.Format("  Netcon Port  : 127.0.0.1:{0}", c.NetconPort));
            Console.WriteLine(string.Format("  Pilot Policy : {0}", c.PilotPolicy));
            Console.WriteLine(string.Format("  VConsole Pro : {0}", c.GetEffectiveVConsoleProtocol()));
            Console.WriteLine(string.Format("  Session TTL  : {0} min (expires {1:HH:mm:ss} UTC)", c.TtlMinutes, sec.ExpiresUtc));
            Console.WriteLine(string.Format("  Hooks Active : {0}{1}", ks.HooksActive, string.IsNullOrEmpty(ks.HookError) ? "" : (" (" + ks.HookError + ")")));
            if (c.TestTargetPid > 0)
            {
                Console.ForegroundColor = ConsoleColor.Yellow;
                Console.WriteLine(string.Format("  TEST MODE    : --test-target-pid {0} (NEVER use in production!)", c.TestTargetPid));
                Console.ResetColor();
            }
            Console.WriteLine("  Kill Switch  : Ctrl+Alt+Pause  OR  Ctrl+Alt+F12  OR  Ctrl+C");
            Console.WriteLine("  Human Yield  : Owner key / mouse click / move > 80px / focus change (Enter/R resumes)");
            Console.WriteLine("  Quit Bridge  : Type Q + Enter  OR  Ctrl+C");
            Console.WriteLine("------------------------------------------------------------");
        }

        private static void PrintUsage()
        {
            Console.WriteLine("Usage: WcDotaBridge.exe [options]");
            Console.WriteLine("  --bind <ip>             127.0.0.1 or local Tailscale 100.64.0.0/10 (required safe IP)");
            Console.WriteLine("  --port <port>           HTTP port (default 17890)");
            Console.WriteLine("  --ttl-minutes <1..180>  Auto-shutdown TTL (default 30)");
            Console.WriteLine("  --dota-root <path>      Dota 2 root (contains game\\bin\\win64\\dota2.exe)");
            Console.WriteLine("  --console-log <path>    Override console.log path (testing)");
            Console.WriteLine("  --netcon-port <port>    Dota Netcon/VConsole2 port (default 29000)");
            Console.WriteLine("  --pilot-policy <mode>   vconsole_pilot (default) | strict_capture | full");
            Console.WriteLine("  --vconsole-protocol <p> vconsole2 (default live) | plaintext (default test PID)");
            Console.WriteLine("  --allow-peers <ips>     Optional comma-separated IP allowlist (127.0.0.1/Tailscale only)");
            Console.WriteLine("  --token-file <path>     Session token path (outside Git repo)");
            Console.WriteLine("  --data-dir <path>       Runs/artifacts folder");
            Console.WriteLine("  --allow-remote-resume   Allow POST /input/resume over HTTP");
            Console.WriteLine("  --allow-raw-console     Disable strict POST /console allowlist (local CLI only)");
            Console.WriteLine("  --no-hooks              Disable WH_KEYBOARD_LL/WH_MOUSE_LL hooks (CI/headless only)");
            Console.WriteLine("  --test-target-pid <pid> Allow capturing/input on exact test PID (self-test only)");
            Console.WriteLine("  --test-netcon-pid <pid> Allow mock Netcon listener PID in self-test mode only");
        }
    }
}
