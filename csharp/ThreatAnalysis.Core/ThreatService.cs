using System.Collections.Generic;
using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Core
{
    public interface IThreatService
    {
        IEnumerable<ThreatEventDto> GetLatestEvents(int count);
    }

    /// <summary>
    /// Returns recent threat events collected by the monitoring services.
    /// </summary>
    public class ThreatService : IThreatService
    {
        public IEnumerable<ThreatEventDto> GetLatestEvents(int count)
        {
            return ThreatEventStore.GetLatest(count);
        }
    }
}
