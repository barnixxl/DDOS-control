using System;
using System.Collections.Generic;
using System.Linq;
using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Core
{
    /// <summary>
    /// Simple in-memory store for recent threat events.
    /// In a full implementation this can be backed by a database (SQLite/PostgreSQL) via EF Core.
    /// </summary>
    internal static class ThreatEventStore
    {
        private static readonly List<ThreatEventDto> _events = new();
        private static readonly object _lock = new();
        private const int MaxEvents = 1000;

        public static void Add(ThreatEventDto threatEvent)
        {
            if (threatEvent == null) throw new ArgumentNullException(nameof(threatEvent));

            lock (_lock)
            {
                _events.Add(threatEvent);
                if (_events.Count > MaxEvents)
                {
                    var removeCount = _events.Count - MaxEvents;
                    _events.RemoveRange(0, removeCount);
                }
            }
        }

        public static IReadOnlyList<ThreatEventDto> GetLatest(int count)
        {
            if (count <= 0) return Array.Empty<ThreatEventDto>();

            lock (_lock)
            {
                int take = Math.Min(count, _events.Count);
                // Take last N events in chronological order
                return _events.Skip(Math.Max(0, _events.Count - take)).ToArray();
            }
        }

        /// <summary>
        /// Возвращает снимок всех накопленных событий.
        /// </summary>
        public static IReadOnlyList<ThreatEventDto> GetAll()
        {
            lock (_lock)
            {
                return _events.ToArray();
            }
        }
    }
}

