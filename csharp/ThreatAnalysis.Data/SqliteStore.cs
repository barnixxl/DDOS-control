using Microsoft.Data.Sqlite;

namespace ThreatAnalysis.Data;

internal static class SqliteStore
{
    private static readonly string DbPath = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
        "ThreatAnalysis",
        "threat_analysis.db"
    );

    private static readonly string ConnectionString = $"Data Source={DbPath}";
    private static bool _initialized;
    private static readonly object Sync = new();

    public static SqliteConnection OpenConnection()
    {
        EnsureInitialized();
        var connection = new SqliteConnection(ConnectionString);
        connection.Open();
        return connection;
    }

    private static void EnsureInitialized()
    {
        lock (Sync)
        {
            if (_initialized)
            {
                return;
            }

            var directory = Path.GetDirectoryName(DbPath);
            if (!string.IsNullOrWhiteSpace(directory))
            {
                Directory.CreateDirectory(directory);
            }

            using var connection = new SqliteConnection(ConnectionString);
            connection.Open();

            using var createHistory = connection.CreateCommand();
            createHistory.CommandText = """
                                        CREATE TABLE IF NOT EXISTS metric_history (
                                            id INTEGER PRIMARY KEY AUTOINCREMENT,
                                            site_id TEXT NOT NULL,
                                            timestamp TEXT NOT NULL,
                                            cpu REAL NULL,
                                            memory REAL NULL,
                                            network_in REAL NULL,
                                            network_out REAL NULL,
                                            load1 REAL NULL,
                                            connections INTEGER NULL
                                        );
                                        CREATE INDEX IF NOT EXISTS idx_metric_history_site_time ON metric_history(site_id, timestamp);
                                        """;
            createHistory.ExecuteNonQuery();

            using var createEvents = connection.CreateCommand();
            createEvents.CommandText = """
                                       CREATE TABLE IF NOT EXISTS event_log (
                                           id TEXT PRIMARY KEY,
                                           timestamp TEXT NOT NULL,
                                           title TEXT NOT NULL,
                                           message TEXT NOT NULL,
                                           site_id TEXT NULL,
                                           severity TEXT NOT NULL
                                       );
                                       CREATE INDEX IF NOT EXISTS idx_event_log_timestamp ON event_log(timestamp);
                                       """;
            createEvents.ExecuteNonQuery();

            _initialized = true;
        }
    }
}
