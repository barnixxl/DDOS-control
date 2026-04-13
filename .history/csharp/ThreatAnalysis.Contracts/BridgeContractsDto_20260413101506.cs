using System.Text.Json.Serialization;

namespace ThreatAnalysis.Contracts;

public sealed class SiteConfigDto
{
    [JsonPropertyName("id")]
    public Guid Id { get; set; }

    [JsonPropertyName("name")]
    public string Name { get; set; } = string.Empty;

    [JsonPropertyName("serverIP")]
    public string ServerIP { get; set; } = string.Empty;

    [JsonPropertyName("serverPort")]
    public int ServerPort { get; set; }

    [JsonPropertyName("useHTTPS")]
    public bool UseHTTPS { get; set; }

    [JsonPropertyName("apiPort")]
    public int ApiPort { get; set; }

    [JsonPropertyName("apiPath")]
    public string ApiPath { get; set; } = string.Empty;

    [JsonPropertyName("apiKey")]
    public string ApiKey { get; set; } = string.Empty;
}

public sealed class MonitoringThresholdsDto
{
    [JsonPropertyName("cpuWarning")]
    public int CpuWarning { get; set; }

    [JsonPropertyName("cpuCritical")]
    public int CpuCritical { get; set; }

    [JsonPropertyName("memoryWarning")]
    public int MemoryWarning { get; set; }

    [JsonPropertyName("memoryCritical")]
    public int MemoryCritical { get; set; }
}

public sealed class AlertEvaluationDto
{
    [JsonPropertyName("metric")]
    public string Metric { get; set; } = string.Empty;

    [JsonPropertyName("value")]
    public double Value { get; set; }

    [JsonPropertyName("threshold")]
    public double Threshold { get; set; }

    [JsonPropertyName("severity")]
    public string Severity { get; set; } = "info";

    [JsonPropertyName("message")]
    public string Message { get; set; } = string.Empty;
}

public sealed class MetricsSnapshotDto
{
    [JsonPropertyName("siteName")]
    public string SiteName { get; set; } = string.Empty;

    [JsonPropertyName("cpuUsage")]
    public double? CpuUsage { get; set; }

    [JsonPropertyName("memoryUsed")]
    public double? MemoryUsed { get; set; }

    [JsonPropertyName("memoryTotal")]
    public double? MemoryTotal { get; set; }

    [JsonPropertyName("swapUsed")]
    public double? SwapUsed { get; set; }

    [JsonPropertyName("swapTotal")]
    public double? SwapTotal { get; set; }

    [JsonPropertyName("load1")]
    public double? Load1 { get; set; }

    [JsonPropertyName("load5")]
    public double? Load5 { get; set; }

    [JsonPropertyName("load15")]
    public double? Load15 { get; set; }

    [JsonPropertyName("networkIn")]
    public double? NetworkIn { get; set; }

    [JsonPropertyName("networkOut")]
    public double? NetworkOut { get; set; }

    [JsonPropertyName("clientsCount")]
    public int? ClientsCount { get; set; }

    [JsonPropertyName("apiRequests")]
    public double? ApiRequests { get; set; }

    [JsonPropertyName("tcpConnections")]
    public int? TcpConnections { get; set; }

    [JsonPropertyName("udpConnections")]
    public int? UdpConnections { get; set; }

    [JsonPropertyName("ipv4In")]
    public double? Ipv4In { get; set; }

    [JsonPropertyName("ipv4Out")]
    public double? Ipv4Out { get; set; }

    [JsonPropertyName("diskRead")]
    public double? DiskRead { get; set; }

    [JsonPropertyName("diskWrite")]
    public double? DiskWrite { get; set; }

    [JsonPropertyName("uptimeSeconds")]
    public double? UptimeSeconds { get; set; }

    [JsonPropertyName("interrupts")]
    public double? Interrupts { get; set; }

    [JsonPropertyName("softirqs")]
    public double? Softirqs { get; set; }
}

public sealed class MetricDataPointDto
{
    [JsonPropertyName("timestamp")]
    public DateTime Timestamp { get; set; }

    [JsonPropertyName("cpu")]
    public double? Cpu { get; set; }

    [JsonPropertyName("memory")]
    public double? Memory { get; set; }

    [JsonPropertyName("networkIn")]
    public double? NetworkIn { get; set; }

    [JsonPropertyName("networkOut")]
    public double? NetworkOut { get; set; }

    [JsonPropertyName("load1")]
    public double? Load1 { get; set; }

    [JsonPropertyName("connections")]
    public int? Connections { get; set; }
}

public sealed class MetricAveragesDto
{
    [JsonPropertyName("avgCpu")]
    public double AvgCpu { get; set; }

    [JsonPropertyName("avgMemory")]
    public double AvgMemory { get; set; }

    [JsonPropertyName("avgNetworkIn")]
    public double AvgNetworkIn { get; set; }

    [JsonPropertyName("avgNetworkOut")]
    public double AvgNetworkOut { get; set; }

    [JsonPropertyName("avgLoad")]
    public double AvgLoad { get; set; }

    [JsonPropertyName("maxCpu")]
    public double MaxCpu { get; set; }

    [JsonPropertyName("maxMemory")]
    public double MaxMemory { get; set; }

    [JsonPropertyName("minCpu")]
    public double MinCpu { get; set; }

    [JsonPropertyName("minMemory")]
    public double MinMemory { get; set; }
}

public sealed class SiteLogEventDto
{
    [JsonPropertyName("id")]
    public Guid Id { get; set; }

    [JsonPropertyName("timestamp")]
    public DateTime Timestamp { get; set; }

    [JsonPropertyName("title")]
    public string Title { get; set; } = string.Empty;

    [JsonPropertyName("message")]
    public string Message { get; set; } = string.Empty;

    [JsonPropertyName("siteId")]
    public Guid? SiteId { get; set; }

    [JsonPropertyName("severity")]
    public string Severity { get; set; } = "info";
}

public sealed class ValidationResultDto
{
    [JsonPropertyName("isValid")]
    public bool IsValid { get; set; }

    [JsonPropertyName("message")]
    public string Message { get; set; } = string.Empty;
}
