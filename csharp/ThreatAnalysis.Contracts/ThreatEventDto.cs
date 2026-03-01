using System;

namespace ThreatAnalysis.Contracts
{
    public class ThreatEventDto
    {
        public Guid Id { get; set; }
        public DateTime Timestamp { get; set; }
        public string SourceIp { get; set; } = string.Empty;
        public string DestinationIp { get; set; } = string.Empty;
        public string ThreatType { get; set; } = string.Empty;
        public string Severity { get; set; } = string.Empty;
        public string Description { get; set; } = string.Empty;

        /// <summary>
        /// Время отклика, связанное с инцидентом (если применимо), мс.
        /// </summary>
        public long? ResponseTimeMs { get; set; }
    }
}
