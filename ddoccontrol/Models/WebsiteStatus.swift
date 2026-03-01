import Foundation

struct WebsiteStatus: Codable, Identifiable {
    var id: String { url }
    let url: String
    let isUp: Bool
    let responseTimeMs: Int
    let lastChecked: Date
    let statusMessage: String
    let threatScore: Double
    let recommendation: String
    
    private enum CodingKeys: String, CodingKey {
        case url = "Url"
        case isUp = "IsUp"
        case responseTimeMs = "ResponseTimeMs"
        case lastChecked = "LastChecked"
        case statusMessage = "StatusMessage"
        case threatScore = "ThreatScore"
        case recommendation = "Recommendation"
    }
    
    var statusColor: String {
        if !isUp { return "red" }
        if threatScore > 0.7 { return "orange" }
        if threatScore > 0.3 { return "yellow" }
        return "green"
    }
}
