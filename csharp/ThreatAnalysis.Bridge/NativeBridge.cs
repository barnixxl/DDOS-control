using System;
using System.Runtime.InteropServices;
using System.Text.Json;
using System.Text.Json.Serialization.Metadata;
using ThreatAnalysis.Core;
using ThreatAnalysis.Contracts;
using ThreatAnalysis.Data;

namespace ThreatAnalysis.Bridge
{
    public static class NativeBridge
    {
        private static readonly IThreatService _threatService = new ThreatService();
        private static readonly IWebsiteMonitorService _monitorService = new WebsiteMonitorService();
        private static readonly INetdataMetricsService _metricsService = new NetdataMetricsService();
        private static readonly IThresholdEvaluationService _thresholdService = new ThresholdEvaluationService();
        private static readonly IMetricsHistorySqlRepository _historyStore = new MetricsHistorySqlRepository();
        private static readonly IEventLogSqlRepository _eventLogStore = new EventLogSqlRepository();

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
                var status = _monitorService.CheckWebsiteAsync(url).GetAwaiter().GetResult();
                string json = JsonSerializer.Serialize(status, SourceGenerationContext.Default.WebsiteStatusDto);
                return StringToHGlobalAnsi(json);
            }
            catch (Exception ex)
            {
                return Error(ex.Message);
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
            catch (Exception ex)
            {
                return Error(ex.Message);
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
            catch (Exception ex)
            {
                return Error(ex.Message);
            }
        }

        [UnmanagedCallersOnly(EntryPoint = "get_site_metrics_snapshot")]
        public static unsafe byte* GetSiteMetricsSnapshot(byte* siteConfigJsonPtr)
        {
            try
            {
                var siteConfig = ParseJson<SiteConfigDto>(siteConfigJsonPtr, SourceGenerationContext.Default.SiteConfigDto);
                if (siteConfig is null)
                {
                    return Error("Invalid site configuration");
                }

                var snapshot = _metricsService.GetSnapshotAsync(siteConfig).GetAwaiter().GetResult();
                var json = JsonSerializer.Serialize(snapshot, SourceGenerationContext.Default.MetricsSnapshotDto);
                return StringToHGlobalAnsi(json);
            }
            catch (Exception ex)
            {
                return Error(ex.Message);
            }
        }

        [UnmanagedCallersOnly(EntryPoint = "evaluate_thresholds")]
        public static unsafe byte* EvaluateThresholds(byte* snapshotJsonPtr, byte* thresholdsJsonPtr, byte* siteNamePtr)
        {
            try
            {
                var snapshot = ParseJson<MetricsSnapshotDto>(snapshotJsonPtr, SourceGenerationContext.Default.MetricsSnapshotDto);
                var thresholds = ParseJson<MonitoringThresholdsDto>(thresholdsJsonPtr, SourceGenerationContext.Default.MonitoringThresholdsDto);
                var siteName = Marshal.PtrToStringAnsi((IntPtr)siteNamePtr) ?? "Site";
                if (snapshot is null || thresholds is null)
                {
                    return Error("Invalid threshold payload");
                }

                var alerts = _thresholdService.Evaluate(snapshot, thresholds, siteName).ToArray();
                var json = JsonSerializer.Serialize(alerts, SourceGenerationContext.Default.AlertEvaluationDtoArray);
                return StringToHGlobalAnsi(json);
            }
            catch (Exception ex)
            {
                return Error(ex.Message);
            }
        }

        [UnmanagedCallersOnly(EntryPoint = "append_metric_point")]
        public static unsafe byte* AppendMetricPoint(byte* siteIdPtr, byte* snapshotJsonPtr)
        {
            try
            {
                var siteIdRaw = Marshal.PtrToStringAnsi((IntPtr)siteIdPtr);
                if (!Guid.TryParse(siteIdRaw, out var siteId))
                {
                    return Error("Invalid site id");
                }

                var snapshot = ParseJson<MetricsSnapshotDto>(snapshotJsonPtr, SourceGenerationContext.Default.MetricsSnapshotDto);
                if (snapshot is null)
                {
                    return Error("Invalid snapshot");
                }

                var point = new MetricDataPointDto
                {
                    Timestamp = DateTime.UtcNow,
                    Cpu = snapshot.CpuUsage,
                    Memory = snapshot.MemoryUsed.HasValue && snapshot.MemoryTotal.HasValue && snapshot.MemoryTotal.Value > 0
                        ? snapshot.MemoryUsed.Value / snapshot.MemoryTotal.Value * 100
                        : null,
                    NetworkIn = snapshot.NetworkIn,
                    NetworkOut = snapshot.NetworkOut,
                    Load1 = snapshot.Load1,
                    Connections = snapshot.ClientsCount
                };

                _historyStore.Append(siteId, point);
                return StringToHGlobalAnsi("{\"ok\":true}");
            }
            catch (Exception ex)
            {
                return Error(ex.Message);
            }
        }

        [UnmanagedCallersOnly(EntryPoint = "get_metric_history")]
        public static unsafe byte* GetMetricHistory(byte* siteIdPtr, byte* rangePtr)
        {
            try
            {
                var siteIdRaw = Marshal.PtrToStringAnsi((IntPtr)siteIdPtr);
                var range = Marshal.PtrToStringAnsi((IntPtr)rangePtr) ?? "day";
                if (!Guid.TryParse(siteIdRaw, out var siteId))
                {
                    return Error("Invalid site id");
                }

                var history = _historyStore.GetHistory(siteId, range).ToList();
                var json = JsonSerializer.Serialize(history, SourceGenerationContext.Default.ListMetricDataPointDto);
                return StringToHGlobalAnsi(json);
            }
            catch (Exception ex)
            {
                return Error(ex.Message);
            }
        }

        [UnmanagedCallersOnly(EntryPoint = "get_metric_averages")]
        public static unsafe byte* GetMetricAverages(byte* siteIdPtr, byte* rangePtr)
        {
            try
            {
                var siteIdRaw = Marshal.PtrToStringAnsi((IntPtr)siteIdPtr);
                var range = Marshal.PtrToStringAnsi((IntPtr)rangePtr) ?? "day";
                if (!Guid.TryParse(siteIdRaw, out var siteId))
                {
                    return Error("Invalid site id");
                }

                var averages = _historyStore.GetAverages(siteId, range);
                var json = JsonSerializer.Serialize(averages, SourceGenerationContext.Default.MetricAveragesDto);
                return StringToHGlobalAnsi(json);
            }
            catch (Exception ex)
            {
                return Error(ex.Message);
            }
        }

        [UnmanagedCallersOnly(EntryPoint = "validate_site_config")]
        public static unsafe byte* ValidateSiteConfig(byte* siteConfigJsonPtr)
        {
            try
            {
                var siteConfig = ParseJson<SiteConfigDto>(siteConfigJsonPtr, SourceGenerationContext.Default.SiteConfigDto);
                if (siteConfig is null || string.IsNullOrWhiteSpace(siteConfig.ServerIP))
                {
                    var invalid = new ValidationResultDto { IsValid = false, Message = "Invalid configuration" };
                    return StringToHGlobalAnsi(JsonSerializer.Serialize(invalid, SourceGenerationContext.Default.ValidationResultDto));
                }

                var url = siteConfig.UseHTTPS
                    ? $"https://{siteConfig.ServerIP}:{siteConfig.ServerPort}"
                    : $"http://{siteConfig.ServerIP}:{siteConfig.ServerPort}";
                var status = _monitorService.CheckWebsiteAsync(url).GetAwaiter().GetResult();
                var result = new ValidationResultDto
                {
                    IsValid = status.IsUp,
                    Message = status.IsUp ? "Сервер доступен" : $"Сервер недоступен: {status.StatusMessage}"
                };

                return StringToHGlobalAnsi(JsonSerializer.Serialize(result, SourceGenerationContext.Default.ValidationResultDto));
            }
            catch (Exception ex)
            {
                return Error(ex.Message);
            }
        }

        [UnmanagedCallersOnly(EntryPoint = "append_event_log")]
        public static unsafe byte* AppendEventLog(byte* eventJsonPtr)
        {
            try
            {
                var eventDto = ParseJson<SiteLogEventDto>(eventJsonPtr, SourceGenerationContext.Default.SiteLogEventDto);
                if (eventDto is null)
                {
                    return Error("Invalid event payload");
                }

                _eventLogStore.Append(eventDto);
                return StringToHGlobalAnsi("{\"ok\":true}");
            }
            catch (Exception ex)
            {
                return Error(ex.Message);
            }
        }

        [UnmanagedCallersOnly(EntryPoint = "get_event_log")]
        public static unsafe byte* GetEventLog()
        {
            try
            {
                var events = _eventLogStore.GetAll().ToList();
                var json = JsonSerializer.Serialize(events, SourceGenerationContext.Default.ListSiteLogEventDto);
                return StringToHGlobalAnsi(json);
            }
            catch (Exception ex)
            {
                return Error(ex.Message);
            }
        }

        [UnmanagedCallersOnly(EntryPoint = "delete_event_log")]
        public static unsafe byte* DeleteEventLog(byte* eventIdPtr)
        {
            try
            {
                var raw = Marshal.PtrToStringAnsi((IntPtr)eventIdPtr);
                if (!Guid.TryParse(raw, out var id))
                {
                    return Error("Invalid event id");
                }

                _eventLogStore.Delete(id);
                return StringToHGlobalAnsi("{\"ok\":true}");
            }
            catch (Exception ex)
            {
                return Error(ex.Message);
            }
        }

        [UnmanagedCallersOnly(EntryPoint = "clear_event_log")]
        public static unsafe byte* ClearEventLog()
        {
            _eventLogStore.Clear();
            return StringToHGlobalAnsi("{\"ok\":true}");
        }

        [UnmanagedCallersOnly(EntryPoint = "clear_old_event_log")]
        public static unsafe byte* ClearOldEventLog(int days)
        {
            _eventLogStore.ClearOlderThan(days);
            return StringToHGlobalAnsi("{\"ok\":true}");
        }

        private static unsafe T? ParseJson<T>(byte* jsonPtr, JsonTypeInfo<T> typeInfo) where T : class
        {
            var json = Marshal.PtrToStringAnsi((IntPtr)jsonPtr);
            return string.IsNullOrWhiteSpace(json) ? null : JsonSerializer.Deserialize(json, typeInfo);
        }

        private static unsafe byte* Error(string message)
        {
            var payload = $"{{\"error\":\"{EscapeJson(message)}\"}}";
            return StringToHGlobalAnsi(payload);
        }

        private static string EscapeJson(string value) => value.Replace("\\", "\\\\").Replace("\"", "\\\"");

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
