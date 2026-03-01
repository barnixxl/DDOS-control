using System;

namespace ThreatAnalysis.Contracts
{
    public class WebsiteStatusDto
    {
        public string Url { get; set; } = string.Empty;
        public bool IsUp { get; set; }
        public long ResponseTimeMs { get; set; }
        public DateTime LastChecked { get; set; }
        public string StatusMessage { get; set; } = string.Empty;
        public double ThreatScore { get; set; } // 0.0 to 1.0

        /// <summary>
        /// Human-readable recommendation describing what security action to take.
        /// For example: "Consider blocking suspicious IPs at the firewall".
        /// </summary>
        public string Recommendation { get; set; } = string.Empty;
    }
}
