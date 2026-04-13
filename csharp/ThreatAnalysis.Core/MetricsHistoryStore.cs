using ThreatAnalysis.Contracts;
using System.Text.Json;

namespace ThreatAnalysis.Core;

public interface IMetricsHistoryStore
{
    void Append(Guid siteId, MetricDataPointDto point);
    IReadOnlyList<MetricDataPointDto> GetHistory(Guid siteId, string range);
    MetricAveragesDto GetAverages(Guid siteId, string range);
}

public sealed class MetricsHistoryStore : IMetricsHistoryStore
{
    private static readonly object Sync = new();
    private static readonly Dictionary<Guid, List<MetricDataPointDto>> Store = [];
    private const int MaxPoints = 2000;
    private static readonly string StorePath = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
        "ThreatAnalysis",
        "metrics_history.json"
    );

    public MetricsHistoryStore()
    {
        Load();
    }

    public void Append(Guid siteId, MetricDataPointDto point)
    {
        lock (Sync)
        {
            if (!Store.TryGetValue(siteId, out var points))
            {
                points = [];
                Store[siteId] = points;
            }

            points.Add(point);
            if (points.Count > MaxPoints)
            {
                points.RemoveRange(0, points.Count - MaxPoints);
            }

            SaveLocked();
        }
    }

    public IReadOnlyList<MetricDataPointDto> GetHistory(Guid siteId, string range)
    {
        lock (Sync)
        {
            if (!Store.TryGetValue(siteId, out var points))
            {
                return [];
            }

            var cutoff = DateTime.UtcNow - ParseRange(range);
            return points.Where(p => p.Timestamp >= cutoff).ToList();
        }
    }

    public MetricAveragesDto GetAverages(Guid siteId, string range)
    {
        var data = GetHistory(siteId, range);
        var cpu = data.Where(x => x.Cpu.HasValue).Select(x => x.Cpu!.Value).ToArray();
        var memory = data.Where(x => x.Memory.HasValue).Select(x => x.Memory!.Value).ToArray();
        var netIn = data.Where(x => x.NetworkIn.HasValue).Select(x => x.NetworkIn!.Value).ToArray();
        var netOut = data.Where(x => x.NetworkOut.HasValue).Select(x => x.NetworkOut!.Value).ToArray();
        var load = data.Where(x => x.Load1.HasValue).Select(x => x.Load1!.Value).ToArray();

        return new MetricAveragesDto
        {
            AvgCpu = Avg(cpu),
            AvgMemory = Avg(memory),
            AvgNetworkIn = Avg(netIn),
            AvgNetworkOut = Avg(netOut),
            AvgLoad = Avg(load),
            MaxCpu = cpu.DefaultIfEmpty(0).Max(),
            MaxMemory = memory.DefaultIfEmpty(0).Max(),
            MinCpu = cpu.DefaultIfEmpty(0).Min(),
            MinMemory = memory.DefaultIfEmpty(0).Min()
        };
    }

    private static TimeSpan ParseRange(string range) => range switch
    {
        "hour" => TimeSpan.FromHours(1),
        "week" => TimeSpan.FromDays(7),
        _ => TimeSpan.FromDays(1)
    };

    private static double Avg(double[] values) => values.Length == 0 ? 0 : values.Average();

    private static void SaveLocked()
    {
        var directory = Path.GetDirectoryName(StorePath);
        if (!string.IsNullOrWhiteSpace(directory))
        {
            Directory.CreateDirectory(directory);
        }

        var json = JsonSerializer.Serialize(Store, CoreJsonContext.Default.DictionaryGuidListMetricDataPointDto);
        File.WriteAllText(StorePath, json);
    }

    private static void Load()
    {
        lock (Sync)
        {
            if (!File.Exists(StorePath))
            {
                return;
            }

            var json = File.ReadAllText(StorePath);
            var loaded = JsonSerializer.Deserialize(json, CoreJsonContext.Default.DictionaryGuidListMetricDataPointDto);
            if (loaded is null)
            {
                return;
            }

            Store.Clear();
            foreach (var entry in loaded)
            {
                Store[entry.Key] = entry.Value;
            }
        }
    }
}
