using Microsoft.Data.Sqlite;
using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Data;

public interface IMetricsHistorySqlRepository
{
    void Append(Guid siteId, MetricDataPointDto point);
    IReadOnlyList<MetricDataPointDto> GetHistory(Guid siteId, string range);
    MetricAveragesDto GetAverages(Guid siteId, string range);
}

public sealed class MetricsHistorySqlRepository : IMetricsHistorySqlRepository
{
    public void Append(Guid siteId, MetricDataPointDto point)
    {
        using var connection = SqliteStore.OpenConnection();
        using var command = connection.CreateCommand();
        command.CommandText = """
                              INSERT INTO metric_history(site_id, timestamp, cpu, memory, network_in, network_out, load1, connections)
                              VALUES($site_id, $timestamp, $cpu, $memory, $network_in, $network_out, $load1, $connections);
                              """;
        command.Parameters.AddWithValue("$site_id", siteId.ToString());
        command.Parameters.AddWithValue("$timestamp", point.Timestamp.ToString("O"));
        command.Parameters.AddWithValue("$cpu", (object?)point.Cpu ?? DBNull.Value);
        command.Parameters.AddWithValue("$memory", (object?)point.Memory ?? DBNull.Value);
        command.Parameters.AddWithValue("$network_in", (object?)point.NetworkIn ?? DBNull.Value);
        command.Parameters.AddWithValue("$network_out", (object?)point.NetworkOut ?? DBNull.Value);
        command.Parameters.AddWithValue("$load1", (object?)point.Load1 ?? DBNull.Value);
        command.Parameters.AddWithValue("$connections", (object?)point.Connections ?? DBNull.Value);
        command.ExecuteNonQuery();

        using var trim = connection.CreateCommand();
        trim.CommandText = """
                           DELETE FROM metric_history
                           WHERE id NOT IN (
                               SELECT id FROM metric_history
                               WHERE site_id = $site_id
                               ORDER BY timestamp DESC
                               LIMIT 5000
                           ) AND site_id = $site_id;
                           """;
        trim.Parameters.AddWithValue("$site_id", siteId.ToString());
        trim.ExecuteNonQuery();
    }

    public IReadOnlyList<MetricDataPointDto> GetHistory(Guid siteId, string range)
    {
        var cutoff = DateTime.UtcNow - ParseRange(range);
        using var connection = SqliteStore.OpenConnection();
        using var command = connection.CreateCommand();
        command.CommandText = """
                              SELECT timestamp, cpu, memory, network_in, network_out, load1, connections
                              FROM metric_history
                              WHERE site_id = $site_id AND timestamp >= $cutoff
                              ORDER BY timestamp ASC;
                              """;
        command.Parameters.AddWithValue("$site_id", siteId.ToString());
        command.Parameters.AddWithValue("$cutoff", cutoff.ToString("O"));

        var result = new List<MetricDataPointDto>();
        using var reader = command.ExecuteReader();
        while (reader.Read())
        {
            result.Add(new MetricDataPointDto
            {
                Timestamp = DateTime.Parse(reader.GetString(0), null, System.Globalization.DateTimeStyles.RoundtripKind),
                Cpu = reader.IsDBNull(1) ? null : reader.GetDouble(1),
                Memory = reader.IsDBNull(2) ? null : reader.GetDouble(2),
                NetworkIn = reader.IsDBNull(3) ? null : reader.GetDouble(3),
                NetworkOut = reader.IsDBNull(4) ? null : reader.GetDouble(4),
                Load1 = reader.IsDBNull(5) ? null : reader.GetDouble(5),
                Connections = reader.IsDBNull(6) ? null : reader.GetInt32(6)
            });
        }

        return result;
    }

    public MetricAveragesDto GetAverages(Guid siteId, string range)
    {
        var history = GetHistory(siteId, range);
        var cpu = history.Where(x => x.Cpu.HasValue).Select(x => x.Cpu!.Value).ToArray();
        var memory = history.Where(x => x.Memory.HasValue).Select(x => x.Memory!.Value).ToArray();
        var netIn = history.Where(x => x.NetworkIn.HasValue).Select(x => x.NetworkIn!.Value).ToArray();
        var netOut = history.Where(x => x.NetworkOut.HasValue).Select(x => x.NetworkOut!.Value).ToArray();
        var load = history.Where(x => x.Load1.HasValue).Select(x => x.Load1!.Value).ToArray();

        return new MetricAveragesDto
        {
            AvgCpu = Average(cpu),
            AvgMemory = Average(memory),
            AvgNetworkIn = Average(netIn),
            AvgNetworkOut = Average(netOut),
            AvgLoad = Average(load),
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

    private static double Average(double[] values) => values.Length == 0 ? 0 : values.Average();
}
