using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.Globalization;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Threading.Tasks;
using Windows.Foundation;
using Windows.Graphics;
using Windows.Graphics.Capture;
using Windows.Graphics.DirectX;
using Windows.Graphics.DirectX.Direct3D11;

namespace WinterCoop.DotaBridge
{
    public sealed class CaptureResult
    {
        public byte[] Bytes;
        public string ContentType;
        public string Extension;
        public string Tier;
        public int Width;
        public int Height;
        public double NonBlackRatio;
        public string FallbackNotes;
    }

    public sealed class BurstFrameData
    {
        public int Index;
        public int TMs;
        public byte[] Bytes;
        public string Extension;
        public string Tier;
        public double NonBlackRatio;
        public string SavedPath;
    }

    public sealed class CaptureManager
    {
        private const uint PW_RENDERFULLCONTENT = 0x00000002;
        private const int GWL_STYLE = -16;
        private const long WS_VISIBLE = 0x10000000L;
        private const uint D3D11_CREATE_DEVICE_BGRA_SUPPORT = 0x20;
        private const uint D3D11_SDK_VERSION = 7;
        private const int D3D_DRIVER_TYPE_HARDWARE = 1;
        private const int D3D_DRIVER_TYPE_WARP = 5;
        private const uint D3D11_USAGE_STAGING = 3;
        private const uint D3D11_CPU_ACCESS_READ = 0x00020000;
        private const int D3D11_MAP_READ = 1;
        private const uint DXGI_FORMAT_B8G8R8A8_UNORM = 87;
        private const uint DXGI_FORMAT_R8G8B8A8_UNORM = 28;

        private static readonly Guid IID_IGraphicsCaptureItemInterop = new Guid("3628E81B-3CAC-4C60-B7F4-23CE0E0C3356");
        private static readonly Guid IID_IGraphicsCaptureItem = new Guid("79C3F95B-31F7-4EC2-A464-632EF5D30760");
        private static readonly Guid IID_IDXGIDevice = new Guid("54EC77FA-1377-44E6-8C32-88FD5F44C84C");
        private static readonly Guid IID_ID3D11Texture2D = new Guid("6F15AAF2-D208-4E89-9AB4-489535D34F9C");
        private static readonly Guid IID_IDirect3DDxgiInterfaceAccess = new Guid("A9B3D012-3DF2-4EE3-B8D1-8695F457D3C1");

        private delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

        [StructLayout(LayoutKind.Sequential)]
        private struct RECT
        {
            public int Left;
            public int Top;
            public int Right;
            public int Bottom;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct D3D11_TEXTURE2D_DESC
        {
            public uint Width;
            public uint Height;
            public uint MipLevels;
            public uint ArraySize;
            public uint Format;
            public uint SampleCount;
            public uint SampleQuality;
            public uint Usage;
            public uint BindFlags;
            public uint CPUAccessFlags;
            public uint MiscFlags;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct D3D11_MAPPED_SUBRESOURCE
        {
            public IntPtr pData;
            public uint RowPitch;
            public uint DepthPitch;
        }

        [ComImport]
        [Guid("3628E81B-3CAC-4C60-B7F4-23CE0E0C3356")]
        [InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface IGraphicsCaptureItemInterop
        {
            IntPtr CreateForWindow([In] IntPtr window, [In] ref Guid iid);
            IntPtr CreateForMonitor([In] IntPtr monitor, [In] ref Guid iid);
        }

        [ComImport]
        [Guid("A9B3D012-3DF2-4EE3-B8D1-8695F457D3C1")]
        [InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface IDirect3DDxgiInterfaceAccess
        {
            IntPtr GetInterface([In] ref Guid iid);
        }

        [ComImport]
        [Guid("DB6F6DDB-AC77-4E88-8253-819DF9BBF140")]
        [InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface ID3D11Device
        {
            [PreserveSig] int CreateBuffer(IntPtr pDesc, IntPtr pInitialData, out IntPtr ppBuffer);
            [PreserveSig] int CreateTexture1D(IntPtr pDesc, IntPtr pInitialData, out IntPtr ppTexture1D);
            [PreserveSig] int CreateTexture2D([In] ref D3D11_TEXTURE2D_DESC pDesc, IntPtr pInitialData, out IntPtr ppTexture2D);
        }

        [ComImport]
        [Guid("6F15AAF2-D208-4E89-9AB4-489535D34F9C")]
        [InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface ID3D11Texture2D
        {
            void GetDevice(out IntPtr ppDevice);
            [PreserveSig] int GetPrivateData(ref Guid guid, ref uint pDataSize, IntPtr pData);
            [PreserveSig] int SetPrivateData(ref Guid guid, uint dataSize, IntPtr pData);
            [PreserveSig] int SetPrivateDataInterface(ref Guid guid, IntPtr pData);
            void GetType(out int pResourceDimension);
            void SetEvictionPriority(uint evictionPriority);
            uint GetEvictionPriority();
            void GetDesc(out D3D11_TEXTURE2D_DESC pDesc);
        }

        [ComImport]
        [Guid("C0BFA96C-E089-44FB-8EAF-26F8796190DA")]
        [InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface ID3D11DeviceContext
        {
            void GetDevice(out IntPtr ppDevice);
            [PreserveSig] int GetPrivateData(ref Guid guid, ref uint pDataSize, IntPtr pData);
            [PreserveSig] int SetPrivateData(ref Guid guid, uint dataSize, IntPtr pData);
            [PreserveSig] int SetPrivateDataInterface(ref Guid guid, IntPtr pData);
            void Slot7();  // VSSetConstantBuffers
            void Slot8();  // PSSetShaderResources
            void Slot9();  // PSSetShader
            void Slot10(); // PSSetSamplers
            void Slot11(); // VSSetShader
            void Slot12(); // DrawIndexed
            void Slot13(); // Draw
            [PreserveSig] int Map(IntPtr pResource, uint subresource, int mapType, uint mapFlags, out D3D11_MAPPED_SUBRESOURCE pMappedResource);
            void Unmap(IntPtr pResource, uint subresource);
            void Slot16(); // PSSetConstantBuffers
            void Slot17(); // IASetInputLayout
            void Slot18(); // IASetVertexBuffers
            void Slot19(); // IASetIndexBuffer
            void Slot20(); // DrawIndexedInstanced
            void Slot21(); // DrawInstanced
            void Slot22(); // GSSetConstantBuffers
            void Slot23(); // GSSetShader
            void Slot24(); // IASetPrimitiveTopology
            void Slot25(); // VSSetShaderResources
            void Slot26(); // VSSetSamplers
            void Slot27(); // Begin
            void Slot28(); // End
            void Slot29(); // GetData
            void Slot30(); // SetPredication
            void Slot31(); // GSSetShaderResources
            void Slot32(); // GSSetSamplers
            void Slot33(); // OMSetRenderTargets
            void Slot34(); // OMSetRenderTargetsAndUnorderedAccessViews
            void Slot35(); // OMSetBlendState
            void Slot36(); // OMSetDepthStencilState
            void Slot37(); // SOSetTargets
            void Slot38(); // DrawAuto
            void Slot39(); // DrawIndexedInstancedIndirect
            void Slot40(); // DrawInstancedIndirect
            void Slot41(); // Dispatch
            void Slot42(); // DispatchIndirect
            void Slot43(); // RSSetState
            void Slot44(); // RSSetViewports
            void Slot45(); // RSSetScissorRects
            void Slot46(); // CopySubresourceRegion
            void CopyResource(IntPtr pDstResource, IntPtr pSrcResource);
        }

        [DllImport("user32.dll")]
        private static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

        [DllImport("user32.dll")]
        private static extern bool IsWindow(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern bool IsWindowVisible(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern bool IsIconic(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

        [DllImport("user32.dll")]
        private static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

        [DllImport("user32.dll")]
        private static extern bool GetClientRect(IntPtr hWnd, out RECT lpRect);

        [DllImport("user32.dll", SetLastError = true)]
        private static extern bool PrintWindow(IntPtr hWnd, IntPtr hdcBlt, uint nFlags);

        [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW")]
        private static extern IntPtr GetWindowLongPtr64(IntPtr hWnd, int nIndex);

        [DllImport("user32.dll", EntryPoint = "GetWindowLongW")]
        private static extern int GetWindowLong32(IntPtr hWnd, int nIndex);

        private static long GetWindowStyle(IntPtr hWnd)
        {
            if (IntPtr.Size == 8) return GetWindowLongPtr64(hWnd, GWL_STYLE).ToInt64();
            return (long)GetWindowLong32(hWnd, GWL_STYLE);
        }

        private bool IsWindowShown(IntPtr hwnd)
        {
            if (IsWindowVisible(hwnd)) return true;
            // ONLY in explicit --test-target-pid self-test mode (e.g., Windows Session 0 SSH CI):
            // IsWindowVisible() returns false on non-interactive desktops even for shown windows.
            if (_config.TestTargetPid > 0 && (GetWindowStyle(hwnd) & WS_VISIBLE) != 0)
            {
                return true;
            }
            return false;
        }

        [DllImport("d3d11.dll", ExactSpelling = true, PreserveSig = true)]
        private static extern int D3D11CreateDevice(
            IntPtr pAdapter,
            int driverType,
            IntPtr software,
            uint flags,
            IntPtr pFeatureLevels,
            uint featureLevels,
            uint sdkVersion,
            out IntPtr ppDevice,
            out uint pFeatureLevel,
            out IntPtr ppImmediateContext);

        [DllImport("d3d11.dll", ExactSpelling = true, PreserveSig = true)]
        private static extern int CreateDirect3D11DeviceFromDXGIDevice(IntPtr dxgiDevice, out IntPtr graphicsDevice);

        [DllImport("combase.dll", ExactSpelling = true, PreserveSig = true)]
        private static extern int WindowsCreateString([MarshalAs(UnmanagedType.LPWStr)] string sourceString, int length, out IntPtr hstring);

        [DllImport("combase.dll", ExactSpelling = true, PreserveSig = true)]
        private static extern int WindowsDeleteString(IntPtr hstring);

        [DllImport("combase.dll", ExactSpelling = true, PreserveSig = true)]
        private static extern int RoGetActivationFactory(IntPtr activatableClassId, [In] ref Guid iid, out IntPtr factory);

        private readonly BridgeConfig _config;
        private readonly DotaControl _dotaControl;
        private readonly object _captureLock = new object();

        public CaptureManager(BridgeConfig config, DotaControl dotaControl)
        {
            _config = config;
            _dotaControl = dotaControl;
        }

        public bool ResolveTargetWindow(out IntPtr hwnd, out int pid, out string processName, out string error)
        {
            hwnd = IntPtr.Zero;
            pid = 0;
            processName = "";
            error = null;

            List<int> candidatePids = new List<int>();
            bool testMode = (_config.TestTargetPid > 0);
            if (testMode)
            {
                candidatePids.Add(_config.TestTargetPid);
            }
            else
            {
                int spawned = _dotaControl.SpawnedPid;
                if (spawned > 0)
                {
                    candidatePids.Add(spawned);
                }
                try
                {
                    Process[] dotaProcs = Process.GetProcessesByName("dota2");
                    for (int i = 0; i < dotaProcs.Length; i++)
                    {
                        if (!candidatePids.Contains(dotaProcs[i].Id))
                        {
                            candidatePids.Add(dotaProcs[i].Id);
                        }
                        dotaProcs[i].Dispose();
                    }
                }
                catch { }
            }

            if (candidatePids.Count == 0)
            {
                error = testMode ? "test_target_pid_missing" : "dota2_not_running";
                return false;
            }

            for (int i = 0; i < candidatePids.Count; i++)
            {
                int candPid = candidatePids[i];
                string pName;
                try
                {
                    using (Process proc = Process.GetProcessById(candPid))
                    {
                        if (proc.HasExited) continue;
                        pName = proc.ProcessName;
                        if (!testMode && !string.Equals(pName, "dota2", StringComparison.OrdinalIgnoreCase))
                        {
                            continue;
                        }
                        IntPtr mainHwnd = proc.MainWindowHandle;
                        if (IsUsableWindowForPid(mainHwnd, candPid, testMode))
                        {
                            hwnd = mainHwnd;
                            pid = candPid;
                            processName = pName;
                            return true;
                        }
                    }
                }
                catch
                {
                    continue;
                }

                // Fallback: EnumWindows for largest visible non-minimized window of this exact PID
                IntPtr found = FindLargestWindowForPid(candPid, testMode);
                if (found != IntPtr.Zero)
                {
                    hwnd = found;
                    pid = candPid;
                    processName = pName;
                    return true;
                }
            }

            error = testMode ? "test_target_window_missing_or_minimized" : "dota2_window_missing_or_minimized";
            return false;
        }

        public bool VerifyTargetWindow(IntPtr hwnd, int expectedPid)
        {
            if (hwnd == IntPtr.Zero || expectedPid <= 0) return false;
            if (!IsWindow(hwnd) || !IsWindowShown(hwnd) || IsIconic(hwnd)) return false;

            uint actualPid;
            GetWindowThreadProcessId(hwnd, out actualPid);
            if ((int)actualPid != expectedPid) return false;

            if (_config.TestTargetPid > 0)
            {
                return expectedPid == _config.TestTargetPid;
            }
            try
            {
                using (Process p = Process.GetProcessById(expectedPid))
                {
                    return !p.HasExited && string.Equals(p.ProcessName, "dota2", StringComparison.OrdinalIgnoreCase);
                }
            }
            catch
            {
                return false;
            }
        }

        private bool IsUsableWindowForPid(IntPtr hwnd, int expectedPid, bool allowSession0WsVisible)
        {
            if (hwnd == IntPtr.Zero || !IsWindow(hwnd) || IsIconic(hwnd)) return false;
            if (!IsWindowVisible(hwnd) && !(allowSession0WsVisible && (GetWindowStyle(hwnd) & WS_VISIBLE) != 0)) return false;
            uint winPid;
            GetWindowThreadProcessId(hwnd, out winPid);
            if ((int)winPid != expectedPid) return false;
            RECT rc;
            if (!GetClientRect(hwnd, out rc)) return false;
            return (rc.Right - rc.Left) >= 80 && (rc.Bottom - rc.Top) >= 60;
        }

        private IntPtr FindLargestWindowForPid(int targetPid, bool allowSession0WsVisible)
        {
            IntPtr bestHwnd = IntPtr.Zero;
            long bestArea = 0;

            EnumWindows(delegate(IntPtr hWnd, IntPtr lParam)
            {
                if (IsIconic(hWnd)) return true;
                if (!IsWindowVisible(hWnd) && !(allowSession0WsVisible && (GetWindowStyle(hWnd) & WS_VISIBLE) != 0)) return true;
                uint winPid;
                GetWindowThreadProcessId(hWnd, out winPid);
                if ((int)winPid != targetPid) return true;
                RECT rc;
                if (!GetClientRect(hWnd, out rc)) return true;
                int w = rc.Right - rc.Left;
                int h = rc.Bottom - rc.Top;
                if (w >= 80 && h >= 60)
                {
                    long area = (long)w * (long)h;
                    if (area > bestArea)
                    {
                        bestArea = area;
                        bestHwnd = hWnd;
                    }
                }
                return true;
            }, IntPtr.Zero);

            return bestHwnd;
        }

        public bool CaptureFrame(string mode, string format, int quality, out CaptureResult result, out int httpStatus, out string error)
        {
            return CaptureFrame(mode, format, quality, false, out result, out httpStatus, out error);
        }

        public bool CaptureFrame(string mode, string format, int quality, bool allowDotaJpegFallback, out CaptureResult result, out int httpStatus, out string error)
        {
            result = null;
            error = null;
            if (string.IsNullOrWhiteSpace(mode)) mode = "auto";
            mode = mode.Trim().ToLowerInvariant();
            if (mode != "auto" && mode != "wgc" && mode != "printwindow" && mode != "dota_jpeg")
            {
                httpStatus = 400;
                error = "invalid_capture_mode";
                return false;
            }
            if (string.IsNullOrWhiteSpace(format)) format = "jpeg";
            format = format.Trim().ToLowerInvariant();
            if (format == "jpg") format = "jpeg";
            if (format != "jpeg" && format != "png")
            {
                httpStatus = 400;
                error = "invalid_capture_format";
                return false;
            }
            if (quality < 30) quality = 30;
            if (quality > 98) quality = 98;

            lock (_captureLock)
            {
                List<string> notes = new List<string>();
                IntPtr hwnd = IntPtr.Zero;
                int pid = 0;
                string procName = "";
                string resolveErr = null;

                bool needWindow = (mode != "dota_jpeg");
                if (needWindow)
                {
                    if (!ResolveTargetWindow(out hwnd, out pid, out procName, out resolveErr))
                    {
                        if (mode == "auto" && !string.IsNullOrEmpty(_dotaControl.GetScreenshotsDir()))
                        {
                            notes.Add("window:" + resolveErr);
                        }
                        else
                        {
                            httpStatus = 409;
                            error = resolveErr;
                            return false;
                        }
                    }
                }

                // Tier 1: Windows.Graphics.Capture
                if ((mode == "auto" || mode == "wgc") && hwnd != IntPtr.Zero)
                {
                    if (!VerifyTargetWindow(hwnd, pid))
                    {
                        httpStatus = 409;
                        error = "target_window_invalid_before_wgc";
                        return false;
                    }
                    Bitmap wgcBmp = null;
                    string wgcErr = null;
                    try
                    {
                        wgcBmp = TryCaptureWgc(hwnd, out wgcErr);
                    }
                    catch (Exception ex)
                    {
                        wgcErr = ex.GetType().Name + ": " + ex.Message;
                    }

                    if (wgcBmp != null)
                    {
                        using (wgcBmp)
                        {
                            double ratio = ComputeNonBlackRatio(wgcBmp);
                            if (ratio > 0.01 || mode == "wgc")
                            {
                                result = EncodeBitmap(wgcBmp, format, quality, "wgc", ratio, string.Join("; ", notes.ToArray()));
                                httpStatus = 200;
                                return true;
                            }
                            notes.Add("wgc:all_black_frame");
                        }
                    }
                    else
                    {
                        notes.Add("wgc:" + (wgcErr ?? "failed"));
                        if (mode == "wgc")
                        {
                            httpStatus = 502;
                            error = string.Join("; ", notes.ToArray());
                            return false;
                        }
                    }
                }

                // Tier 2: Win32 PrintWindow strictly on target HWND (never desktop!)
                if ((mode == "auto" || mode == "printwindow") && hwnd != IntPtr.Zero)
                {
                    if (!VerifyTargetWindow(hwnd, pid))
                    {
                        httpStatus = 409;
                        error = "target_window_invalid_before_printwindow";
                        return false;
                    }
                    string pwErr = null;
                    string pwSubNote = null;
                    Bitmap pwBmp = TryCapturePrintWindow(hwnd, out pwSubNote, out pwErr);
                    if (pwBmp != null)
                    {
                        if (!string.IsNullOrEmpty(pwSubNote)) notes.Add(pwSubNote);
                        using (pwBmp)
                        {
                            double ratio = ComputeNonBlackRatio(pwBmp);
                            if (ratio > 0.01 || mode == "printwindow")
                            {
                                result = EncodeBitmap(pwBmp, format, quality, "printwindow", ratio, string.Join("; ", notes.ToArray()));
                                httpStatus = 200;
                                return true;
                            }
                            notes.Add("printwindow:all_black_frame");
                        }
                    }
                    else
                    {
                        notes.Add("printwindow:" + (pwErr ?? "failed"));
                        if (mode == "printwindow")
                        {
                            httpStatus = 502;
                            error = string.Join("; ", notes.ToArray());
                            return false;
                        }
                    }
                }

                // Tier 3: Dota console 'jpeg' screenshot fallback
                if (mode == "dota_jpeg" || (mode == "auto" && allowDotaJpegFallback))
                {
                    if (!allowDotaJpegFallback)
                    {
                        notes.Add("dota_jpeg:lease_required");
                        httpStatus = 409;
                        error = "lease_required_for_dota_jpeg: " + string.Join("; ", notes.ToArray());
                        return false;
                    }
                    string jpegErr = null;
                    CaptureResult djRes = TryCaptureDotaJpeg(format, quality, out jpegErr);
                    if (djRes != null)
                    {
                        djRes.FallbackNotes = string.Join("; ", notes.ToArray());
                        result = djRes;
                        httpStatus = 200;
                        return true;
                    }
                    notes.Add("dota_jpeg:" + (jpegErr ?? "failed"));
                }
                else if (mode == "auto")
                {
                    notes.Add("dota_jpeg:disabled");
                }

                httpStatus = 502;
                error = "all_capture_tiers_failed: " + string.Join("; ", notes.ToArray());
                return false;
            }
        }

        private static Bitmap TryCaptureWgc(IntPtr hwnd, out string error)
        {
            error = null;
            bool supported = false;
            try
            {
                supported = GraphicsCaptureSession.IsSupported();
            }
            catch (Exception ex)
            {
                error = "IsSupported_threw:" + ex.Message;
                return null;
            }
            if (!supported)
            {
                error = "wgc_not_supported";
                return null;
            }

            IntPtr hstring = IntPtr.Zero;
            IntPtr factoryPtr = IntPtr.Zero;
            IntPtr itemPtr = IntPtr.Zero;
            IntPtr d3dDevicePtr = IntPtr.Zero;
            IntPtr d3dContextPtr = IntPtr.Zero;
            IntPtr dxgiDevicePtr = IntPtr.Zero;
            IntPtr winrtDevicePtr = IntPtr.Zero;
            IntPtr srcTexPtr = IntPtr.Zero;
            IntPtr stagingTexPtr = IntPtr.Zero;

            IGraphicsCaptureItemInterop interop = null;
            ID3D11Texture2D srcTex = null;
            ID3D11Device d3dDev = null;
            ID3D11DeviceContext d3dCtx = null;
            GraphicsCaptureItem item = null;
            IDirect3DDevice d3dWinrtDevice = null;
            Direct3D11CaptureFramePool framePool = null;
            GraphicsCaptureSession session = null;
            Direct3D11CaptureFrame frame = null;

            try
            {
                const string className = "Windows.Graphics.Capture.GraphicsCaptureItem";
                int hr = WindowsCreateString(className, className.Length, out hstring);
                if (hr < 0) { error = "WindowsCreateString_hr_0x" + hr.ToString("X8"); return null; }

                Guid interopIid = IID_IGraphicsCaptureItemInterop;
                hr = RoGetActivationFactory(hstring, ref interopIid, out factoryPtr);
                if (hr < 0 || factoryPtr == IntPtr.Zero) { error = "RoGetActivationFactory_hr_0x" + hr.ToString("X8"); return null; }

                interop = (IGraphicsCaptureItemInterop)Marshal.GetObjectForIUnknown(factoryPtr);
                Guid itemIid = IID_IGraphicsCaptureItem;
                itemPtr = interop.CreateForWindow(hwnd, ref itemIid);
                if (itemPtr == IntPtr.Zero) { error = "CreateForWindow_null"; return null; }
                item = (GraphicsCaptureItem)Marshal.GetObjectForIUnknown(itemPtr);

                SizeInt32 size = item.Size;
                if (size.Width <= 0 || size.Height <= 0 || size.Width > 7680 || size.Height > 4320)
                {
                    error = "invalid_capture_item_size";
                    return null;
                }

                uint featureLevel;
                hr = D3D11CreateDevice(IntPtr.Zero, D3D_DRIVER_TYPE_HARDWARE, IntPtr.Zero, D3D11_CREATE_DEVICE_BGRA_SUPPORT, IntPtr.Zero, 0, D3D11_SDK_VERSION, out d3dDevicePtr, out featureLevel, out d3dContextPtr);
                if (hr < 0)
                {
                    hr = D3D11CreateDevice(IntPtr.Zero, D3D_DRIVER_TYPE_WARP, IntPtr.Zero, D3D11_CREATE_DEVICE_BGRA_SUPPORT, IntPtr.Zero, 0, D3D11_SDK_VERSION, out d3dDevicePtr, out featureLevel, out d3dContextPtr);
                    if (hr < 0) { error = "D3D11CreateDevice_hr_0x" + hr.ToString("X8"); return null; }
                }

                Guid dxgiIid = IID_IDXGIDevice;
                hr = Marshal.QueryInterface(d3dDevicePtr, ref dxgiIid, out dxgiDevicePtr);
                if (hr < 0 || dxgiDevicePtr == IntPtr.Zero) { error = "QueryDXGIDevice_hr_0x" + hr.ToString("X8"); return null; }

                hr = CreateDirect3D11DeviceFromDXGIDevice(dxgiDevicePtr, out winrtDevicePtr);
                if (hr < 0 || winrtDevicePtr == IntPtr.Zero) { error = "CreateDirect3D11DeviceFromDXGIDevice_hr_0x" + hr.ToString("X8"); return null; }
                d3dWinrtDevice = (IDirect3DDevice)Marshal.GetObjectForIUnknown(winrtDevicePtr);

                framePool = Direct3D11CaptureFramePool.CreateFreeThreaded(
                    d3dWinrtDevice,
                    DirectXPixelFormat.B8G8R8A8UIntNormalized,
                    1,
                    size);

                session = framePool.CreateCaptureSession(item);
                TryDisableCursorCapture(session);

                TaskCompletionSource<Direct3D11CaptureFrame> tcs = new TaskCompletionSource<Direct3D11CaptureFrame>();
                TypedEventHandler<Direct3D11CaptureFramePool, object> handler = delegate(Direct3D11CaptureFramePool sender, object args)
                {
                    Direct3D11CaptureFrame f = null;
                    try
                    {
                        f = sender.TryGetNextFrame();
                        if (f != null)
                        {
                            // No disposable wait handle => zero ObjectDisposedException on WinRT threadpool!
                            if (!tcs.TrySetResult(f))
                            {
                                f.Dispose();
                            }
                        }
                    }
                    catch
                    {
                        if (f != null) { try { f.Dispose(); } catch { } }
                    }
                };

                framePool.FrameArrived += handler;
                try
                {
                    session.StartCapture();
                    if (!tcs.Task.Wait(1500))
                    {
                        tcs.TrySetCanceled();
                        // Dispose any frame that raced in right before TrySetCanceled()
                        if (tcs.Task.Status == TaskStatus.RanToCompletion)
                        {
                            try
                            {
                                Direct3D11CaptureFrame late = tcs.Task.Result;
                                if (late != null) late.Dispose();
                            }
                            catch { }
                        }
                        error = "wgc_frame_timeout";
                        return null;
                    }
                    if (tcs.Task.Status == TaskStatus.RanToCompletion)
                    {
                        frame = tcs.Task.Result;
                    }
                }
                finally
                {
                    try { framePool.FrameArrived -= handler; } catch { }
                }

                if (frame == null || frame.Surface == null)
                {
                    error = "wgc_frame_null";
                    return null;
                }

                IDirect3DDxgiInterfaceAccess access = (IDirect3DDxgiInterfaceAccess)frame.Surface;
                Guid texIid = IID_ID3D11Texture2D;
                srcTexPtr = access.GetInterface(ref texIid);
                if (srcTexPtr == IntPtr.Zero) { error = "GetInterface_ID3D11Texture2D_null"; return null; }

                srcTex = (ID3D11Texture2D)Marshal.GetObjectForIUnknown(srcTexPtr);
                D3D11_TEXTURE2D_DESC desc;
                srcTex.GetDesc(out desc);
                if (desc.Width == 0 || desc.Height == 0 || desc.Width > 7680 || desc.Height > 4320)
                {
                    error = "invalid_texture_dimensions";
                    return null;
                }
                if (desc.Format != DXGI_FORMAT_B8G8R8A8_UNORM && desc.Format != DXGI_FORMAT_R8G8B8A8_UNORM)
                {
                    error = "unsupported_dxgi_format_" + desc.Format;
                    return null;
                }

                D3D11_TEXTURE2D_DESC stagingDesc = new D3D11_TEXTURE2D_DESC();
                stagingDesc.Width = desc.Width;
                stagingDesc.Height = desc.Height;
                stagingDesc.MipLevels = 1;
                stagingDesc.ArraySize = 1;
                stagingDesc.Format = desc.Format;
                stagingDesc.SampleCount = 1;
                stagingDesc.SampleQuality = 0;
                stagingDesc.Usage = D3D11_USAGE_STAGING;
                stagingDesc.BindFlags = 0;
                stagingDesc.CPUAccessFlags = D3D11_CPU_ACCESS_READ;
                stagingDesc.MiscFlags = 0;

                d3dDev = (ID3D11Device)Marshal.GetObjectForIUnknown(d3dDevicePtr);
                hr = d3dDev.CreateTexture2D(ref stagingDesc, IntPtr.Zero, out stagingTexPtr);
                if (hr < 0 || stagingTexPtr == IntPtr.Zero) { error = "CreateStagingTexture2D_hr_0x" + hr.ToString("X8"); return null; }

                d3dCtx = (ID3D11DeviceContext)Marshal.GetObjectForIUnknown(d3dContextPtr);
                d3dCtx.CopyResource(stagingTexPtr, srcTexPtr);

                D3D11_MAPPED_SUBRESOURCE mapped;
                hr = d3dCtx.Map(stagingTexPtr, 0, D3D11_MAP_READ, 0, out mapped);
                if (hr < 0 || mapped.pData == IntPtr.Zero) { error = "Map_hr_0x" + hr.ToString("X8"); return null; }

                try
                {
                    int w = (int)desc.Width;
                    int h = (int)desc.Height;
                    Bitmap bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
                    bool bmpTransferred = false;
                    try
                    {
                        BitmapData bmpData = bmp.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
                        try
                        {
                            int rowBytes = w * 4;
                            byte[] rowBuf = new byte[rowBytes];
                            bool swapRB = (desc.Format == DXGI_FORMAT_R8G8B8A8_UNORM);
                            for (int y = 0; y < h; y++)
                            {
                                IntPtr srcRow = IntPtr.Add(mapped.pData, y * (int)mapped.RowPitch);
                                IntPtr dstRow = IntPtr.Add(bmpData.Scan0, y * bmpData.Stride);
                                Marshal.Copy(srcRow, rowBuf, 0, rowBytes);
                                if (swapRB)
                                {
                                    for (int x = 0; x < rowBytes; x += 4)
                                    {
                                        byte r = rowBuf[x];
                                        rowBuf[x] = rowBuf[x + 2];
                                        rowBuf[x + 2] = r;
                                    }
                                }
                                Marshal.Copy(rowBuf, 0, dstRow, rowBytes);
                            }
                        }
                        finally
                        {
                            bmp.UnlockBits(bmpData);
                        }
                        bmpTransferred = true;
                        return bmp;
                    }
                    finally
                    {
                        if (!bmpTransferred)
                        {
                            try { bmp.Dispose(); } catch { }
                        }
                    }
                }
                finally
                {
                    d3dCtx.Unmap(stagingTexPtr, 0);
                }
            }
            finally
            {
                if (frame != null) { try { frame.Dispose(); } catch { } }
                if (session != null) { try { session.Dispose(); } catch { } }
                if (framePool != null) { try { framePool.Dispose(); } catch { } }
                if (item != null) { try { if (Marshal.IsComObject(item)) Marshal.ReleaseComObject(item); } catch { } }
                if (d3dWinrtDevice != null) { try { d3dWinrtDevice.Dispose(); } catch { } }
                if (d3dCtx != null) { try { if (Marshal.IsComObject(d3dCtx)) Marshal.ReleaseComObject(d3dCtx); } catch { } }
                if (d3dDev != null) { try { if (Marshal.IsComObject(d3dDev)) Marshal.ReleaseComObject(d3dDev); } catch { } }
                if (srcTex != null) { try { if (Marshal.IsComObject(srcTex)) Marshal.ReleaseComObject(srcTex); } catch { } }
                if (interop != null) { try { if (Marshal.IsComObject(interop)) Marshal.ReleaseComObject(interop); } catch { } }
                if (stagingTexPtr != IntPtr.Zero) Marshal.Release(stagingTexPtr);
                if (srcTexPtr != IntPtr.Zero) Marshal.Release(srcTexPtr);
                if (winrtDevicePtr != IntPtr.Zero) Marshal.Release(winrtDevicePtr);
                if (dxgiDevicePtr != IntPtr.Zero) Marshal.Release(dxgiDevicePtr);
                if (d3dContextPtr != IntPtr.Zero) Marshal.Release(d3dContextPtr);
                if (d3dDevicePtr != IntPtr.Zero) Marshal.Release(d3dDevicePtr);
                if (itemPtr != IntPtr.Zero) Marshal.Release(itemPtr);
                if (factoryPtr != IntPtr.Zero) Marshal.Release(factoryPtr);
                if (hstring != IntPtr.Zero) WindowsDeleteString(hstring);
            }
        }

        private static void TryDisableCursorCapture(GraphicsCaptureSession session)
        {
            try
            {
                PropertyInfo prop = session.GetType().GetProperty("IsCursorCaptureEnabled");
                if (prop != null && prop.CanWrite)
                {
                    prop.SetValue(session, false, null);
                }
            }
            catch { }
        }

        private static Bitmap TryCapturePrintWindow(IntPtr hwnd, out string subNote, out string error)
        {
            subNote = null;
            error = null;
            RECT rc;
            if (!GetWindowRect(hwnd, out rc))
            {
                error = "GetWindowRect_failed";
                return null;
            }
            int w = rc.Right - rc.Left;
            int h = rc.Bottom - rc.Top;
            if (w <= 0 || h <= 0 || w > 7680 || h > 4320)
            {
                error = "invalid_window_rect";
                return null;
            }

            Bitmap bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
            bool bmpTransferred = false;
            try
            {
                bool ok = false;
                using (Graphics g = Graphics.FromImage(bmp))
                {
                    IntPtr hdc = g.GetHdc();
                    try
                    {
                        ok = PrintWindow(hwnd, hdc, PW_RENDERFULLCONTENT);
                    }
                    finally
                    {
                        g.ReleaseHdc(hdc);
                    }
                }

                if (ok && ComputeNonBlackRatio(bmp) > 0.01)
                {
                    subNote = "printwindow_sub=renderfullcontent";
                    bmpTransferred = true;
                    return bmp;
                }

                // Retry with flags=0 strictly on the same HWND
                using (Graphics g = Graphics.FromImage(bmp))
                {
                    IntPtr hdc = g.GetHdc();
                    try
                    {
                        ok = PrintWindow(hwnd, hdc, 0);
                    }
                    finally
                    {
                        g.ReleaseHdc(hdc);
                    }
                }

                if (ok && ComputeNonBlackRatio(bmp) > 0.01)
                {
                    subNote = "printwindow_sub=flags0";
                    bmpTransferred = true;
                    return bmp;
                }

                if (!ok)
                {
                    error = "PrintWindow_returned_false";
                    return null;
                }
                subNote = "printwindow_sub=flags0";
                bmpTransferred = true;
                return bmp;
            }
            finally
            {
                if (!bmpTransferred)
                {
                    try { bmp.Dispose(); } catch { }
                }
            }
        }

        private CaptureResult TryCaptureDotaJpeg(string format, int quality, out string error)
        {
            error = null;
            string shotDir = _dotaControl.GetScreenshotsDir();
            if (string.IsNullOrEmpty(shotDir))
            {
                error = "dota_root_not_configured";
                return null;
            }

            Dictionary<string, DateTime> before = new Dictionary<string, DateTime>(StringComparer.OrdinalIgnoreCase);
            if (Directory.Exists(shotDir))
            {
                string[] existing = Directory.GetFiles(shotDir, "*.jpg");
                for (int i = 0; i < existing.Length; i++)
                {
                    try { before[existing[i]] = File.GetLastWriteTimeUtc(existing[i]); } catch { }
                }
            }

            DateTime startUtc = DateTime.UtcNow;
            NetconResult nc = _dotaControl.SendConsoleCommand("jpeg", 400);
            if (!nc.Connected)
            {
                error = "netcon_unavailable:" + (nc.Error ?? "disconnected");
                return null;
            }

            string foundPath = null;
            DateTime deadline = DateTime.UtcNow.AddMilliseconds(3000);
            while (DateTime.UtcNow < deadline && foundPath == null)
            {
                if (Directory.Exists(shotDir))
                {
                    string[] files = Directory.GetFiles(shotDir, "*.jpg");
                    DateTime newest = DateTime.MinValue;
                    for (int i = 0; i < files.Length; i++)
                    {
                        try
                        {
                            FileInfo fi = new FileInfo(files[i]);
                            if (fi.Length < 128) continue;
                            DateTime prev;
                            bool isNew = !before.TryGetValue(files[i], out prev) || fi.LastWriteTimeUtc > prev;
                            if (isNew && fi.LastWriteTimeUtc >= startUtc.AddSeconds(-1) && fi.LastWriteTimeUtc >= newest)
                            {
                                newest = fi.LastWriteTimeUtc;
                                foundPath = files[i];
                            }
                        }
                        catch { }
                    }
                }
                if (foundPath == null) Thread.Sleep(100);
            }

            if (foundPath == null)
            {
                error = "screenshot_timeout_3s";
                return null;
            }

            byte[] rawBytes = null;
            for (int attempt = 0; attempt < 5; attempt++)
            {
                try
                {
                    using (FileStream fs = new FileStream(foundPath, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
                    {
                        rawBytes = new byte[fs.Length];
                        int read = 0;
                        while (read < rawBytes.Length)
                        {
                            int n = fs.Read(rawBytes, read, rawBytes.Length - read);
                            if (n <= 0) break;
                            read += n;
                        }
                    }
                    break;
                }
                catch
                {
                    Thread.Sleep(60);
                }
            }
            if (rawBytes == null || rawBytes.Length < 128)
            {
                error = "failed_to_read_screenshot";
                return null;
            }

            using (MemoryStream ms = new MemoryStream(rawBytes))
            using (Bitmap bmp = new Bitmap(ms))
            {
                double ratio = ComputeNonBlackRatio(bmp);
                if (format == "jpeg")
                {
                    CaptureResult r = new CaptureResult();
                    r.Bytes = rawBytes;
                    r.ContentType = "image/jpeg";
                    r.Extension = ".jpg";
                    r.Tier = "dota_jpeg";
                    r.Width = bmp.Width;
                    r.Height = bmp.Height;
                    r.NonBlackRatio = ratio;
                    r.FallbackNotes = "";
                    return r;
                }
                return EncodeBitmap(bmp, format, quality, "dota_jpeg", ratio, "");
            }
        }

        public static double ComputeNonBlackRatio(Bitmap bmp)
        {
            if (bmp == null || bmp.Width <= 0 || bmp.Height <= 0) return 0.0;
            int stepX = Math.Max(1, bmp.Width / 48);
            int stepY = Math.Max(1, bmp.Height / 48);
            int total = 0;
            int nonBlack = 0;

            for (int y = 0; y < bmp.Height; y += stepY)
            {
                for (int x = 0; x < bmp.Width; x += stepX)
                {
                    Color c = bmp.GetPixel(x, y);
                    total++;
                    if (c.R > 12 || c.G > 12 || c.B > 12)
                    {
                        nonBlack++;
                    }
                }
            }
            return total == 0 ? 0.0 : (double)nonBlack / (double)total;
        }

        private static CaptureResult EncodeBitmap(Bitmap bmp, string format, int quality, string tier, double nonBlackRatio, string notes)
        {
            using (MemoryStream ms = new MemoryStream())
            {
                string contentType;
                string ext;
                if (format == "png")
                {
                    bmp.Save(ms, ImageFormat.Png);
                    contentType = "image/png";
                    ext = ".png";
                }
                else
                {
                    ImageCodecInfo jpegCodec = GetJpegCodec();
                    if (jpegCodec != null)
                    {
                        using (EncoderParameters ep = new EncoderParameters(1))
                        using (EncoderParameter qp = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, (long)quality))
                        {
                            ep.Param[0] = qp;
                            bmp.Save(ms, jpegCodec, ep);
                        }
                    }
                    else
                    {
                        bmp.Save(ms, ImageFormat.Jpeg);
                    }
                    contentType = "image/jpeg";
                    ext = ".jpg";
                }

                CaptureResult res = new CaptureResult();
                res.Bytes = ms.ToArray();
                res.ContentType = contentType;
                res.Extension = ext;
                res.Tier = tier;
                res.Width = bmp.Width;
                res.Height = bmp.Height;
                res.NonBlackRatio = nonBlackRatio;
                res.FallbackNotes = notes ?? "";
                return res;
            }
        }

        public static bool ComposeContactSheet(List<BurstFrameData> frames, int quality, out byte[] jpegBytes, out int sheetWidth, out int sheetHeight, out string error)
        {
            jpegBytes = null;
            sheetWidth = 0;
            sheetHeight = 0;
            error = null;
            if (frames == null || frames.Count == 0)
            {
                error = "no_frames_for_sheet";
                return false;
            }
            if (quality < 30) quality = 30;
            if (quality > 98) quality = 98;

            try
            {
                int firstW = 1280;
                int firstH = 720;
                try
                {
                    using (MemoryStream ms0 = new MemoryStream(frames[0].Bytes))
                    using (Bitmap b0 = new Bitmap(ms0))
                    {
                        if (b0.Width > 0 && b0.Height > 0)
                        {
                            firstW = b0.Width;
                            firstH = b0.Height;
                        }
                    }
                }
                catch (Exception ex)
                {
                    error = "decode_first_frame_failed:" + ex.Message;
                    return false;
                }

                int cols = frames.Count <= 4 ? 2 : 3;
                int rows = (frames.Count + cols - 1) / cols;
                const int targetWidth = 1280;
                const int pad = 8;
                int cellW = (targetWidth - pad * (cols + 1)) / cols;
                double aspect = (double)firstH / (double)firstW;
                int cellH = (int)Math.Round(cellW * aspect);
                if (cellH < 120) cellH = 120;
                if (cellH > 480) cellH = 480;

                sheetWidth = pad + cols * (cellW + pad);
                sheetHeight = pad + rows * (cellH + pad);

                using (Bitmap sheet = new Bitmap(sheetWidth, sheetHeight, PixelFormat.Format24bppRgb))
                using (Graphics g = Graphics.FromImage(sheet))
                using (Font labelFont = new Font("Segoe UI", 12f, FontStyle.Bold))
                using (Brush bgBrush = new SolidBrush(Color.FromArgb(200, 0, 0, 0)))
                using (Brush textBrush = new SolidBrush(Color.White))
                using (Pen borderPen = new Pen(Color.FromArgb(90, 100, 120), 1f))
                {
                    g.Clear(Color.FromArgb(22, 24, 28));
                    g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                    g.SmoothingMode = SmoothingMode.AntiAlias;
                    g.TextRenderingHint = TextRenderingHint.ClearTypeGridFit;

                    for (int i = 0; i < frames.Count; i++)
                    {
                        BurstFrameData fr = frames[i];
                        int col = i % cols;
                        int row = i / cols;
                        int x = pad + col * (cellW + pad);
                        int y = pad + row * (cellH + pad);
                        Rectangle tileRect = new Rectangle(x, y, cellW, cellH);

                        using (Brush tileBg = new SolidBrush(Color.Black))
                        {
                            g.FillRectangle(tileBg, tileRect);
                        }

                        using (MemoryStream fms = new MemoryStream(fr.Bytes))
                        using (Bitmap src = new Bitmap(fms))
                        {
                            double scaleX = (double)cellW / (double)src.Width;
                            double scaleY = (double)cellH / (double)src.Height;
                            double scale = Math.Min(scaleX, scaleY);
                            int drawW = Math.Max(1, (int)Math.Round(src.Width * scale));
                            int drawH = Math.Max(1, (int)Math.Round(src.Height * scale));
                            int drawX = x + (cellW - drawW) / 2;
                            int drawY = y + (cellH - drawH) / 2;
                            g.DrawImage(src, new Rectangle(drawX, drawY, drawW, drawH));
                        }

                        g.DrawRectangle(borderPen, x, y, cellW - 1, cellH - 1);

                        string label = string.Format(CultureInfo.InvariantCulture, "#{0} +{1}ms", fr.Index, fr.TMs);
                        SizeF sz = g.MeasureString(label, labelFont);
                        int badgeW = (int)Math.Ceiling(sz.Width) + 12;
                        int badgeH = (int)Math.Ceiling(sz.Height) + 4;
                        g.FillRectangle(bgBrush, x + 6, y + 6, badgeW, badgeH);
                        g.DrawString(label, labelFont, textBrush, (float)(x + 12), (float)(y + 8));
                    }

                    CaptureResult encoded = EncodeBitmap(sheet, "jpeg", quality, "contact_sheet", ComputeNonBlackRatio(sheet), "");
                    jpegBytes = encoded.Bytes;
                    return true;
                }
            }
            catch (Exception ex)
            {
                jpegBytes = null;
                sheetWidth = 0;
                sheetHeight = 0;
                error = "contact_sheet_exception:" + ex.Message;
                return false;
            }
        }

        private static ImageCodecInfo GetJpegCodec()
        {
            ImageCodecInfo[] codecs = ImageCodecInfo.GetImageEncoders();
            for (int i = 0; i < codecs.Length; i++)
            {
                if (codecs[i].FormatID == ImageFormat.Jpeg.Guid)
                {
                    return codecs[i];
                }
            }
            return null;
        }
    }
}
