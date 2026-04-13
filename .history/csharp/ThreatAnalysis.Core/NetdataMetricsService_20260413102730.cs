using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Core;

public interface INetdataMetricsService
{
    Task<MetricsSnapshotDto> GetSnapshotAsync(SiteConfigDto config);
}

public sealed class NetdataMetricsService : INetdataMetricsService
{
    private readonly HttpClient _httpClient;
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

        var cpu = await FetchMetricAsync(baseUrl, "system.cpu", headers);
        snapshot.CpuUsage = SumWithoutTimestamp(cpu);

        var memory = await FetchMetricAsync(baseUrl, "system.ram", headers);
        if (memory is not null)
        {
            snapshot.MemoryUsed = FindByLabel(memory, "used");
            var free = FindByLabel(memory, "free") ?? 0;
            var cached = FindByLabel(memory, "cached") ?? 0;
            var buffers = FindByLabel(memory, "buffers") ?? 0;
            snapshot.MemoryTotal = (snapshot.MemoryUsed ?? 0) + free + cached + buffers;
        }

        var swap = await FetchMetricAsync(baseUrl, "system.swap", headers);
        if (swap is not null)
        {
            snapshot.SwapUsed = FindByLabel(swap, "used");
            var freeSwap = FindByLabel(swap, "free") ?? 0;
            snapshot.SwapTotal = (snapshot.SwapUsed ?? 0) + freeSwap;
        }

        var load = await FetchMetricAsync(baseUrl, "system.load", headers);
        if (load?.Data.LastOrDefault() is { Count: >= 4 } loadLast)
        {
            snapshot.Load1 = loadLast[1];
            snapshot.Load5 = loadLast[2];
            snapshot.Load15 = loadLast[3];
        }

        var net = await FetchMetricAsync(baseUrl, "system.net", headers);
        if (net?.Data.LastOrDefault() is { Count: >= 3 } netLast)
        {
            snapshot.NetworkIn = netLast[1];
            snapshot.NetworkOut = netLast[2];
        }

        var clients = await FetchMetricAsync(baseUrl, "netdata.clients", headers);
        if (clients?.Data.LastOrDefault() is { Count: >= 2 } clientsLast)
        {
            snapshot.ClientsCount = (int)clientsLast[1];
        }

        var requests = await FetchMetricAsync(baseUrl, "netdata.requests", headers);
        if (requests?.Data.LastOrDefault() is { Count: >= 2 } reqLast)
        {
            snapshot.ApiRequests = reqLast[1];
        }

        var tcp = await FetchMetricAsync(baseUrl, "system.tcp", headers);
        snapshot.TcpConnections = (int)(SumWithoutTimestamp(tcp) ?? 0);

        var udp = await FetchMetricAsync(baseUrl, "system.udp", headers);
        snapshot.UdpConnections = (int)(SumWithoutTimestamp(udp) ?? 0);

        var ipv4 = await FetchMetricAsync(baseUrl, "system.ipv4", headers);
        if (ipv4?.Data.LastOrDefault() is { Count: >= 3 } ipv4Last)
        {
            snapshot.Ipv4In = ipv4Last[1];
            snapshot.Ipv4Out = ipv4Last[2];
        }

        var io = await FetchMetricAsync(baseUrl, "system.io", headers);
        if (io?.Data.LastOrDefault() is { Count: >= 3 } ioLast)
        {
            snapshot.DiskRead = ioLast[1];
            snapshot.DiskWrite = ioLast[2];
        }

        var uptime = await FetchMetricAsync(baseUrl, "system.uptime", headers);
        if (uptime?.Data.LastOrDefault() is { Count: >= 2 } uptimeLast)
        {
            snapshot.UptimeSeconds = uptimeLast[1];
        }

        var interrupts = await FetchMetricAsync(baseUrl, "system.interrupts", headers);
        snapshot.Interrupts = SumWithoutTimestamp(interrupts);

        var softirqs = await FetchMetricAsync(baseUrl, "system.softirqs", headers);
        snapshot.Softirqs = SumWithoutTimestamp(softirqs);

        return snapshot;
    }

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
