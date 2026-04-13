using System.Text.Json.Serialization;
using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Core;

[JsonSourceGenerationOptions(PropertyNameCaseInsensitive = true)]
[JsonSerializable(typeof(SiteMetricsDto))]
[JsonSerializable(typeof(HealthStatusDto))]
[JsonSerializable(typeof(ThreatLogDto))]
[JsonSerializable(typeof(NetdataDataPointPayload))]
[JsonSerializable(typeof(List<SiteLogEventDto>))]
[JsonSerializable(typeof(Dictionary<Guid, List<MetricDataPointDto>>))]
internal partial class CoreJsonContext : JsonSerializerContext
{
}

internal sealed class NetdataDataPointPayload
{
    public List<string> Labels { get; set; } = [];
    public List<List<double>> Data { get; set; } = [];
}
