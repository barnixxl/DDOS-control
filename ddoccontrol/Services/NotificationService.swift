import Foundation
import UserNotifications
import SwiftUI
import Combine

@available(iOS 15.0, *)
class NotificationService: ObservableObject {
    static let shared = NotificationService()
    
    @Published var isAuthorized = false
    
    private init() {
        checkAuthorization()
    }
    
    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            DispatchQueue.main.async {
                self.isAuthorized = granted
                if granted {
                    self.configureNotificationCategories()
                }
            }
        }
    }
    
    private func checkAuthorization() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }
    
    private func configureNotificationCategories() {
        let viewAction = UNNotificationAction(
            identifier: "VIEW_ACTION",
            title: "Просмотреть",
            options: .foreground
        )
        
        let criticalCategory = UNNotificationCategory(
            identifier: "CRITICAL_ALERT",
            actions: [viewAction],
            intentIdentifiers: [],
            options: .customDismissAction
        )
        
        UNUserNotificationCenter.current().setNotificationCategories([criticalCategory])
    }
    
    func sendNotification(
        title: String,
        body: String,
        siteId: UUID? = nil,
        severity: NotificationSeverity = .warning
    ) {
        guard isAuthorized else { return }
        
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = severity == .critical ? .default : .default
        content.badge = 1
        
        if severity == .critical {
            content.categoryIdentifier = "CRITICAL_ALERT"
        }
        
        // Add user info
        var userInfo: [String: Any] = ["severity": severity.rawValue]
        if let siteId = siteId {
            userInfo["siteId"] = siteId.uuidString
        }
        content.userInfo = userInfo
        
        // Immediate notification
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        
        UNUserNotificationCenter.current().add(request)
        
        // Log event
        EventLogService.shared.addEvent(
            title: title,
            message: body,
            siteId: siteId,
            severity: severity
        )
    }
    
    func scheduleThresholdNotification(
        site: SiteConfiguration,
        metric: String,
        value: Double,
        threshold: Double,
        severity: NotificationSeverity
    ) {
        let title = severity == .critical ? "🚨 Критическое значение!" : "⚠️ Превышен порог"
        let body = "\(site.name): \(metric) = \(String(format: "%.1f", value))% (порог: \(Int(threshold))%)"
        
        sendNotification(
            title: title,
            body: body,
            siteId: site.id,
            severity: severity
        )
    }
}

enum NotificationSeverity: String, CaseIterable, Codable {
    case info = "info"
    case warning = "warning"
    case critical = "critical"
    
    var color: Color {
        switch self {
        case .info: return .blue
        case .warning: return .orange
        case .critical: return .red
        }
    }
    
    var icon: String {
        switch self {
        case .info: return "info.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .critical: return "xmark.octagon.fill"
        }
    }
    
    var description: String {
        switch self {
        case .info: return "Информация"
        case .warning: return "Предупреждение"
        case .critical: return "Критически"
        }
    }
}

// MARK: - Event Log Service

@available(iOS 15.0, *)
class EventLogService: ObservableObject {
    static let shared = EventLogService()
    
    @Published var events: [LogEvent] = []
    
    private let eventsKey = "event_logs"
    
    private init() {
        loadEvents()
    }
    
    func addEvent(
        title: String,
        message: String,
        siteId: UUID? = nil,
        severity: NotificationSeverity = .info
    ) {
        let event = LogEvent(
            id: UUID(),
            timestamp: Date(),
            title: title,
            message: message,
            siteId: siteId,
            severity: severity
        )
        
        events.insert(event, at: 0)
        
        // Keep only last 1000 events
        if events.count > 1000 {
            events = Array(events.prefix(1000))
        }
        
        saveEvents()
    }
    
    func getEvents(
        for siteId: UUID? = nil,
        severity: NotificationSeverity? = nil,
        startDate: Date? = nil,
        endDate: Date? = nil
    ) -> [LogEvent] {
        events.filter { event in
            var match = true
            
            if let siteId = siteId {
                match = match && event.siteId == siteId
            }
            
            if let severity = severity {
                match = match && event.severity == severity
            }
            
            if let startDate = startDate {
                match = match && event.timestamp >= startDate
            }
            
            if let endDate = endDate {
                match = match && event.timestamp <= endDate
            }
            
            return match
        }
    }
    
    func clearOldEvents(olderThan days: Int) {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        events.removeAll { $0.timestamp < cutoffDate }
        saveEvents()
    }
    
    func saveEvents() {
        if let encoded = try? JSONEncoder().encode(events) {
            UserDefaults.standard.set(encoded, forKey: eventsKey)
        }
    }
    
    private func loadEvents() {
        guard let data = UserDefaults.standard.data(forKey: eventsKey),
              let decoded = try? JSONDecoder().decode([LogEvent].self, from: data) else {
            return
        }
        events = decoded
    }
}

struct LogEvent: Codable, Identifiable {
    let id: UUID
    let timestamp: Date
    let title: String
    let message: String
    let siteId: UUID?
    let severity: NotificationSeverity
}

// MARK: - Metrics History Service

@available(iOS 15.0, *)
class MetricsHistoryService: ObservableObject {
    static let shared = MetricsHistoryService()
    
    @Published var history: [SiteMetricsHistory] = []
    
    private let historyKey = "metrics_history"
    private let maxDataPoints = 288 // 24 hours with 5-minute intervals
    
    private init() {
        loadHistory()
    }
    
    func addMetric(
        siteId: UUID,
        cpu: Double?,
        memory: Double?,
        networkIn: Double?,
        networkOut: Double?,
        load1: Double?,
        connections: Int?
    ) {
        let point = MetricDataPoint(
            timestamp: Date(),
            cpu: cpu,
            memory: memory,
            networkIn: networkIn,
            networkOut: networkOut,
            load1: load1,
            connections: connections
        )
        
        if let index = history.firstIndex(where: { $0.siteId == siteId }) {
            history[index].dataPoints.append(point)
            
            // Keep only last N data points
            if history[index].dataPoints.count > maxDataPoints {
                history[index].dataPoints.removeFirst(
                    history[index].dataPoints.count - maxDataPoints
                )
            }
        } else {
            let newHistory = SiteMetricsHistory(
                siteId: siteId,
                dataPoints: [point]
            )
            history.append(newHistory)
        }
        
        saveHistory()
    }
    
    func getHistory(for siteId: UUID, timeRange: TimeRange = .day) -> [MetricDataPoint] {
        guard let siteHistory = history.first(where: { $0.siteId == siteId }) else {
            return []
        }
        
        let cutoffDate: Date
        switch timeRange {
        case .hour:
            cutoffDate = Calendar.current.date(byAdding: .hour, value: -1, to: Date())!
        case .day:
            cutoffDate = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        case .week:
            cutoffDate = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        }
        
        return siteHistory.dataPoints.filter { $0.timestamp >= cutoffDate }
    }
    
    func getAverageMetrics(for siteId: UUID, timeRange: TimeRange = .day) -> MetricAverages {
        let data = getHistory(for: siteId, timeRange: timeRange)
        
        return MetricAverages(
            avgCpu: data.compactMap { $0.cpu }.average(),
            avgMemory: data.compactMap { $0.memory }.average(),
            avgNetworkIn: data.compactMap { $0.networkIn }.average(),
            avgNetworkOut: data.compactMap { $0.networkOut }.average(),
            avgLoad: data.compactMap { $0.load1 }.average(),
            maxCpu: data.compactMap { $0.cpu }.max() ?? 0,
            maxMemory: data.compactMap { $0.memory }.max() ?? 0,
            minCpu: data.compactMap { $0.cpu }.min() ?? 0,
            minMemory: data.compactMap { $0.memory }.min() ?? 0
        )
    }
    
    private func saveHistory() {
        if let encoded = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(encoded, forKey: historyKey)
        }
    }
    
    private func loadHistory() {
        guard let data = UserDefaults.standard.data(forKey: historyKey),
              let decoded = try? JSONDecoder().decode([SiteMetricsHistory].self, from: data) else {
            return
        }
        history = decoded
    }
}

struct SiteMetricsHistory: Codable {
    let siteId: UUID
    var dataPoints: [MetricDataPoint]
}

struct MetricDataPoint: Codable {
    let timestamp: Date
    let cpu: Double?
    let memory: Double?
    let networkIn: Double?
    let networkOut: Double?
    let load1: Double?
    let connections: Int?
}

struct MetricAverages {
    let avgCpu: Double
    let avgMemory: Double
    let avgNetworkIn: Double
    let avgNetworkOut: Double
    let avgLoad: Double
    let maxCpu: Double
    let maxMemory: Double
    let minCpu: Double
    let minMemory: Double
}

enum TimeRange: String, CaseIterable {
    case hour = "1 час"
    case day = "24 часа"
    case week = "7 дней"
    
    var interval: TimeInterval {
        switch self {
        case .hour: return 3600
        case .day: return 86400
        case .week: return 604800
        }
    }
}

extension Array where Element == Double {
    func average() -> Double {
        guard !isEmpty else { return 0 }
        return reduce(0, +) / Double(count)
    }
}
