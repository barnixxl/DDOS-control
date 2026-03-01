import SwiftUI

@available(iOS 15.0, *)
struct ThreatRow: View {
    let event: ThreatEvent
    
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(colorFor(event.severity))
                .frame(width: 8, height: 8)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(event.threatType)
                    .font(.subheadline)
                    .bold()
                
                Text(event.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            Text(event.timestamp, style: .time)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
    }
    
    private func colorFor(_ severity: String) -> Color {
        switch severity.lowercased() {
        case "critical": return .red
        case "high": return .orange
        case "medium": return .yellow
        default: return .blue
        }
    }
}
