using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Core;

public interface INetdataMetricsService
{
    Task<MetricsSnapshotDto> GetSnapshotAsync(SiteConfigDto config);
}

public sealed class NetdataMetricsService : INetdataMetricsService
{
    private readonly HttpClient _httpClient;
    private static readonly string[] Charts =
    [
        "system.cpu",
        "system.ram",
        "system.swap",
        "system.load",
        "system.net",
        "netdata.clients",
        "netdata.requests",
        "system.tcp",
        "system.udp",
        "system.ipv4",
        "system.io",
        "system.uptime",
        "system.interrupts",
        "system.softirqs"
    ];
    public NetdataMetricsService()
    {
        var handler = new HttpClientHandler
        {
            ServerCertificateCustomValidationCallback = (_, _, _, _) => true
        };
        _httpClient = new HttpClient(handler) { Timeout = TimeSpan.FromSeconds(20) };
    }

    public async Task<MetricsSnapshotDto> GetSnapshotAsync(SiteConfigDto config)
    {
        var baseUrl = BuildApiBaseUrl(config);
        var headers = BuildHeaders(config);
        var snapshot = new MetricsSnapshotDto { SiteName = config.Name };
        var metrics = await FetchAllMetricsAsync(baseUrl, headers);
        var cpu = Get(metrics, "system.cpu");
        snapshot.CpuUsage = SumWithoutTimestamp(cpu);

        var memory = Get(metrics, "system.ram");
        if (memory is not null)
        {
            snapshot.MemoryUsed = FindByLabel(memory, "used");
            var free = FindByLabel(memory, "free") ?? 0;
            var cached = FindByLabel(memory, "cached") ?? 0;
            var buffers = FindByLabel(memory, "buffers") ?? 0;
            snapshot.MemoryTotal = (snapshot.MemoryUsed ?? 0) + free + cached + buffers;
        }

        var swap = Get(metrics, "system.swap");
        if (swap is not null)
        {
            snapshot.SwapUsed = FindByLabel(swap, "used");
            var freeSwap = FindByLabel(swap, "free") ?? 0;
            snapshot.SwapTotal = (snapshot.SwapUsed ?? 0) + freeSwap;
        }

        var load = Get(metrics, "system.load");
        if (load?.Data.LastOrDefault() is { Count: >= 4 } loadLast)
        {
            snapshot.Load1 = loadLast[1];
            snapshot.Load5 = loadLast[2];
            snapshot.Load15 = loadLast[3];
        }

        var net = Get(metrics, "system.net");
        if (net?.Data.LastOrDefault() is { Count: >= 3 } netLast)
        {
            snapshot.NetworkIn = netLast[1];
            snapshot.NetworkOut = netLast[2];
        }

        var clients = Get(metrics, "netdata.clients");
        if (clients?.Data.LastOrDefault() is { Count: >= 2 } clientsLast)
        {
            snapshot.ClientsCount = (int)clientsLast[1];
        }

        var requests = Get(metrics, "netdata.requests");
        if (requests?.Data.LastOrDefault() is { Count: >= 2 } reqLast)
        {
            snapshot.ApiRequests = reqLast[1];
        }

        var tcp = Get(metrics, "system.tcp");
        snapshot.TcpConnections = (int)(SumWithoutTimestamp(tcp) ?? 0);

        var udp = Get(metrics, "system.udp");
        snapshot.UdpConnections = (int)(SumWithoutTimestamp(udp) ?? 0);

        var ipv4 = Get(metrics, "system.ipv4");
        if (ipv4?.Data.LastOrDefault() is { Count: >= 3 } ipv4Last)
        {
            snapshot.Ipv4In = ipv4Last[1];
            snapshot.Ipv4Out = ipv4Last[2];
        }

        var io = Get(metrics, "system.io");
        if (io?.Data.LastOrDefault() is { Count: >= 3 } ioLast)
        {
            snapshot.DiskRead = ioLast[1];
            snapshot.DiskWrite = ioLast[2];
        }

        var uptime = Get(metrics, "system.uptime");
        if (uptime?.Data.LastOrDefault() is { Count: >= 2 } uptimeLast)
        {
            snapshot.UptimeSeconds = uptimeLast[1];
        }

        var interrupts = Get(metrics, "system.interrupts");
        snapshot.Interrupts = SumWithoutTimestamp(interrupts);

        var softirqs = Get(metrics, "system.softirqs");
        snapshot.Softirqs = SumWithoutTimestamp(softirqs);

        return snapshot;
    }

    private async Task<Dictionary<string, NetdataDataPointPayload?>> FetchAllMetricsAsync(string baseUrl, Dictionary<string, string> headers)
    {
        var tasks = Charts.ToDictionary(
            chart => chart,
            chart => FetchMetricAsync(baseUrl, chart, headers)
        );

        await Task.WhenAll(tasks.Values);

        return tasks.ToDictionary(kvp => kvp.Key, kvp => kvp.Value.Result);
    }

    private static NetdataDataPointPayload? Get(Dictionary<string, NetdataDataPointPayload?> metrics, string key) =>
        metrics.TryGetValue(key, out var value) ? value : null;

    private static string BuildApiBaseUrl(SiteConfigDto config)
    {
        var scheme = config.UseHTTPS ? "https" : "http";
        var defaultPort = config.UseHTTPS ? 443 : 80;
        var port = config.ApiPort > 0 ? config.ApiPort : (config.ServerPort > 0 ? config.ServerPort : defaultPort);
        var includePort = (config.UseHTTPS && port != 443) || (!config.UseHTTPS && port != 80);
        var path = config.ApiPath?.Trim() ?? string.Empty;
        if (!string.IsNullOrEmpty(path) && !path.StartsWith('/'))
        {
            path = "/" + path;
        }

        return includePort
            ? $"{scheme}://{config.ServerIP}:{port}{path}"
            : $"{scheme}://{config.ServerIP}{path}";
    }

    private static Dictionary<string, string> BuildHeaders(SiteConfigDto config)
    {
        var headers = new Dictionary<string, string>();
        if (!string.IsNullOrWhiteSpace(config.ApiKey))
        {
            headers["Authorization"] = $"Bearer {config.ApiKey}";
        }

        return headers;
    }

    private async Task<NetdataDataPointPayload?> FetchMetricAsync(string baseUrl, string chart, Dictionary<string, string> headers)
    {
        var endpoint = $"{baseUrl}/api/v1/data?chart={chart}&format=json&points=1";
        var request = new HttpRequestMessage(HttpMethod.Get, endpoint);
        foreach (var header in headers)
        {
            request.Headers.TryAddWithoutValidation(header.Key, header.Value);
        }

        try
        {
            var response = await _httpClient.SendAsync(request);
            response.EnsureSuccessStatusCode();
            var json = await response.Content.ReadAsStringAsync();
            return System.Text.Json.JsonSerializer.Deserialize(json, CoreJsonContext.Default.NetdataDataPointPayload);
        }
        catch
        {
            return null;
        }
    }

    private static double? SumWithoutTimestamp(NetdataDataPointPayload? point)
    {
        var last = point?.Data.LastOrDefault();
        if (last is null || last.Count <= 1)
        {
            return null;
        }

        return last.Skip(1).Sum();
    }

    private static double? FindByLabel(NetdataDataPointPayload point, string label)
    {
        var index = point.Labels.FindIndex(x => string.Equals(x, label, StringComparison.OrdinalIgnoreCase));
        var last = point.Data.LastOrDefault();
        if (index < 0 || last is null || index >= last.Count)
        {
            return null;
        }

        return last[index];
    }

}
