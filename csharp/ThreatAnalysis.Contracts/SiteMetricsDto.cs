using System;
using System.Net.Http;
using System.Text.Json;
using System.Text.Json.Serialization;
using System.Threading.Tasks;

namespace ThreatAnalysis.Contracts
{
    public class SiteMetricsDto
    {
        [JsonPropertyName("site")]
        public SiteInfoDto Site { get; set; } = new();
        
        [JsonPropertyName("traffic")]
        public TrafficInfoDto Traffic { get; set; } = new();
        
        [JsonPropertyName("responseCodes")]
        public ResponseCodesDto ResponseCodes { get; set; } = new();
        
        [JsonPropertyName("geo")]
        public Dictionary<string, int> Geo { get; set; } = new();
        
        [JsonPropertyName("methods")]
        public Dictionary<string, int> Methods { get; set; } = new();
        
        [JsonPropertyName("security")]
        public SecurityInfoDto Security { get; set; } = new();
        
        [JsonPropertyName("server")]
        public ServerMetricsDto Server { get; set; } = new();
        
        [JsonPropertyName("uptime")]
        public double Uptime { get; set; }
    }

    public class SiteInfoDto
    {
        [JsonPropertyName("url")]
        public string Url { get; set; } = string.Empty;
        
        [JsonPropertyName("name")]
        public string Name { get; set; } = string.Empty;
        
        [JsonPropertyName("version")]
        public string Version { get; set; } = string.Empty;
    }

    public class TrafficInfoDto
    {
        [JsonPropertyName("totalRequests")]
        public int TotalRequests { get; set; }
        
        [JsonPropertyName("requestsPerMinute")]
        public double RequestsPerMinute { get; set; }
        
        [JsonPropertyName("uniqueIPs")]
        public int UniqueIPs { get; set; }
        
        [JsonPropertyName("avgResponseTime")]
        public int AvgResponseTime { get; set; }
        
        [JsonPropertyName("totalBytes")]
        public long TotalBytes { get; set; }
        
        [JsonPropertyName("bytesPerSecond")]
        public long BytesPerSecond { get; set; }
    }

    public class ResponseCodesDto
    {
        [JsonPropertyName("2xx")]
        public int Success { get; set; }
        
        [JsonPropertyName("3xx")]
        public int Redirect { get; set; }
        
        [JsonPropertyName("4xx")]
        public int ClientError { get; set; }
        
        [JsonPropertyName("5xx")]
        public int ServerError { get; set; }
    }

    public class SecurityInfoDto
    {
        [JsonPropertyName("ddosAttempts")]
        public int DdosAttempts { get; set; }
        
        [JsonPropertyName("failedLogins")]
        public int FailedLogins { get; set; }
        
        [JsonPropertyName("sqlInjectionAttempts")]
        public int SqlInjectionAttempts { get; set; }
        
        [JsonPropertyName("xssAttempts")]
        public int XssAttempts { get; set; }
        
        [JsonPropertyName("pathTraversalAttempts")]
        public int PathTraversalAttempts { get; set; }
        
        [JsonPropertyName("blockedIPs")]
        public BlockedIPDto[] BlockedIPs { get; set; } = Array.Empty<BlockedIPDto>();
    }

    public class BlockedIPDto
    {
        [JsonPropertyName("ip")]
        public string Ip { get; set; } = string.Empty;
        
        [JsonPropertyName("reason")]
        public string Reason { get; set; } = string.Empty;
        
        [JsonPropertyName("timestamp")]
        public string Timestamp { get; set; } = string.Empty;
    }

    public class ServerMetricsDto
    {
        [JsonPropertyName("cpuUsage")]
        public double CpuUsage { get; set; }
        
        [JsonPropertyName("memoryUsage")]
        public double MemoryUsage { get; set; }
        
        [JsonPropertyName("diskIO")]
        public double DiskIO { get; set; }
        
        [JsonPropertyName("networkConnections")]
        public int NetworkConnections { get; set; }
        
        [JsonPropertyName("loadAverage")]
        public double LoadAverage { get; set; }
    }

    public class HealthStatusDto
    {
        [JsonPropertyName("status")]
        public string Status { get; set; } = string.Empty;
        
        [JsonPropertyName("uptime")]
        public double Uptime { get; set; }
        
        [JsonPropertyName("timestamp")]
        public string Timestamp { get; set; } = string.Empty;
    }

    public class ThreatLogDto
    {
        [JsonPropertyName("totalThreats")]
        public int TotalThreats { get; set; }
        
        [JsonPropertyName("recentThreats")]
        public ThreatDetailDto[] RecentThreats { get; set; } = Array.Empty<ThreatDetailDto>();
        
        [JsonPropertyName("ddosAttempts")]
        public int DdosAttempts { get; set; }
    }

    public class ThreatDetailDto
    {
        [JsonPropertyName("timestamp")]
        public string Timestamp { get; set; } = string.Empty;
        
        [JsonPropertyName("ip")]
        public string Ip { get; set; } = string.Empty;
        
        [JsonPropertyName("type")]
        public string Type { get; set; } = string.Empty;
        
        [JsonPropertyName("pattern")]
        public string Pattern { get; set; } = string.Empty;
        
        [JsonPropertyName("path")]
        public string Path { get; set; } = string.Empty;
        
        [JsonPropertyName("severity")]
        public string Severity { get; set; } = string.Empty;
    }
}
