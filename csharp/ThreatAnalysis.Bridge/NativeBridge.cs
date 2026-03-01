using System;
using System.Runtime.InteropServices;
using System.Text.Json;
using ThreatAnalysis.Core;

namespace ThreatAnalysis.Bridge
{
    public static class NativeBridge
    {
        private static readonly IThreatService _threatService = new ThreatService();

        private static readonly IWebsiteMonitorService _monitorService = new WebsiteMonitorService();

        [UnmanagedCallersOnly(EntryPoint = "ping")]
        public static unsafe byte* Ping()
        {
            return StringToHGlobalAnsi("pong");
        }

        [UnmanagedCallersOnly(EntryPoint = "check_website")]
        public static unsafe byte* CheckWebsite(byte* urlPtr)
        {
            try
            {
                string url = Marshal.PtrToStringAnsi((IntPtr)urlPtr) ?? string.Empty;
                // Since this is async but UnmanagedCallersOnly must be synchronous, we use .GetAwaiter().GetResult()
                // In production, we'd use a more robust async-to-sync bridge
                var status = _monitorService.CheckWebsiteAsync(url).GetAwaiter().GetResult();
                string json = JsonSerializer.Serialize(status, SourceGenerationContext.Default.WebsiteStatusDto);
                return StringToHGlobalAnsi(json);
            }
            catch (Exception)
            {
                return null;
            }
        }

        [UnmanagedCallersOnly(EntryPoint = "get_latest_threat_events")]
        public static unsafe byte* GetLatestThreatEvents(int count)
        {
            try
            {
                var events = _threatService.GetLatestEvents(count);
                string json = JsonSerializer.Serialize(events, SourceGenerationContext.Default.IEnumerableThreatEventDto);
                return StringToHGlobalAnsi(json);
            }
            catch (Exception)
            {
                return null;
            }
        }

        [UnmanagedCallersOnly(EntryPoint = "get_site_dashboard")]
        public static unsafe byte* GetSiteDashboard(byte* urlPtr)
        {
            try
            {
                string url = Marshal.PtrToStringAnsi((IntPtr)urlPtr) ?? string.Empty;
                var dashboard = SiteAnalyticsService.GetDashboard(url);
                string json = JsonSerializer.Serialize(dashboard, SourceGenerationContext.Default.SiteDashboardDto);
                return StringToHGlobalAnsi(json);
            }
            catch (Exception)
            {
                return null;
            }
        }

        private static unsafe byte* StringToHGlobalAnsi(string s)
        {
            if (s == null) return null;
            int size = System.Text.Encoding.UTF8.GetByteCount(s);
            byte* ptr = (byte*)Marshal.AllocHGlobal(size + 1);
            fixed (char* strPtr = s)
            {
                System.Text.Encoding.UTF8.GetBytes(strPtr, s.Length, ptr, size);
            }
            ptr[size] = 0;
            return ptr;
        }

        [UnmanagedCallersOnly(EntryPoint = "free_native_string")]
        public static unsafe void FreeNativeString(byte* ptr)
        {
            Marshal.FreeHGlobal((IntPtr)ptr);
        }
    }
}
