import Foundation

@available(iOS 15.0, *)
enum CThreatBridge {
    // C functions exported from NativeAOT library
    @_silgen_name("get_latest_threat_events")
    private static func get_latest_threat_events(_ count: Int32) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("check_website")
    private static func check_website(_ urlPtr: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("free_native_string")
    private static func free_native_string(_ ptr: UnsafeMutablePointer<CChar>?)

    @_silgen_name("get_site_dashboard")
    private static func get_site_dashboard(_ urlPtr: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?

    static func fetchLatestThreatEvents(count: Int32) -> [ThreatEvent]? {
        guard let jsonCString = get_latest_threat_events(count) else {
            print("❌ CThreatBridge.fetchLatestThreatEvents: native function returned nil")
            return nil
        }
        let jsonString = String(cString: jsonCString)
        freeNativeString(jsonCString)

        let decoder = JSONDecoder()
        // .NET writes ISO8601 с миллисекундами и таймзоной (+03:00, Z и т.п.)
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            if let date = isoFormatter.date(from: value) {
                return date
            }
            // fallback: попробуем без миллисекунд
            let noFraction = ISO8601DateFormatter()
            noFraction.formatOptions = [.withInternetDateTime]
            if let date = noFraction.date(from: value) {
                return date
            }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unsupported date format: \(value)"
            )
        }

        do {
            return try decoder.decode([ThreatEvent].self, from: Data(jsonString.utf8))
        } catch {
            print("❌ Failed to decode ThreatEvent list: \(error)")
            print("Raw JSON: \(jsonString)")
            return nil
        }
    }

    static func monitorWebsite(url: String) -> WebsiteStatus? {
        let urlCString = (url as NSString).utf8String!
        guard let jsonCString = check_website(urlCString) else {
            print("❌ CThreatBridge.monitorWebsite: native function returned nil")
            return nil
        }
        let jsonString = String(cString: jsonCString)
        freeNativeString(jsonCString)

        let decoder = JSONDecoder()
        // Тот же подход с ISO8601 + миллисекунды и смещение
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            if let date = isoFormatter.date(from: value) {
                return date
            }
            let noFraction = ISO8601DateFormatter()
            noFraction.formatOptions = [.withInternetDateTime]
            if let date = noFraction.date(from: value) {
                return date
            }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unsupported date format: \(value)"
            )
        }

        do {
            return try decoder.decode(WebsiteStatus.self, from: Data(jsonString.utf8))
        } catch {
            print("❌ Failed to decode WebsiteStatus: \(error)")
            print("Raw JSON: \(jsonString)")
            return nil
        }
    }

    static func fetchSiteDashboard(url: String) -> SiteDashboard? {
        let urlCString = (url as NSString).utf8String!
        guard let jsonCString = get_site_dashboard(urlCString) else {
            print("❌ CThreatBridge.fetchSiteDashboard: native function returned nil")
            return nil
        }
        let jsonString = String(cString: jsonCString)
        freeNativeString(jsonCString)

        do {
            return try JSONDecoder().decode(SiteDashboard.self, from: Data(jsonString.utf8))
        } catch {
            print("❌ Failed to decode SiteDashboard: \(error)")
            print("Raw JSON: \(jsonString)")
            return nil
        }
    }
    
    private static func freeNativeString(_ ptr: UnsafeMutablePointer<CChar>?) {
        free_native_string(ptr)
    }
}
