using ThreatAnalysis.Contracts;
using System.Text.Json;

namespace ThreatAnalysis.Core;

public interface IEventLogStore
{
    IReadOnlyList<SiteLogEventDto> GetAll();
    void Append(SiteLogEventDto eventDto);
    void Delete(Guid id);
    void Clear();
    void ClearOlderThan(int days);
}

public sealed class EventLogStore : IEventLogStore
{
    private static readonly object Sync = new();
    private static readonly List<SiteLogEventDto> Events = [];
    private const int MaxEvents = 1000;
    private static readonly string StorePath = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
        "ThreatAnalysis",
        "event_log.json"
    );

    public EventLogStore()
    {
        Load();
    }

    public IReadOnlyList<SiteLogEventDto> GetAll()
    {
        lock (Sync)
        {
            return Events.OrderByDescending(x => x.Timestamp).ToList();
        }
    }

    public void Append(SiteLogEventDto eventDto)
    {
        lock (Sync)
        {
            Events.Add(eventDto);
            if (Events.Count > MaxEvents)
            {
                Events.RemoveRange(0, Events.Count - MaxEvents);
            }

            SaveLocked();
        }
    }

    public void Delete(Guid id)
    {
        lock (Sync)
        {
            Events.RemoveAll(x => x.Id == id);
            SaveLocked();
        }
    }

    public void Clear()
    {
        lock (Sync)
        {
            Events.Clear();
            SaveLocked();
        }
    }

    public void ClearOlderThan(int days)
    {
        var cutoff = DateTime.UtcNow.AddDays(-days);
        lock (Sync)
        {
            Events.RemoveAll(x => x.Timestamp < cutoff);
            SaveLocked();
        }
    }

    private static void SaveLocked()
    {
        var directory = Path.GetDirectoryName(StorePath);
        if (!string.IsNullOrWhiteSpace(directory))
        {
            Directory.CreateDirectory(directory);
        }

        var json = JsonSerializer.Serialize(Events, CoreJsonContext.Default.ListSiteLogEventDto);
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
            var loaded = JsonSerializer.Deserialize(json, CoreJsonContext.Default.ListSiteLogEventDto);
            if (loaded is null)
            {
                return;
            }

            Events.Clear();
            Events.AddRange(loaded);
        }
    }
}
