using System;
using System.Linq;
using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Core
{
    /// <summary>
    /// Сервис построения сводной аналитики по конкретному сайту на основе ThreatEventStore.
    /// </summary>
    public static class SiteAnalyticsService
    {
        public static SiteDashboardDto GetDashboard(string url)
        {
            if (string.IsNullOrWhiteSpace(url))
            {
                throw new ArgumentException("Url must not be empty", nameof(url));
            }

            var allEvents = ThreatEventStore.GetAll();
            var siteEvents = allEvents.Where(e =>
                    e.SourceIp.Equals(url, StringComparison.OrdinalIgnoreCase))
                .ToList();

            var dashboard = new SiteDashboardDto
            {
                Url = url,
                TotalIncidents = siteEvents.Count,
                HighIncidents = siteEvents.Count(e => string.Equals(e.Severity, "High", StringComparison.OrdinalIgnoreCase) || string.Equals(e.Severity, "Critical", StringComparison.OrdinalIgnoreCase)),
                MediumIncidents = siteEvents.Count(e => string.Equals(e.Severity, "Medium", StringComparison.OrdinalIgnoreCase)),
                LowIncidents = siteEvents.Count(e => string.Equals(e.Severity, "Low", StringComparison.OrdinalIgnoreCase))
            };

            if (siteEvents.Count > 0)
            {
                var responseSamples = siteEvents
                    .Where(e => e.ResponseTimeMs.HasValue)
                    .Select(e => e.ResponseTimeMs!.Value)
                    .ToList();

                if (responseSamples.Count > 0)
                {
                    dashboard.AverageResponseMs = (long)responseSamples.Average();
                }

                // Простейшая оценка "аптайма": доля событий, которые не являются "Недоступностью хоста".
                var downCount = siteEvents.Count(e =>
                    e.ThreatType.Contains("Недоступность", StringComparison.OrdinalIgnoreCase));
                dashboard.UptimePercent = downCount == 0
                    ? 100.0
                    : Math.Max(0, 100.0 * (siteEvents.Count - downCount) / siteEvents.Count);

                // Определяем вероятные векторы атак по типам угроз.
                var types = siteEvents.Select(e => e.ThreatType).Distinct(StringComparer.OrdinalIgnoreCase);
                foreach (var type in types)
                {
                    if (type.Contains("DDoS", StringComparison.OrdinalIgnoreCase))
                    {
                        dashboard.LikelyAttackVectors.Add("DDoS (L7 HTTP/S)");
                    }
                    else if (type.Contains("скан", StringComparison.OrdinalIgnoreCase) ||
                             type.Contains("scan", StringComparison.OrdinalIgnoreCase))
                    {
                        dashboard.LikelyAttackVectors.Add("Сканирование портов");
                    }
                    else if (type.Contains("пик задержки", StringComparison.OrdinalIgnoreCase))
                    {
                        dashboard.LikelyAttackVectors.Add("Атаки на производительность (Slowloris / ресурсное истощение)");
                    }
                }
            }
            else
            {
                dashboard.UptimePercent = 100.0;
            }

            if (!dashboard.LikelyAttackVectors.Any())
            {
                dashboard.LikelyAttackVectors.Add("Нет явных признаков атак по имеющимся данным");
            }

            // В демо‑версии защита и точки входа оцениваются общими фразами.
            dashboard.ProtectionSummary =
                "Данные о конкретной защите (WAF, CDN, IDS/IPS) не собираются напрямую. " +
                "Рекомендуется интеграция с SIEM и сетевыми сенсорами для детальной картины.";

            dashboard.IngressSummary =
                "Типичный профиль входящего трафика: HTTPS (443/TCP). " +
                "Дополнительные открытые порты и сервисы должны контролироваться отдельно (сканирование портов).";

            return dashboard;
        }
    }
}

