using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;

namespace WinterCoop.DotaBridge
{
    public sealed class InputMoveStep
    {
        public int TimeMs;
        public bool UseNormalized;
        public double X;
        public double Y;
    }

    public sealed class InputController : IDisposable
    {
        private const uint INPUT_MOUSE = 0;
        private const uint INPUT_KEYBOARD = 1;

        private const uint MOUSEEVENTF_MOVE = 0x0001;
        private const uint MOUSEEVENTF_LEFTDOWN = 0x0002;
        private const uint MOUSEEVENTF_LEFTUP = 0x0004;
        private const uint MOUSEEVENTF_RIGHTDOWN = 0x0008;
        private const uint MOUSEEVENTF_RIGHTUP = 0x0010;
        private const uint MOUSEEVENTF_MIDDLEDOWN = 0x0020;
        private const uint MOUSEEVENTF_MIDDLEUP = 0x0040;
        private const uint MOUSEEVENTF_VIRTUALDESK = 0x4000;
        private const uint MOUSEEVENTF_ABSOLUTE = 0x8000;

        private const uint KEYEVENTF_EXTENDEDKEY = 0x0001;
        private const uint KEYEVENTF_KEYUP = 0x0002;
        private const uint KEYEVENTF_SCANCODE = 0x0008;

        private const int SM_XVIRTUALSCREEN = 76;
        private const int SM_YVIRTUALSCREEN = 77;
        private const int SM_CXVIRTUALSCREEN = 78;
        private const int SM_CYVIRTUALSCREEN = 79;

        private const ushort VK_TAB = 0x09;
        private const ushort VK_PAUSE = 0x13;
        private const ushort VK_ESCAPE = 0x1B;
        private const ushort VK_SPACE = 0x20;
        private const ushort VK_SNAPSHOT = 0x2C;
        private const ushort VK_DELETE = 0x2E;
        private const ushort VK_LWIN = 0x5B;
        private const ushort VK_RWIN = 0x5C;
        private const ushort VK_APPS = 0x5D;
        private const ushort VK_SLEEP = 0x5F;
        private const ushort VK_F4 = 0x73;
        private const ushort VK_F10 = 0x79;
        private const ushort VK_F12 = 0x7B;
        private const uint GA_ROOT = 2;
        private const int MAX_HELD_KEY_TTL_MS = 5000;
        private const int WATCHDOG_INTERVAL_MS = 250;
        private const ushort VK_SHIFT = 0x10;
        private const ushort VK_CONTROL = 0x11;
        private const ushort VK_MENU = 0x12;
        private const ushort VK_LSHIFT = 0xA0;
        private const ushort VK_RSHIFT = 0xA1;
        private const ushort VK_LCONTROL = 0xA2;
        private const ushort VK_RCONTROL = 0xA3;
        private const ushort VK_LMENU = 0xA4;
        private const ushort VK_RMENU = 0xA5;

        [StructLayout(LayoutKind.Sequential)]
        private struct POINT
        {
            public int x;
            public int y;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct RECT
        {
            public int Left;
            public int Top;
            public int Right;
            public int Bottom;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct MOUSEINPUT
        {
            public int dx;
            public int dy;
            public uint mouseData;
            public uint dwFlags;
            public uint time;
            public IntPtr dwExtraInfo;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct KEYBDINPUT
        {
            public ushort wVk;
            public ushort wScan;
            public uint dwFlags;
            public uint time;
            public IntPtr dwExtraInfo;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct HARDWAREINPUT
        {
            public uint uMsg;
            public ushort wParamL;
            public ushort wParamH;
        }

        [StructLayout(LayoutKind.Explicit)]
        private struct INPUTUNION
        {
            [FieldOffset(0)] public MOUSEINPUT mi;
            [FieldOffset(0)] public KEYBDINPUT ki;
            [FieldOffset(0)] public HARDWAREINPUT hi;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct INPUT
        {
            public uint type;
            public INPUTUNION u;
        }

        [DllImport("user32.dll", SetLastError = true)]
        private static extern uint SendInput(uint nInputs, INPUT[] pInputs, int cbSize);

        [DllImport("user32.dll")]
        private static extern uint MapVirtualKey(uint uCode, uint uMapType);

        [DllImport("user32.dll")]
        private static extern IntPtr GetForegroundWindow();

        [DllImport("user32.dll")]
        private static extern bool SetForegroundWindow(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern bool GetClientRect(IntPtr hWnd, out RECT lpRect);

        [DllImport("user32.dll")]
        private static extern bool ClientToScreen(IntPtr hWnd, ref POINT lpPoint);

        [DllImport("user32.dll")]
        private static extern int GetSystemMetrics(int nIndex);

        [DllImport("user32.dll")]
        private static extern short GetAsyncKeyState(int vKey);

        [DllImport("user32.dll")]
        private static extern IntPtr WindowFromPoint(POINT point);

        [DllImport("user32.dll")]
        private static extern IntPtr GetAncestor(IntPtr hwnd, uint gaFlags);

        [DllImport("user32.dll")]
        private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

        [DllImport("user32.dll")]
        private static extern bool GetCursorPos(out POINT lpPoint);

        private sealed class HeldEntry
        {
            public DateTime DownUtc;
            public IntPtr TargetHwnd;
            public int TargetPid;
        }

        private static readonly Dictionary<string, ushort> KeyMap = BuildKeyMap();
        private static readonly HashSet<ushort> ExtendedKeys = BuildExtendedKeys();

        private readonly CaptureManager _capture;
        private readonly KillSwitch _killSwitch;
        private readonly object _heldLock = new object();
        private readonly Dictionary<ushort, HeldEntry> _heldVks = new Dictionary<ushort, HeldEntry>();
        private readonly Dictionary<uint, HeldEntry> _heldMouseUpFlags = new Dictionary<uint, HeldEntry>();
        private readonly object _emitLock = new object();
        private readonly object _inputLock = new object();
        private readonly Timer _watchdogTimer;
        private volatile bool _disposed;

        public InputController(CaptureManager capture, KillSwitch killSwitch)
        {
            _capture = capture;
            _killSwitch = killSwitch;
            _watchdogTimer = new Timer(new TimerCallback(WatchdogTick), null, WATCHDOG_INTERVAL_MS, WATCHDOG_INTERVAL_MS);
        }

        private static Dictionary<string, ushort> BuildKeyMap()
        {
            Dictionary<string, ushort> m = new Dictionary<string, ushort>(StringComparer.OrdinalIgnoreCase);
            for (char c = 'a'; c <= 'z'; c++)
            {
                m[c.ToString()] = (ushort)char.ToUpperInvariant(c);
            }
            for (char c = '0'; c <= '9'; c++)
            {
                m[c.ToString()] = (ushort)c;
            }
            for (int f = 1; f <= 12; f++)
            {
                m["f" + f] = (ushort)(0x70 + (f - 1));
            }
            for (int n = 0; n <= 9; n++)
            {
                m["numpad" + n] = (ushort)(0x60 + n);
            }
            m["space"] = 0x20;
            m["enter"] = 0x0D;
            m["return"] = 0x0D;
            m["tab"] = VK_TAB;
            m["escape"] = VK_ESCAPE;
            m["esc"] = VK_ESCAPE;
            m["backspace"] = 0x08;
            m["delete"] = VK_DELETE;
            m["del"] = VK_DELETE;
            m["insert"] = 0x2D;
            m["ins"] = 0x2D;
            m["home"] = 0x24;
            m["end"] = 0x23;
            m["pageup"] = 0x21;
            m["pgup"] = 0x21;
            m["pagedown"] = 0x22;
            m["pgdn"] = 0x22;
            m["left"] = 0x25;
            m["up"] = 0x26;
            m["right"] = 0x27;
            m["down"] = 0x28;
            m["pause"] = VK_PAUSE;
            m["capslock"] = 0x14;
            m["shift"] = VK_LSHIFT;
            m["lshift"] = VK_LSHIFT;
            m["rshift"] = VK_RSHIFT;
            m["ctrl"] = VK_LCONTROL;
            m["control"] = VK_LCONTROL;
            m["lctrl"] = VK_LCONTROL;
            m["rctrl"] = VK_RCONTROL;
            m["alt"] = VK_LMENU;
            m["menu"] = VK_LMENU;
            m["lalt"] = VK_LMENU;
            m["ralt"] = VK_RMENU;
            m["lwin"] = VK_LWIN;
            m["win"] = VK_LWIN;
            m["meta"] = VK_LWIN;
            m["rwin"] = VK_RWIN;
            m["apps"] = VK_APPS;
            m["snapshot"] = VK_SNAPSHOT;
            m["printscreen"] = VK_SNAPSHOT;
            m["prtsc"] = VK_SNAPSHOT;
            m["sleep"] = VK_SLEEP;
            m["tilde"] = 0xC0;
            m["grave"] = 0xC0;
            m["backtick"] = 0xC0;
            m["minus"] = 0xBD;
            m["equals"] = 0xBB;
            m["comma"] = 0xBC;
            m["period"] = 0xBE;
            m["slash"] = 0xBF;
            m["semicolon"] = 0xBA;
            m["quote"] = 0xDE;
            m["lbracket"] = 0xDB;
            m["rbracket"] = 0xDD;
            m["backslash"] = 0xDC;
            return m;
        }

        private static HashSet<ushort> BuildExtendedKeys()
        {
            HashSet<ushort> s = new HashSet<ushort>();
            s.Add(0x21); s.Add(0x22); s.Add(0x23); s.Add(0x24);
            s.Add(0x25); s.Add(0x26); s.Add(0x27); s.Add(0x28);
            s.Add(0x2D); s.Add(VK_DELETE);
            s.Add(VK_RCONTROL); s.Add(VK_RMENU);
            return s;
        }

        private static bool IsCtrlVk(ushort vk) { return vk == VK_CONTROL || vk == VK_LCONTROL || vk == VK_RCONTROL; }
        private static bool IsAltVk(ushort vk) { return vk == VK_MENU || vk == VK_LMENU || vk == VK_RMENU; }
        private static bool IsShiftVk(ushort vk) { return vk == VK_SHIFT || vk == VK_LSHIFT || vk == VK_RSHIFT; }

        public bool TryResolveKey(string name, out ushort vk)
        {
            vk = 0;
            if (string.IsNullOrWhiteSpace(name)) return false;
            return KeyMap.TryGetValue(name.Trim(), out vk);
        }

        private bool IsBlockedShortcut(ushort primaryVk, List<ushort> modifierVks, out string reason)
        {
            reason = null;
            List<ushort> all = new List<ushort>();
            lock (_heldLock)
            {
                foreach (ushort h in _heldVks.Keys) all.Add(h);
            }
            if (modifierVks != null) all.AddRange(modifierVks);
            all.Add(primaryVk);

            bool hasCtrl = (GetAsyncKeyState((int)VK_CONTROL) & 0x8000) != 0;
            bool hasAlt = (GetAsyncKeyState((int)VK_MENU) & 0x8000) != 0;
            bool hasShift = (GetAsyncKeyState((int)VK_SHIFT) & 0x8000) != 0;
            for (int i = 0; i < all.Count; i++)
            {
                ushort v = all[i];
                if (v == VK_LWIN || v == VK_RWIN || v == VK_APPS)
                {
                    reason = "blocked_windows_system_key";
                    return true;
                }
                if (v == VK_SNAPSHOT)
                {
                    reason = "blocked_printscreen_key";
                    return true;
                }
                if (v == VK_SLEEP || v == 0x03)
                {
                    reason = "blocked_system_key";
                    return true;
                }
                if (IsCtrlVk(v)) hasCtrl = true;
                if (IsAltVk(v)) hasAlt = true;
                if (IsShiftVk(v)) hasShift = true;
            }

            if (hasAlt && primaryVk == VK_TAB) { reason = "blocked_alt_tab"; return true; }
            if (hasAlt && primaryVk == VK_F4) { reason = "blocked_alt_f4"; return true; }
            if (hasAlt && primaryVk == VK_ESCAPE) { reason = "blocked_alt_escape"; return true; }
            if (hasAlt && primaryVk == VK_SPACE) { reason = "blocked_alt_space"; return true; }
            if (hasShift && primaryVk == VK_F10) { reason = "blocked_shift_f10"; return true; }
            if (hasCtrl && primaryVk == VK_ESCAPE) { reason = "blocked_ctrl_escape"; return true; }
            if (hasCtrl && hasAlt && primaryVk == VK_DELETE) { reason = "blocked_ctrl_alt_delete"; return true; }
            if (hasCtrl && hasShift && primaryVk == VK_ESCAPE) { reason = "blocked_ctrl_shift_escape"; return true; }
            if (hasCtrl && hasAlt && primaryVk == VK_PAUSE) { reason = "blocked_killswitch_hotkey_pause"; return true; }
            if (hasCtrl && hasAlt && primaryVk == VK_F12) { reason = "blocked_killswitch_hotkey_f12"; return true; }
            // Also block when modifiers list itself puts tab/f4/esc/del/space/f10 together
            if (hasCtrl && hasAlt && all.Contains(VK_DELETE)) { reason = "blocked_ctrl_alt_delete"; return true; }
            if (hasAlt && all.Contains(VK_TAB)) { reason = "blocked_alt_tab"; return true; }
            if (hasAlt && all.Contains(VK_F4)) { reason = "blocked_alt_f4"; return true; }
            if (hasAlt && all.Contains(VK_SPACE)) { reason = "blocked_alt_space"; return true; }
            if (hasShift && all.Contains(VK_F10)) { reason = "blocked_shift_f10"; return true; }
            if (hasCtrl && hasShift && all.Contains(VK_ESCAPE)) { reason = "blocked_ctrl_shift_escape"; return true; }
            if (hasCtrl && hasAlt && (all.Contains(VK_PAUSE) || all.Contains(VK_F12))) { reason = "blocked_killswitch_hotkey"; return true; }
            return false;
        }

        private bool EnsureInputAllowed(bool focus, out IntPtr hwnd, out int pid, out int clientW, out int clientH, out int httpStatus, out string error)
        {
            hwnd = IntPtr.Zero;
            pid = 0;
            clientW = 0;
            clientH = 0;
            error = null;

            if (_killSwitch.KillSwitchTripped)
            {
                httpStatus = 503;
                error = "kill_switch_tripped";
                return false;
            }
            if (_killSwitch.InputPausedByHuman)
            {
                httpStatus = 423;
                error = "input_paused_by_human";
                return false;
            }

            string procName;
            string resolveErr;
            if (!_capture.ResolveTargetWindow(out hwnd, out pid, out procName, out resolveErr))
            {
                httpStatus = 409;
                error = resolveErr;
                return false;
            }
            if (!_capture.VerifyTargetWindow(hwnd, pid))
            {
                httpStatus = 409;
                error = "target_window_invalid";
                return false;
            }

            if (GetForegroundWindow() != hwnd)
            {
                if (focus)
                {
                    SetForegroundWindow(hwnd);
                    Thread.Sleep(60);
                }
                if (GetForegroundWindow() != hwnd)
                {
                    httpStatus = 409;
                    error = "target_not_foreground";
                    return false;
                }
            }

            RECT rc;
            if (!GetClientRect(hwnd, out rc))
            {
                httpStatus = 409;
                error = "get_client_rect_failed";
                return false;
            }
            clientW = rc.Right - rc.Left;
            clientH = rc.Bottom - rc.Top;
            if (clientW < 10 || clientH < 10)
            {
                httpStatus = 409;
                error = "client_area_too_small";
                return false;
            }

            _killSwitch.MarkRemoteInput();
            httpStatus = 200;
            return true;
        }

        private static bool ClientToAbsolute(IntPtr hwnd, int clientW, int clientH, bool useNormalized, double rawX, double rawY, out int clampedX, out int clampedY, out int screenX, out int screenY, out int absX, out int absY)
        {
            double px = useNormalized ? (rawX * (clientW - 1)) : rawX;
            double py = useNormalized ? (rawY * (clientH - 1)) : rawY;
            if (double.IsNaN(px) || double.IsInfinity(px)) px = clientW / 2.0;
            if (double.IsNaN(py) || double.IsInfinity(py)) py = clientH / 2.0;

            clampedX = (int)Math.Round(px);
            clampedY = (int)Math.Round(py);
            int maxX = Math.Max(2, clientW - 3);
            int maxY = Math.Max(2, clientH - 3);
            if (clampedX < 2) clampedX = 2;
            if (clampedX > maxX) clampedX = maxX;
            if (clampedY < 2) clampedY = 2;
            if (clampedY > maxY) clampedY = maxY;

            POINT pt = new POINT();
            pt.x = clampedX;
            pt.y = clampedY;
            if (!ClientToScreen(hwnd, ref pt))
            {
                screenX = 0;
                screenY = 0;
                absX = 0;
                absY = 0;
                return false;
            }
            screenX = pt.x;
            screenY = pt.y;

            int vx = GetSystemMetrics(SM_XVIRTUALSCREEN);
            int vy = GetSystemMetrics(SM_YVIRTUALSCREEN);
            int vw = GetSystemMetrics(SM_CXVIRTUALSCREEN);
            int vh = GetSystemMetrics(SM_CYVIRTUALSCREEN);
            if (vw <= 1) vw = 1920;
            if (vh <= 1) vh = 1080;

            absX = (int)Math.Round(((double)(pt.x - vx) * 65535.0) / (double)(vw - 1));
            absY = (int)Math.Round(((double)(pt.y - vy) * 65535.0) / (double)(vh - 1));
            if (absX < 0) absX = 0;
            if (absX > 65535) absX = 65535;
            if (absY < 0) absY = 0;
            if (absY > 65535) absY = 65535;
            return true;
        }

        private static bool IsScreenPointOwnedByTargetPid(POINT screenPt, int expectedPid)
        {
            if (expectedPid <= 0) return false;
            IntPtr hit = WindowFromPoint(screenPt);
            if (hit == IntPtr.Zero) return false;
            IntPtr root = GetAncestor(hit, GA_ROOT);
            if (root == IntPtr.Zero) root = hit;
            uint hitPid;
            GetWindowThreadProcessId(root, out hitPid);
            return (int)hitPid == expectedPid;
        }

        private void SendMouseAbs(int absX, int absY, uint extraFlags)
        {
            lock (_emitLock)
            {
                if (_killSwitch.IsInputBlocked()) return;
                INPUT inp = new INPUT();
                inp.type = INPUT_MOUSE;
                inp.u.mi.dx = absX;
                inp.u.mi.dy = absY;
                inp.u.mi.dwFlags = MOUSEEVENTF_MOVE | MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK | extraFlags;
                SendInput(1, new INPUT[] { inp }, Marshal.SizeOf(typeof(INPUT)));
            }
        }

        private static void EmitMouseButtonRaw(uint flags)
        {
            INPUT inp = new INPUT();
            inp.type = INPUT_MOUSE;
            inp.u.mi.dwFlags = flags;
            SendInput(1, new INPUT[] { inp }, Marshal.SizeOf(typeof(INPUT)));
        }

        private bool TrySendMouseButtonDown(uint downFlag, uint upFlag, POINT screenPt, IntPtr hwnd, int pid, out int httpStatus, out string error)
        {
            lock (_emitLock)
            {
                if (_killSwitch.KillSwitchTripped)
                {
                    httpStatus = 503; error = "kill_switch_tripped"; return false;
                }
                if (_killSwitch.InputPausedByHuman)
                {
                    httpStatus = 423; error = "input_paused_by_human"; return false;
                }
                if (GetForegroundWindow() != hwnd)
                {
                    httpStatus = 409; error = "target_not_foreground"; return false;
                }
                if (!IsScreenPointOwnedByTargetPid(screenPt, pid))
                {
                    httpStatus = 409; error = "click_point_occluded_by_other_window"; return false;
                }

                HeldEntry entry = new HeldEntry();
                entry.DownUtc = DateTime.UtcNow;
                entry.TargetHwnd = hwnd;
                entry.TargetPid = pid;
                lock (_heldLock)
                {
                    _heldMouseUpFlags[upFlag] = entry;
                }

                _killSwitch.MarkRemoteInput();
                EmitMouseButtonRaw(downFlag);

                // Close race window if kill/pause triggered concurrently during SendInput
                if (_killSwitch.IsInputBlocked())
                {
                    try { EmitMouseButtonRaw(upFlag); } catch { }
                    lock (_heldLock) { _heldMouseUpFlags.Remove(upFlag); }
                    httpStatus = _killSwitch.KillSwitchTripped ? 503 : 423;
                    error = _killSwitch.KillSwitchTripped ? "kill_switch_tripped" : "input_paused_by_human";
                    return false;
                }

                httpStatus = 200;
                error = null;
                return true;
            }
        }

        private void SendMouseButtonUp(uint upFlag)
        {
            lock (_emitLock)
            {
                EmitMouseButtonRaw(upFlag);
                lock (_heldLock)
                {
                    _heldMouseUpFlags.Remove(upFlag);
                }
            }
        }

        private static void EmitKeyRaw(ushort vk, bool keyUp)
        {
            uint scan = MapVirtualKey(vk, 0);
            INPUT inp = new INPUT();
            inp.type = INPUT_KEYBOARD;
            uint flags = keyUp ? KEYEVENTF_KEYUP : 0;
            if (ExtendedKeys.Contains(vk))
            {
                flags |= KEYEVENTF_EXTENDEDKEY;
            }
            if (scan != 0)
            {
                inp.u.ki.wVk = 0;
                inp.u.ki.wScan = (ushort)scan;
                inp.u.ki.dwFlags = flags | KEYEVENTF_SCANCODE;
            }
            else
            {
                inp.u.ki.wVk = vk;
                inp.u.ki.wScan = 0;
                inp.u.ki.dwFlags = flags;
            }
            SendInput(1, new INPUT[] { inp }, Marshal.SizeOf(typeof(INPUT)));
        }

        private bool TrySendKeyDown(ushort vk, IntPtr targetHwnd, int targetPid, out int httpStatus, out string error)
        {
            lock (_emitLock)
            {
                if (_killSwitch.KillSwitchTripped)
                {
                    httpStatus = 503; error = "kill_switch_tripped"; return false;
                }
                if (_killSwitch.InputPausedByHuman)
                {
                    httpStatus = 423; error = "input_paused_by_human"; return false;
                }
                if (GetForegroundWindow() != targetHwnd)
                {
                    httpStatus = 409; error = "target_not_foreground"; return false;
                }

                HeldEntry entry = new HeldEntry();
                entry.DownUtc = DateTime.UtcNow;
                entry.TargetHwnd = targetHwnd;
                entry.TargetPid = targetPid;
                lock (_heldLock)
                {
                    _heldVks[vk] = entry;
                }

                _killSwitch.MarkRemoteInput();
                EmitKeyRaw(vk, false);

                if (_killSwitch.IsInputBlocked())
                {
                    try { EmitKeyRaw(vk, true); } catch { }
                    lock (_heldLock) { _heldVks.Remove(vk); }
                    httpStatus = _killSwitch.KillSwitchTripped ? 503 : 423;
                    error = _killSwitch.KillSwitchTripped ? "kill_switch_tripped" : "input_paused_by_human";
                    return false;
                }

                httpStatus = 200;
                error = null;
                return true;
            }
        }

        private void SendKeyUp(ushort vk)
        {
            lock (_emitLock)
            {
                EmitKeyRaw(vk, true);
                lock (_heldLock)
                {
                    _heldVks.Remove(vk);
                }
            }
        }

        private void WatchdogTick(object state)
        {
            if (_disposed) return;
            bool hasHeld;
            lock (_heldLock)
            {
                hasHeld = (_heldVks.Count > 0 || _heldMouseUpFlags.Count > 0);
            }
            if (!hasHeld) return;

            if (_killSwitch.IsInputBlocked())
            {
                ReleaseAllHeldKeys();
                return;
            }

            DateTime now = DateTime.UtcNow;
            IntPtr fg = GetForegroundWindow();
            List<ushort> expiredKeys = null;
            List<uint> expiredMouse = null;
            lock (_heldLock)
            {
                foreach (KeyValuePair<ushort, HeldEntry> kv in _heldVks)
                {
                    bool ttlExpired = (now - kv.Value.DownUtc).TotalMilliseconds >= MAX_HELD_KEY_TTL_MS;
                    bool lostFocus = (kv.Value.TargetHwnd != IntPtr.Zero && fg != kv.Value.TargetHwnd);
                    bool targetGone = (kv.Value.TargetHwnd != IntPtr.Zero && !_capture.VerifyTargetWindow(kv.Value.TargetHwnd, kv.Value.TargetPid));
                    if (ttlExpired || lostFocus || targetGone)
                    {
                        if (expiredKeys == null) expiredKeys = new List<ushort>();
                        expiredKeys.Add(kv.Key);
                    }
                }
                foreach (KeyValuePair<uint, HeldEntry> kv in _heldMouseUpFlags)
                {
                    bool ttlExpired = (now - kv.Value.DownUtc).TotalMilliseconds >= MAX_HELD_KEY_TTL_MS;
                    bool lostFocus = (kv.Value.TargetHwnd != IntPtr.Zero && fg != kv.Value.TargetHwnd);
                    bool targetGone = (kv.Value.TargetHwnd != IntPtr.Zero && !_capture.VerifyTargetWindow(kv.Value.TargetHwnd, kv.Value.TargetPid));
                    if (ttlExpired || lostFocus || targetGone)
                    {
                        if (expiredMouse == null) expiredMouse = new List<uint>();
                        expiredMouse.Add(kv.Key);
                    }
                }
            }

            if ((expiredKeys == null || expiredKeys.Count == 0) && (expiredMouse == null || expiredMouse.Count == 0))
            {
                return;
            }

            lock (_emitLock)
            {
                if (expiredKeys != null)
                {
                    for (int i = 0; i < expiredKeys.Count; i++)
                    {
                        try { EmitKeyRaw(expiredKeys[i], true); } catch { }
                        lock (_heldLock) { _heldVks.Remove(expiredKeys[i]); }
                    }
                }
                if (expiredMouse != null)
                {
                    for (int i = 0; i < expiredMouse.Count; i++)
                    {
                        try { EmitMouseButtonRaw(expiredMouse[i]); } catch { }
                        lock (_heldLock) { _heldMouseUpFlags.Remove(expiredMouse[i]); }
                    }
                }
            }
        }

        public Dictionary<string, object> Move(bool useNormalized, double x, double y, bool focus, out int httpStatus)
        {
            Dictionary<string, object> res = new Dictionary<string, object>();
            lock (_inputLock)
            {
                IntPtr hwnd; int pid; int cw; int ch; string err;
                if (!EnsureInputAllowed(focus, out hwnd, out pid, out cw, out ch, out httpStatus, out err))
                {
                    res["ok"] = false; res["error"] = err; return res;
                }
                int cx; int cy; int sx; int sy; int ax; int ay;
                if (!ClientToAbsolute(hwnd, cw, ch, useNormalized, x, y, out cx, out cy, out sx, out sy, out ax, out ay))
                {
                    httpStatus = 500; res["ok"] = false; res["error"] = "client_to_screen_failed"; return res;
                }
                SendMouseAbs(ax, ay, 0);
                httpStatus = 200;
                res["ok"] = true;
                res["x"] = cx;
                res["y"] = cy;
                return res;
            }
        }

        public Dictionary<string, object> Click(string button, bool hasCoords, bool useNormalized, double x, double y, int count, bool focus, out int httpStatus)
        {
            Dictionary<string, object> res = new Dictionary<string, object>();
            button = string.IsNullOrWhiteSpace(button) ? "left" : button.Trim().ToLowerInvariant();
            uint downFlag; uint upFlag;
            if (button == "left") { downFlag = MOUSEEVENTF_LEFTDOWN; upFlag = MOUSEEVENTF_LEFTUP; }
            else if (button == "right") { downFlag = MOUSEEVENTF_RIGHTDOWN; upFlag = MOUSEEVENTF_RIGHTUP; }
            else if (button == "middle") { downFlag = MOUSEEVENTF_MIDDLEDOWN; upFlag = MOUSEEVENTF_MIDDLEUP; }
            else
            {
                httpStatus = 400; res["ok"] = false; res["error"] = "invalid_mouse_button"; return res;
            }
            if (count != 2) count = 1;

            lock (_inputLock)
            {
                IntPtr hwnd; int pid; int cw; int ch; string err;
                if (!EnsureInputAllowed(focus, out hwnd, out pid, out cw, out ch, out httpStatus, out err))
                {
                    res["ok"] = false; res["error"] = err; return res;
                }

                POINT clickPt = new POINT();
                if (hasCoords)
                {
                    int cx; int cy; int sx; int sy; int ax; int ay;
                    if (!ClientToAbsolute(hwnd, cw, ch, useNormalized, x, y, out cx, out cy, out sx, out sy, out ax, out ay))
                    {
                        httpStatus = 500; res["ok"] = false; res["error"] = "client_to_screen_failed"; return res;
                    }
                    clickPt.x = sx;
                    clickPt.y = sy;
                    if (!IsScreenPointOwnedByTargetPid(clickPt, pid))
                    {
                        httpStatus = 409; res["ok"] = false; res["error"] = "click_point_occluded_by_other_window"; return res;
                    }
                    SendMouseAbs(ax, ay, 0);
                    Thread.Sleep(15);
                    res["x"] = cx;
                    res["y"] = cy;
                }
                else
                {
                    if (!GetCursorPos(out clickPt))
                    {
                        httpStatus = 409; res["ok"] = false; res["error"] = "get_cursor_pos_failed"; return res;
                    }
                }

                for (int i = 0; i < count; i++)
                {
                    bool downSent = false;
                    try
                    {
                        string downErr;
                        if (!TrySendMouseButtonDown(downFlag, upFlag, clickPt, hwnd, pid, out httpStatus, out downErr))
                        {
                            res["ok"] = false; res["error"] = downErr; return res;
                        }
                        downSent = true;
                        Thread.Sleep(30);
                    }
                    finally
                    {
                        if (downSent) SendMouseButtonUp(upFlag);
                    }
                    if (i + 1 < count) Thread.Sleep(45);
                }

                httpStatus = 200;
                res["ok"] = true;
                res["button"] = button;
                res["count"] = count;
                return res;
            }
        }

        public Dictionary<string, object> Key(string keyName, List<string> modifiers, string action, int durationMs, bool focus, out int httpStatus)
        {
            Dictionary<string, object> res = new Dictionary<string, object>();
            ushort primaryVk;
            if (!TryResolveKey(keyName, out primaryVk))
            {
                httpStatus = 400; res["ok"] = false; res["error"] = "unknown_key"; return res;
            }

            List<ushort> modVks = new List<ushort>();
            if (modifiers != null)
            {
                for (int i = 0; i < modifiers.Count; i++)
                {
                    ushort mv;
                    if (!TryResolveKey(modifiers[i], out mv))
                    {
                        httpStatus = 400; res["ok"] = false; res["error"] = "unknown_modifier:" + modifiers[i]; return res;
                    }
                    if (!modVks.Contains(mv)) modVks.Add(mv);
                }
            }

            // Hard-block dangerous system shortcuts BEFORE touching window state!
            string blockReason;
            if (IsBlockedShortcut(primaryVk, modVks, out blockReason))
            {
                httpStatus = 403;
                res["ok"] = false;
                res["error"] = blockReason;
                return res;
            }

            action = string.IsNullOrWhiteSpace(action) ? "tap" : action.Trim().ToLowerInvariant();
            if (action != "tap" && action != "down" && action != "up")
            {
                httpStatus = 400; res["ok"] = false; res["error"] = "invalid_key_action"; return res;
            }
            if (durationMs <= 0) durationMs = 50;
            if (durationMs > 2000) durationMs = 2000;

            lock (_inputLock)
            {
                IntPtr hwnd; int pid; int cw; int ch; string err;
                if (!EnsureInputAllowed(focus, out hwnd, out pid, out cw, out ch, out httpStatus, out err))
                {
                    res["ok"] = false; res["error"] = err; return res;
                }

                if (action == "down")
                {
                    string downErr;
                    if (!TrySendKeyDown(primaryVk, hwnd, pid, out httpStatus, out downErr))
                    {
                        res["ok"] = false; res["error"] = downErr; return res;
                    }
                }
                else if (action == "up")
                {
                    SendKeyUp(primaryVk);
                }
                else
                {
                    List<ushort> pressedMods = new List<ushort>();
                    bool primaryDown = false;
                    try
                    {
                        for (int i = 0; i < modVks.Count; i++)
                        {
                            string modErr;
                            if (!TrySendKeyDown(modVks[i], hwnd, pid, out httpStatus, out modErr))
                            {
                                res["ok"] = false; res["error"] = modErr; return res;
                            }
                            pressedMods.Add(modVks[i]);
                        }
                        string pErr;
                        if (!TrySendKeyDown(primaryVk, hwnd, pid, out httpStatus, out pErr))
                        {
                            res["ok"] = false; res["error"] = pErr; return res;
                        }
                        primaryDown = true;
                        Thread.Sleep(durationMs);
                    }
                    finally
                    {
                        if (primaryDown) SendKeyUp(primaryVk);
                        for (int i = pressedMods.Count - 1; i >= 0; i--)
                        {
                            SendKeyUp(pressedMods[i]);
                        }
                    }
                }

                httpStatus = 200;
                res["ok"] = true;
                res["key"] = keyName;
                res["action"] = action;
                return res;
            }
        }

        public Dictionary<string, object> Hold(string keyName, List<string> modifiers, int holdMs, List<InputMoveStep> moves, bool focus, out int httpStatus)
        {
            Dictionary<string, object> res = new Dictionary<string, object>();
            ushort primaryVk;
            if (!TryResolveKey(keyName, out primaryVk))
            {
                httpStatus = 400; res["ok"] = false; res["error"] = "unknown_key"; return res;
            }
            List<ushort> modVks = new List<ushort>();
            if (modifiers != null)
            {
                for (int i = 0; i < modifiers.Count; i++)
                {
                    ushort mv;
                    if (!TryResolveKey(modifiers[i], out mv))
                    {
                        httpStatus = 400; res["ok"] = false; res["error"] = "unknown_modifier:" + modifiers[i]; return res;
                    }
                    if (!modVks.Contains(mv)) modVks.Add(mv);
                }
            }

            string blockReason;
            if (IsBlockedShortcut(primaryVk, modVks, out blockReason))
            {
                httpStatus = 403;
                res["ok"] = false;
                res["error"] = blockReason;
                return res;
            }

            if (holdMs < 50) holdMs = 50;
            if (holdMs > 5000) holdMs = 5000;

            List<InputMoveStep> sortedMoves = new List<InputMoveStep>();
            if (moves != null)
            {
                sortedMoves.AddRange(moves);
                sortedMoves.Sort(delegate(InputMoveStep a, InputMoveStep b) { return a.TimeMs.CompareTo(b.TimeMs); });
            }

            lock (_inputLock)
            {
                IntPtr hwnd; int pid; int cw; int ch; string err;
                if (!EnsureInputAllowed(focus, out hwnd, out pid, out cw, out ch, out httpStatus, out err))
                {
                    res["ok"] = false; res["error"] = err; return res;
                }

                List<ushort> pressedMods = new List<ushort>();
                bool primaryDown = false;
                bool aborted = false;
                string abortReason = "";
                int moveIdx = 0;
                int movesExecuted = 0;
                Stopwatch sw = Stopwatch.StartNew();

                try
                {
                    for (int i = 0; i < modVks.Count; i++)
                    {
                        string modErr;
                        if (!TrySendKeyDown(modVks[i], hwnd, pid, out httpStatus, out modErr))
                        {
                            res["ok"] = false; res["error"] = modErr; return res;
                        }
                        pressedMods.Add(modVks[i]);
                    }
                    string pErr;
                    if (!TrySendKeyDown(primaryVk, hwnd, pid, out httpStatus, out pErr))
                    {
                        res["ok"] = false; res["error"] = pErr; return res;
                    }
                    primaryDown = true;

                    while (sw.ElapsedMilliseconds < holdMs)
                    {
                        if (_killSwitch.KillSwitchTripped) { aborted = true; abortReason = "kill_switch_tripped"; break; }
                        if (_killSwitch.InputPausedByHuman) { aborted = true; abortReason = "input_paused_by_human"; break; }
                        if (!_capture.VerifyTargetWindow(hwnd, pid) || GetForegroundWindow() != hwnd)
                        {
                            aborted = true;
                            abortReason = "target_lost_focus";
                            break;
                        }

                        long elapsed = sw.ElapsedMilliseconds;
                        while (moveIdx < sortedMoves.Count && sortedMoves[moveIdx].TimeMs <= elapsed)
                        {
                            InputMoveStep st = sortedMoves[moveIdx++];
                            int cx; int cy; int sx; int sy; int ax; int ay;
                            if (ClientToAbsolute(hwnd, cw, ch, st.UseNormalized, st.X, st.Y, out cx, out cy, out sx, out sy, out ax, out ay))
                            {
                                _killSwitch.MarkRemoteInput();
                                SendMouseAbs(ax, ay, 0);
                                movesExecuted++;
                            }
                        }

                        Thread.Sleep(15);
                    }
                }
                finally
                {
                    if (primaryDown) SendKeyUp(primaryVk);
                    for (int i = pressedMods.Count - 1; i >= 0; i--)
                    {
                        SendKeyUp(pressedMods[i]);
                    }
                }

                if (aborted)
                {
                    httpStatus = abortReason == "kill_switch_tripped" ? 503 : (abortReason == "input_paused_by_human" ? 423 : 409);
                    res["ok"] = false;
                    res["error"] = abortReason;
                    res["elapsed_ms"] = (int)sw.ElapsedMilliseconds;
                    res["moves_executed"] = movesExecuted;
                    return res;
                }

                httpStatus = 200;
                res["ok"] = true;
                res["key"] = keyName;
                res["hold_ms"] = holdMs;
                res["elapsed_ms"] = (int)sw.ElapsedMilliseconds;
                res["moves_executed"] = movesExecuted;
                return res;
            }
        }

        public void ReleaseAllHeldKeys()
        {
            List<ushort> keysToRelease;
            List<uint> mouseToRelease;
            lock (_emitLock)
            {
                lock (_heldLock)
                {
                    keysToRelease = new List<ushort>(_heldVks.Keys);
                    _heldVks.Clear();
                    mouseToRelease = new List<uint>(_heldMouseUpFlags.Keys);
                    _heldMouseUpFlags.Clear();
                }
                for (int i = 0; i < keysToRelease.Count; i++)
                {
                    try { EmitKeyRaw(keysToRelease[i], true); } catch { }
                }
                for (int i = 0; i < mouseToRelease.Count; i++)
                {
                    try { EmitMouseButtonRaw(mouseToRelease[i]); } catch { }
                }
            }
        }

        public void Dispose()
        {
            _disposed = true;
            try { _watchdogTimer.Dispose(); } catch { }
            ReleaseAllHeldKeys();
        }
    }
}
