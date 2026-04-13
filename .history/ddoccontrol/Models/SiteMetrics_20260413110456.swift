import Foundation

struct SiteMetrics: Codable {
    let site: SiteInfo
    let traffic: TrafficInfo
    let responseCodes: ResponseCodes
    let geo: [String: Int]
    let methods: [String: Int]
    let security: SecurityInfo
    let server: ServerMetrics
    let uptime: Double
    
    private enum CodingKeys: String, CodingKey {
        case site, traffic, responseCodes, geo, methods, security, server, uptime
    }
}

struct SiteInfo: Codable {
    let url: String
    let name: String
    let version: String
}

struct TrafficInfo: Codable {
    let totalRequests: Int
    let requestsPerMinute: Double
    let uniqueIPs: Int
    let avgResponseTime: Int
    let totalBytes: Int
    let bytesPerSecond: Int
}

struct ResponseCodes: Codable {
    private enum CodingKeys: String, CodingKey {
        case success = "2xx"
        case redirect = "3xx"
        case clientError = "4xx"
        case serverError = "5xx"
    }
    
    let success: Int
    let redirect: Int
    let clientError: Int
    let serverError: Int
}

struct SecurityInfo: Codable {
    let ddosAttempts: Int
    let failedLogins: Int
    let sqlInjectionAttempts: Int
    let xssAttempts: Int
    let pathTraversalAttempts: Int
    let blockedIPs: [BlockedIP]
}

struct BlockedIP: Codable {
    let ip: String
    let reason: String
    let timestamp: String
}

struct ServerMetrics: Codable {
    let cpuUsage: Double
    let memoryUsage: Double
    let diskIO: Double
    let networkConnections: Int
    let loadAverage: Double
}

struct HealthStatus: Codable {
    let status: String
    let uptime: Double
    let timestamp: String
}

struct ThreatLog: Codable {
    let totalThreats: Int
    let recentThreats: [ThreatDetail]
    let ddosAttempts: Int
}

struct ThreatDetail: Codable, Identifiable {
    var id: String { "\(timestamp)-\(ip)-\(type)" }
    let timestamp: String
    let ip: String
    let type: String
    let pattern: String
    let path: String
    let severity: String
}

struct RequestLog: Codable {
    let logs: [RequestEntry]
}

struct RequestEntry: Codable, Identifiable {
    var id: String { "\(timestamp)-\(ip)" }
    let timestamp: String
    let ip: String
    let method: String
    let path: String
    let statusCode: Int
    let responseTime: Int
    let userAgent: String
    let country: String
    let attack: AttackInfo?
    let bytesSent: Int
}

struct AttackInfo: Codable {
    let type: String
    let pattern: String
}

struct SiteMetricsSnapshot: Codable {
    let siteName: String
    let cpuUsage: Double?
    let memoryUsed: Double?
    let memoryTotal: Double?
    let swapUsed: Double?
    let swapTotal: Double?
    let load1: Double?
    let load5: Double?
    let load15: Double?
    let networkIn: Double?
    let networkOut: Double?
    let clientsCount: Int?
    let apiRequests: Double?
    let tcpConnections: Int?
    let udpConnections: Int?
    let ipv4In: Double?
    let ipv4Out: Double?
    let diskRead: Double?
    let diskWrite: Double?
    let uptimeSeconds: Double?
    let interrupts: Double?
    let softirqs: Double?
}

struct AlertEvaluation: Codable {
    let metric: String
    let value: Double
    let threshold: Double
    let severity: String
    let message: String
}

struct ValidationResult: Codable {
    let isValid: Bool
    let message: String
}
