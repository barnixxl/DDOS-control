using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Data;

public interface IEventLogSqlRepository
{
    IReadOnlyList<SiteLogEventDto> GetAll();
    void Append(SiteLogEventDto eventDto);
    void Delete(Guid id);
    void Clear();
    void ClearOlderThan(int days);
}

public sealed class EventLogSqlRepository : IEventLogSqlRepository
{
    public IReadOnlyList<SiteLogEventDto> GetAll()
    {
        using var connection = SqliteStore.OpenConnection();
        using var command = connection.CreateCommand();
        command.CommandText = """
                              SELECT id, timestamp, title, message, site_id, severity
                              FROM event_log
                              ORDER BY timestamp DESC;
                              """;

        var result = new List<SiteLogEventDto>();
        using var reader = command.ExecuteReader();
        while (reader.Read())
        {
            result.Add(new SiteLogEventDto
            {
                Id = Guid.Parse(reader.GetString(0)),
                Timestamp = DateTime.Parse(reader.GetString(1), null, System.Globalization.DateTimeStyles.RoundtripKind),
                Title = reader.GetString(2),
                Message = reader.GetString(3),
                SiteId = reader.IsDBNull(4) ? null : Guid.Parse(reader.GetString(4)),
                Severity = reader.GetString(5)
            });
        }

        return result;
    }

    public void Append(SiteLogEventDto eventDto)
    {
        using var connection = SqliteStore.OpenConnection();
        using var command = connection.CreateCommand();
        command.CommandText = """
                              INSERT OR REPLACE INTO event_log(id, timestamp, title, message, site_id, severity)
                              VALUES($id, $timestamp, $title, $message, $site_id, $severity);
                              """;
        command.Parameters.AddWithValue("$id", eventDto.Id.ToString());
        command.Parameters.AddWithValue("$timestamp", eventDto.Timestamp.ToString("O"));
        command.Parameters.AddWithValue("$title", eventDto.Title);
        command.Parameters.AddWithValue("$message", eventDto.Message);
        command.Parameters.AddWithValue("$site_id", eventDto.SiteId?.ToString() ?? (object)DBNull.Value);
        command.Parameters.AddWithValue("$severity", eventDto.Severity);
        command.ExecuteNonQuery();
    }

    public void Delete(Guid id)
    {
        using var connection = SqliteStore.OpenConnection();
        using var command = connection.CreateCommand();
        command.CommandText = "DELETE FROM event_log WHERE id = $id;";
        command.Parameters.AddWithValue("$id", id.ToString());
        command.ExecuteNonQuery();
    }

    public void Clear()
    {
        using var connection = SqliteStore.OpenConnection();
        using var command = connection.CreateCommand();
        command.CommandText = "DELETE FROM event_log;";
        command.ExecuteNonQuery();
    }

    public void ClearOlderThan(int days)
    {
        var cutoff = DateTime.UtcNow.AddDays(-days).ToString("O");
        using var connection = SqliteStore.OpenConnection();
        using var command = connection.CreateCommand();
        command.CommandText = "DELETE FROM event_log WHERE timestamp < $cutoff;";
        command.Parameters.AddWithValue("$cutoff", cutoff);
        command.ExecuteNonQuery();
    }
}
