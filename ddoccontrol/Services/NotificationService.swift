import Foundation
import UserNotifications
import SwiftUI
import Combine

@available(iOS 15.0, *)
class NotificationService: ObservableObject {
    static let shared = NotificationService()
    
    @Published var isAuthorized = false
    private var lastNotificationAt: [String: Date] = [:]
    private let cooldownSeconds: TimeInterval = 30
    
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
        EventLogService.shared.addEvent(title: title, message: body, siteId: siteId, severity: severity)
    }
    
    func scheduleThresholdNotification(
        site: SiteConfiguration,
        metric: String,
        value: Double,
        threshold: Double,
        severity: NotificationSeverity
    ) {
        let key = "\(site.id.uuidString)|\(metric)|\(severity.rawValue)"
        let now = Date()
        if let lastSent = lastNotificationAt[key], now.timeIntervalSince(lastSent) < cooldownSeconds {
            return
        }
        lastNotificationAt[key] = now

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
        
        CThreatBridge.appendEvent(event)
        events = CThreatBridge.fetchEventLog() ?? [event]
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
        CThreatBridge.clearOldEventLog(days: days)
        events = CThreatBridge.fetchEventLog() ?? []
        saveEvents()
    }

    func deleteEvent(_ id: UUID) {
        CThreatBridge.deleteEvent(id: id)
        events = CThreatBridge.fetchEventLog() ?? []
    }

    func clearAll() {
        CThreatBridge.clearEventLog()
        events = []
    }

    func saveEvents() {
        // Event storage moved to C# bridge.
        if let latest = CThreatBridge.fetchEventLog() {
            events = latest
        }
    }

    private func loadEvents() {
        events = CThreatBridge.fetchEventLog() ?? []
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

    private init() {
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
        let snapshot = SiteMetricsSnapshot(
            siteName: "",
            cpuUsage: cpu,
            memoryUsed: memory,
            memoryTotal: 100,
            swapUsed: nil,
            swapTotal: nil,
            load1: load1,
            load5: nil,
            load15: nil,
            networkIn: networkIn,
            networkOut: networkOut,
            clientsCount: connections,
            apiRequests: nil,
            tcpConnections: nil,
            udpConnections: nil,
            ipv4In: nil,
            ipv4Out: nil,
            diskRead: nil,
            diskWrite: nil,
            uptimeSeconds: nil,
            interrupts: nil,
            softirqs: nil
        )
        CThreatBridge.appendMetricPoint(siteId: siteId, snapshot: snapshot)
    }

    func getHistory(for siteId: UUID, timeRange: TimeRange = .day) -> [MetricDataPoint] {
        CThreatBridge.fetchMetricHistory(siteId: siteId, range: timeRange.bridgeRange) ?? []
    }

    func getAverageMetrics(for siteId: UUID, timeRange: TimeRange = .day) -> MetricAverages {
        CThreatBridge.fetchMetricAverages(siteId: siteId, range: timeRange.bridgeRange) ?? MetricAverages(
            avgCpu: 0,
            avgMemory: 0,
            avgNetworkIn: 0,
            avgNetworkOut: 0,
            avgLoad: 0,
            maxCpu: 0,
            maxMemory: 0,
            minCpu: 0,
            minMemory: 0
        )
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

struct MetricAverages: Codable {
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

    var bridgeRange: String {
        switch self {
        case .hour: return "hour"
        case .day: return "day"
        case .week: return "week"
        }
    }
}

extension Array where Element == Double {
    func average() -> Double {
        guard !isEmpty else { return 0 }
        return reduce(0, +) / Double(count)
    }
}
