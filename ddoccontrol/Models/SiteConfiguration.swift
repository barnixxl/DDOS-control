import Foundation

struct SiteConfiguration: Codable, Identifiable, Hashable {
    var id: UUID
    var name: String
    var serverIP: String
    var serverPort: Int
    var useHTTPS: Bool
    var apiPort: Int
    var apiPath: String
    var logPath: String
    var syslogServer: String
    var syslogPort: Int
    var apiKey: String
    var thresholds: MonitoringThresholds
    var monitorInterval: Int
    var isActive: Bool
    var createdAt: Date
    var lastChecked: Date?
    
    var apiBaseURL: String {
        let protocol_ = useHTTPS ? "https" : "http"
        let defaultPort = useHTTPS ? 443 : 80
        let effectivePort = apiPort > 0 ? apiPort : (serverPort > 0 ? serverPort : defaultPort)
        
        // For HTTPS, don't include port if it's 443 (standard)
        // For HTTP, don't include port if it's 80 (standard)
        let shouldIncludePort = (useHTTPS && effectivePort != 443) || (!useHTTPS && effectivePort != 80)
        
        let path = apiPath.isEmpty ? "" : apiPath
        
        if shouldIncludePort {
            return "\(protocol_)://\(serverIP):\(effectivePort)\(path)"
        } else {
            return "\(protocol_)://\(serverIP)\(path)"
        }
    }
    
    var infoEndpoint: String {
        return "\(apiBaseURL)/api/v1/info"
    }
    
    var cpuEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=system.cpu&format=json&points=1"
    }
    
    var memoryEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=system.ram&format=json&points=1"
    }
    
    var loadEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=system.load&format=json&points=1"
    }
    
    var networkEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=system.net&format=json&points=1"
    }
    
    var diskEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=disk_space._&format=json&points=1"
    }
    
    var swapEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=system.swap&format=json&points=1"
    }
    
    var clientsEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=netdata.clients&format=json&points=1"
    }
    
    var requestsEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=netdata.requests&format=json&points=1"
    }
    
    var tcpEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=system.tcp&format=json&points=1"
    }
    
    var udpEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=system.udp&format=json&points=1"
    }
    
    var ipv4Endpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=system.ipv4&format=json&points=1"
    }
    
    var diskIOEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=system.io&format=json&points=1"
    }
    
    var uptimeEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=system.uptime&format=json&points=1"
    }
    
    var interruptsEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=system.interrupts&format=json&points=1"
    }
    
    var softirqsEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=system.softirqs&format=json&points=1"
    }
    
    var sensorsEndpoint: String {
        return "\(apiBaseURL)/api/v1/data?chart=sensors.temperature&format=json&points=1"
    }
    
    init(
        id: UUID = UUID(),
        name: String = "",
        serverIP: String = "",
        serverPort: Int = 80,
        useHTTPS: Bool = false,
        apiPort: Int = 19999,
        apiPath: String = "",
        logPath: String = "",
        syslogServer: String = "",
        syslogPort: Int = 514,
        apiKey: String = "",
        thresholds: MonitoringThresholds = MonitoringThresholds(),
        monitorInterval: Int = 5000,
        isActive: Bool = true,
        createdAt: Date = Date(),
        lastChecked: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.serverIP = serverIP
        self.serverPort = serverPort
        self.useHTTPS = useHTTPS
        self.apiPort = apiPort
        self.apiPath = apiPath
        self.logPath = logPath
        self.syslogServer = syslogServer
        self.syslogPort = syslogPort
        self.apiKey = apiKey
        self.thresholds = thresholds
        self.monitorInterval = monitorInterval
        self.isActive = isActive
        self.createdAt = createdAt
        self.lastChecked = lastChecked
    }
    
    static func == (lhs: SiteConfiguration, rhs: SiteConfiguration) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

struct MonitoringThresholds: Codable, Hashable {
    var cpuWarning: Int
    var cpuCritical: Int
    var memoryWarning: Int
    var memoryCritical: Int
    var responseTimeWarning: Int
    var responseTimeCritical: Int
    var errorRateWarning: Int
    var errorRateCritical: Int
    var requestsPerMinuteWarning: Int
    var diskUsageWarning: Int
    var diskUsageCritical: Int
    var detectionSensitivity: Int
    
    init(
        cpuWarning: Int = 70,
        cpuCritical: Int = 90,
        memoryWarning: Int = 75,
        memoryCritical: Int = 95,
        responseTimeWarning: Int = 1000,
        responseTimeCritical: Int = 3000,
        errorRateWarning: Int = 5,
        errorRateCritical: Int = 15,
        requestsPerMinuteWarning: Int = 1000,
        diskUsageWarning: Int = 80,
        diskUsageCritical: Int = 95,
        detectionSensitivity: Int = 50
    ) {
        self.cpuWarning = cpuWarning
        self.cpuCritical = cpuCritical
        self.memoryWarning = memoryWarning
        self.memoryCritical = memoryCritical
        self.responseTimeWarning = responseTimeWarning
        self.responseTimeCritical = responseTimeCritical
        self.errorRateWarning = errorRateWarning
        self.errorRateCritical = errorRateCritical
        self.requestsPerMinuteWarning = requestsPerMinuteWarning
        self.diskUsageWarning = diskUsageWarning
        self.diskUsageCritical = diskUsageCritical
        self.detectionSensitivity = detectionSensitivity
    }
}
