using System;
using System.Net.Http;
using System.Threading.Tasks;
using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Core
{
    public interface ISiteMetricsService
    {
        Task<SiteMetricsDto?> GetMetricsAsync(string metricsUrl);
        Task<HealthStatusDto?> GetHealthAsync(string healthUrl);
        Task<ThreatLogDto?> GetThreatsAsync(string threatsUrl);
    }

    public class SiteMetricsService : ISiteMetricsService
    {
        private readonly HttpClient _httpClient = new();
        public async Task<SiteMetricsDto?> GetMetricsAsync(string metricsUrl)
        {
            try
            {
                var response = await _httpClient.GetAsync(metricsUrl);
                response.EnsureSuccessStatusCode();
                var json = await response.Content.ReadAsStringAsync();
                return System.Text.Json.JsonSerializer.Deserialize(json, CoreJsonContext.Default.SiteMetricsDto);
            }
            catch (Exception ex)
            {
                Console.WriteLine($"Error fetching metrics: {ex.Message}");
                return null;
            }
        }

        public async Task<HealthStatusDto?> GetHealthAsync(string healthUrl)
        {
            try
            {
                var response = await _httpClient.GetAsync(healthUrl);
                response.EnsureSuccessStatusCode();
                var json = await response.Content.ReadAsStringAsync();
                return System.Text.Json.JsonSerializer.Deserialize(json, CoreJsonContext.Default.HealthStatusDto);
            }
            catch (Exception ex)
            {
                Console.WriteLine($"Error fetching health: {ex.Message}");
                return null;
            }
        }

        public async Task<ThreatLogDto?> GetThreatsAsync(string threatsUrl)
        {
            try
            {
                var response = await _httpClient.GetAsync(threatsUrl);
                response.EnsureSuccessStatusCode();
                var json = await response.Content.ReadAsStringAsync();
                return System.Text.Json.JsonSerializer.Deserialize(json, CoreJsonContext.Default.ThreatLogDto);
            }
            catch (Exception ex)
            {
                Console.WriteLine($"Error fetching threats: {ex.Message}");
                return null;
            }
        }
    }
}
