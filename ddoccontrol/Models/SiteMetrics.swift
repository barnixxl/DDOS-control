import Foundation

// Bridge-aligned DTOs used by Swift presentation layer.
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
