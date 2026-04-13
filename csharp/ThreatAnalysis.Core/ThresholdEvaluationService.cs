using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Core;

public interface IThresholdEvaluationService
{
    IReadOnlyList<AlertEvaluationDto> Evaluate(MetricsSnapshotDto snapshot, MonitoringThresholdsDto thresholds, string siteName);
}

public sealed class ThresholdEvaluationService : IThresholdEvaluationService
{
    public IReadOnlyList<AlertEvaluationDto> Evaluate(MetricsSnapshotDto snapshot, MonitoringThresholdsDto thresholds, string siteName)
    {
        var alerts = new List<AlertEvaluationDto>();

        if (snapshot.CpuUsage is double cpu)
        {
            if (cpu >= thresholds.CpuCritical)
            {
                alerts.Add(Build("CPU", cpu, thresholds.CpuCritical, "critical", siteName));
            }
            else if (cpu >= thresholds.CpuWarning)
            {
                alerts.Add(Build("CPU", cpu, thresholds.CpuWarning, "warning", siteName));
            }
        }

        if (snapshot.MemoryUsed is double memoryUsed && snapshot.MemoryTotal is double memoryTotal && memoryTotal > 0)
        {
            var memoryPercent = memoryUsed / memoryTotal * 100;
            if (memoryPercent >= thresholds.MemoryCritical)
            {
                alerts.Add(Build("Memory", memoryPercent, thresholds.MemoryCritical, "critical", siteName));
            }
            else if (memoryPercent >= thresholds.MemoryWarning)
            {
                alerts.Add(Build("Memory", memoryPercent, thresholds.MemoryWarning, "warning", siteName));
            }
        }

        return alerts;
    }

    private static AlertEvaluationDto Build(string metric, double value, double threshold, string severity, string siteName) =>
        new()
        {
            Metric = metric,
            Value = value,
            Threshold = threshold,
            Severity = severity,
            Message = $"{siteName}: {metric} = {value:F1}% (threshold: {threshold:F0}%)"
        };
}
