using System;
using System.Collections.Generic;

namespace ThreatAnalysis.Contracts
{
    /// <summary>
    /// Сводная аналитика по конкретному сайту для отображения на экране мониторинга.
    /// </summary>
    public class SiteDashboardDto
    {
        public string Url { get; set; } = string.Empty;

        /// <summary>
        /// Приблизительный процент доступности ресурса на основе зафиксированных инцидентов.
        /// </summary>
        public double UptimePercent { get; set; }

        /// <summary>
        /// Среднее время отклика (по зафиксированным событиям), мс.
        /// </summary>
        public long AverageResponseMs { get; set; }

        public int TotalIncidents { get; set; }
        public int HighIncidents { get; set; }
        public int MediumIncidents { get; set; }
        public int LowIncidents { get; set; }

        /// <summary>
        /// Краткое описание конфигурации/защиты (если известно).
        /// В демо‑версии заполняется эвристикой/общими рекомендациями.
        /// </summary>
        public string ProtectionSummary { get; set; } = string.Empty;

        /// <summary>
        /// Обобщённое описание точек входа (порты/протоколы).
        /// </summary>
        public string IngressSummary { get; set; } = string.Empty;

        /// <summary>
        /// Наиболее вероятные векторы атак для данного ресурса.
        /// </summary>
        public List<string> LikelyAttackVectors { get; set; } = new();
    }
}

