import Foundation

struct SiteDashboard: Codable {
    let url: String
    let uptimePercent: Double
    let averageResponseMs: Int
    let totalIncidents: Int
    let highIncidents: Int
    let mediumIncidents: Int
    let lowIncidents: Int
    let protectionSummary: String
    let ingressSummary: String
    let likelyAttackVectors: [String]
}

