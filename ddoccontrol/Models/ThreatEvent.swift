import Foundation

@available(iOS 15.0, *)
struct ThreatEvent: Codable, Identifiable {
    let id: UUID
    let timestamp: Date
    let sourceIp: String
    let destinationIp: String
    let threatType: String
    let severity: String
    let description: String
    
    private enum CodingKeys: String, CodingKey {
        case id = "Id"
        case timestamp = "Timestamp"
        case sourceIp = "SourceIp"
        case destinationIp = "DestinationIp"
        case threatType = "ThreatType"
        case severity = "Severity"
        case description = "Description"
    }
}
