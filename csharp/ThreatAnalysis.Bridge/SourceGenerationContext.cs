using System.Text.Json.Serialization;
using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Bridge
{
    [JsonSourceGenerationOptions(WriteIndented = true)]
    [JsonSerializable(typeof(IEnumerable<ThreatEventDto>))]
    [JsonSerializable(typeof(WebsiteStatusDto))]
    [JsonSerializable(typeof(SiteDashboardDto))]
    internal partial class SourceGenerationContext : JsonSerializerContext
    {
    }
}
