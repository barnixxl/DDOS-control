using ThreatAnalysis.Contracts;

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
        }
    }

    public void Delete(Guid id)
    {
        lock (Sync)
        {
            Events.RemoveAll(x => x.Id == id);
        }
    }

    public void Clear()
    {
        lock (Sync)
        {
            Events.Clear();
        }
    }

    public void ClearOlderThan(int days)
    {
        var cutoff = DateTime.UtcNow.AddDays(-days);
        lock (Sync)
        {
            Events.RemoveAll(x => x.Timestamp < cutoff);
        }
    }
}
