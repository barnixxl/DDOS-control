import Foundation

@available(iOS 15.0, *)
enum CThreatBridge {
    @_silgen_name("get_latest_threat_events")
    private static func get_latest_threat_events(_ count: Int32) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("check_website")
    private static func check_website(_ urlPtr: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("free_native_string")
    private static func free_native_string(_ ptr: UnsafeMutablePointer<CChar>?)

    @_silgen_name("get_site_dashboard")
    private static func get_site_dashboard(_ urlPtr: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("get_site_metrics_snapshot")
    private static func get_site_metrics_snapshot(_ configJsonPtr: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("evaluate_thresholds")
    private static func evaluate_thresholds(
        _ snapshotJsonPtr: UnsafePointer<CChar>,
        _ thresholdsJsonPtr: UnsafePointer<CChar>,
        _ siteNamePtr: UnsafePointer<CChar>
    ) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("append_metric_point")
    private static func append_metric_point(
        _ siteIdPtr: UnsafePointer<CChar>,
        _ snapshotJsonPtr: UnsafePointer<CChar>
    ) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("get_metric_history")
    private static func get_metric_history(_ siteIdPtr: UnsafePointer<CChar>, _ rangePtr: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("get_metric_averages")
    private static func get_metric_averages(_ siteIdPtr: UnsafePointer<CChar>, _ rangePtr: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("validate_site_config")
    private static func validate_site_config(_ siteConfigJsonPtr: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("append_event_log")
    private static func append_event_log(_ eventJsonPtr: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("get_event_log")
    private static func get_event_log() -> UnsafeMutablePointer<CChar>?

    @_silgen_name("delete_event_log")
    private static func delete_event_log(_ eventIdPtr: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?

    @_silgen_name("clear_event_log")
    private static func clear_event_log() -> UnsafeMutablePointer<CChar>?

    @_silgen_name("clear_old_event_log")
    private static func clear_old_event_log(_ days: Int32) -> UnsafeMutablePointer<CChar>?

    static func fetchLatestThreatEvents(count: Int32) -> [ThreatEvent]? {
        decodeFromNative(call: { get_latest_threat_events(count) })
    }

    static func monitorWebsite(url: String) -> WebsiteStatus? {
        url.withCString { ptr in
            decodeFromNative(call: { check_website(ptr) })
        }
    }

    static func fetchSiteDashboard(url: String) -> SiteDashboard? {
        url.withCString { ptr in
            decodeFromNative(call: { get_site_dashboard(ptr) })
        }
    }

    nonisolated static func fetchSiteMetricsSnapshot(config: SiteConfiguration) -> SiteMetricsSnapshot? {
        guard let json = encodeToJSONString(config) else { return nil }
        return json.withCString { ptr in
            decodeFromNative(call: { get_site_metrics_snapshot(ptr) })
        }
    }

    static func evaluateThresholds(
        snapshot: SiteMetricsSnapshot,
        thresholds: MonitoringThresholds,
        siteName: String
    ) -> [AlertEvaluation]? {
        guard
            let snapshotJson = encodeToJSONString(snapshot),
            let thresholdsJson = encodeToJSONString(thresholds)
        else { return nil }

        return snapshotJson.withCString { snapshotPtr in
            thresholdsJson.withCString { thresholdsPtr in
                siteName.withCString { sitePtr in
                    decodeFromNative(call: { evaluate_thresholds(snapshotPtr, thresholdsPtr, sitePtr) })
                }
            }
        }
    }

    nonisolated static func appendMetricPoint(siteId: UUID, snapshot: SiteMetricsSnapshot) {
        guard let snapshotJson = encodeToJSONString(snapshot) else { return }
        siteId.uuidString.withCString { sitePtr in
            snapshotJson.withCString { snapshotPtr in
                _ = decodeAck(call: { append_metric_point(sitePtr, snapshotPtr) })
            }
        }
    }

    static func fetchMetricHistory(siteId: UUID, range: String) -> [MetricDataPoint]? {
        siteId.uuidString.withCString { sitePtr in
            range.withCString { rangePtr in
                decodeFromNative(call: { get_metric_history(sitePtr, rangePtr) })
            }
        }
    }

    static func fetchMetricAverages(siteId: UUID, range: String) -> MetricAverages? {
        siteId.uuidString.withCString { sitePtr in
            range.withCString { rangePtr in
                decodeFromNative(call: { get_metric_averages(sitePtr, rangePtr) })
            }
        }
    }

    static func validateSiteConfig(_ config: SiteConfiguration) -> ValidationResult? {
        guard let json = encodeToJSONString(config) else { return nil }
        return json.withCString { ptr in
            decodeFromNative(call: { validate_site_config(ptr) })
        }
    }

    static func appendEvent(_ event: LogEvent) {
        guard let json = encodeToJSONString(event) else { return }
        json.withCString { ptr in
            _ = decodeAck(call: { append_event_log(ptr) })
        }
    }

    static func fetchEventLog() -> [LogEvent]? {
        decodeFromNative(call: { get_event_log() })
    }

    static func deleteEvent(id: UUID) {
        id.uuidString.withCString { ptr in
            _ = decodeAck(call: { delete_event_log(ptr) })
        }
    }

    static func clearEventLog() {
        _ = decodeAck(call: { clear_event_log() })
    }

    static func clearOldEventLog(days: Int) {
        _ = decodeAck(call: { clear_old_event_log(Int32(days)) })
    }

    private static func decodeAck(call: () -> UnsafeMutablePointer<CChar>?) -> Bool {
        guard let payload: BridgeAck = decodeFromNative(call: call) else { return false }
        return payload.error == nil
    }

    private static func decodeFromNative<T: Decodable>(call: () -> UnsafeMutablePointer<CChar>?) -> T? {
        guard let jsonCString = call() else { return nil }
        let jsonString = String(cString: jsonCString)
        freeNativeString(jsonCString)
        guard !jsonString.isEmpty else { return nil }

        if let bridgeError = try? JSONDecoder().decode(BridgeError.self, from: Data(jsonString.utf8)),
           let error = bridgeError.error {
            print("❌ Native bridge error: \(error)")
            return nil
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601WithFractional
        do {
            return try decoder.decode(T.self, from: Data(jsonString.utf8))
        } catch {
            print("❌ Bridge decode failed: \(error)")
            print("Raw JSON: \(jsonString)")
            return nil
        }
    }

    private static func encodeToJSONString<T: Encodable>(_ value: T) -> String? {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(value) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func freeNativeString(_ ptr: UnsafeMutablePointer<CChar>?) {
        free_native_string(ptr)
    }
}

private struct BridgeError: Decodable {
    let error: String?
}

private struct BridgeAck: Decodable {
    let ok: Bool?
    let error: String?
}

extension JSONDecoder.DateDecodingStrategy {
    static var iso8601WithFractional: JSONDecoder.DateDecodingStrategy {
        .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: value) {
                return date
            }
            let fallback = ISO8601DateFormatter()
            fallback.formatOptions = [.withInternetDateTime]
            if let date = fallback.date(from: value) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported date format: \(value)")
        }
    }
}
