using System;
using System.Net.Http;
using System.Net;
using System.Diagnostics;
using System.Threading.Tasks;
using ThreatAnalysis.Contracts;

namespace ThreatAnalysis.Core
{
    public interface IWebsiteMonitorService
    {
        Task<WebsiteStatusDto> CheckWebsiteAsync(string url);
    }

    public class WebsiteMonitorService : IWebsiteMonitorService
    {
        private readonly HttpClient _httpClient;

        public WebsiteMonitorService()
        {
            var handler = new HttpClientHandler
            {
                ServerCertificateCustomValidationCallback = (message, cert, chain, errors) => true
            };
            _httpClient = new HttpClient(handler)
            {
                Timeout = TimeSpan.FromSeconds(10)
            };
        }

        public async Task<WebsiteStatusDto> CheckWebsiteAsync(string url)
        {
            var status = new WebsiteStatusDto
            {
                Url = url,
                LastChecked = DateTime.Now
            };

            var sw = Stopwatch.StartNew();
            try
            {
                var response = await _httpClient.GetAsync(url);
                sw.Stop();
                
                status.IsUp = response.IsSuccessStatusCode;
                status.ResponseTimeMs = sw.ElapsedMilliseconds;
                status.StatusMessage = response.ReasonPhrase ?? "OK";

                ClassifyThreat(status);
            }
            catch (Exception ex)
            {
                sw.Stop();
                status.IsUp = false;
                status.StatusMessage = ex.Message;
                status.ThreatScore = 1.0; // Высокий уровень проблемы доступности
                status.Recommendation = "Хост недоступен. Проверьте DNS-настройки, SSL/TLS и правила файрвола. " +
                                        "Если простой неожиданный — эскалируйте инцидент команде инфраструктуры.";

                // Record incident as a high-severity availability issue.
                AddThreatEvent(
                    url,
                    "Недоступность хоста",
                    "High",
                    $"Хост {url} не отвечает. Ошибка: {ex.Message}",
                    null
                );
            }

            return status;
        }

        private static void ClassifyThreat(WebsiteStatusDto status)
        {
            // Базовый движок классификации угроз по задержке и доступности ресурса.
            if (!status.IsUp)
            {
                // Already handled in the catch block.
                return;
            }

            if (status.ResponseTimeMs >= 8000)
            {
                status.ThreatScore = 0.9;
                status.Recommendation =
                    "Обнаружена очень высокая задержка. Возможна DDoS-атака или серьёзная перегрузка сервера. " +
                    "Проверьте входящий трафик, включите rate limiting/WAF и при необходимости заблокируйте подозрительные диапазоны IP-адресов.";

                AddThreatEvent(
                    status.Url,
                    "Подозрение на DDoS",
                    "High",
                    $"Время отклика {status.ResponseTimeMs} мс может указывать на DDoS-атаку или серьёзную перегрузку ресурса {status.Url}.",
                    status.ResponseTimeMs
                );
            }
            else if (status.ResponseTimeMs >= 3000)
            {
                status.ThreatScore = 0.6;
                status.Recommendation =
                    "Зафиксирована повышенная задержка. Возможны DDoS-трафик или сетевые проблемы. " +
                    "Проверьте метрики файрвола/CDN на всплески с отдельных IP-адресов или подсетей.";

                AddThreatEvent(
                    status.Url,
                    "Медленный отклик",
                    "Medium",
                    $"Повышенное время отклика {status.ResponseTimeMs} мс зафиксировано для {status.Url}. Рекомендуется наблюдение на предмет аномалий.",
                    status.ResponseTimeMs
                );
            }
            else if (status.ResponseTimeMs >= 1500)
            {
                status.ThreatScore = 0.3;
                status.Recommendation =
                    "Небольшой рост задержки. Продолжайте мониторинг, но немедленных действий не требуется.";

                AddThreatEvent(
                    status.Url,
                    "Пик задержки",
                    "Low",
                    $"Незначительный пик задержки ({status.ResponseTimeMs} мс) для {status.Url}.",
                    status.ResponseTimeMs
                );
            }
            else
            {
                status.ThreatScore = 0.0;
                status.Recommendation =
                    "Аномалий не обнаружено. Время отклика находится в нормальном диапазоне.";
            }
        }

        private static void AddThreatEvent(string url, string threatType, string severity, string description, long? responseTimeMs)
        {
            var evt = new ThreatEventDto
            {
                Id = Guid.NewGuid(),
                Timestamp = DateTime.Now,
                // On iOS we don't see raw IPs easily; use URL as logical source and device as destination.
                SourceIp = url,
                DestinationIp = "device",
                ThreatType = threatType,
                Severity = severity,
                Description = description,
                ResponseTimeMs = responseTimeMs
            };

            ThreatEventStore.Add(evt);
        }
    }
}
