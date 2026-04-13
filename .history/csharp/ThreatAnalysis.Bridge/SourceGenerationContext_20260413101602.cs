using System.Text.Json.Serialization;
using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Bridge
{
    [JsonSourceGenerationOptions(WriteIndented = true)]
    [JsonSerializable(typeof(IEnumerable<ThreatEventDto>))]
    [JsonSerializable(typeof(WebsiteStatusDto))]
    [JsonSerializable(typeof(SiteDashboardDto))]
[JsonSerializable(typeof(SiteConfigDto))]
[JsonSerializable(typeof(MonitoringThresholdsDto))]
[JsonSerializable(typeof(MetricsSnapshotDto))]
[JsonSerializable(typeof(AlertEvaluationDto[]))]
[JsonSerializable(typeof(MetricDataPointDto))]
[JsonSerializable(typeof(List<MetricDataPointDto>))]
[JsonSerializable(typeof(MetricAveragesDto))]
[JsonSerializable(typeof(SiteLogEventDto))]
[JsonSerializable(typeof(List<SiteLogEventDto>))]
[JsonSerializable(typeof(ValidationResultDto))]
    internal partial class SourceGenerationContext : JsonSerializerContext
    {
    }
}
