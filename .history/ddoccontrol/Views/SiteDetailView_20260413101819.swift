import SwiftUI
import Combine

@available(iOS 15.0, *)
struct SiteDetailView: View {
    let site: SiteConfiguration
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: SiteDetailViewModel
    @State private var selectedTab = 0
    
    init(site: SiteConfiguration) {
        self.site = site
        _viewModel = StateObject(wrappedValue: SiteDetailViewModel(site: site))
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Tab selector
                Picker("View", selection: $selectedTab) {
                    Text("Обзор").tag(0)
                    Text("Процессы").tag(1)
                    Text("Сеть").tag(2)
                    Text("Диск").tag(3)
                    Text("Система").tag(4)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding()
                
                ScrollView {
                    VStack(spacing: 16) {
                        if viewModel.isLoading && viewModel.serverInfo == nil {
                            ProgressView("Подключение к серверу...")
                                .padding(.top, 50)
                        } else if let error = viewModel.error {
                            ErrorView(error: error, onRetry: viewModel.refresh)
                        } else {
                            switch selectedTab {
                            case 0:
                                OverviewTab(viewModel: viewModel, site: site)
                            case 1:
                                ProcessesTab(viewModel: viewModel)
                            case 2:
                                NetworkTab(viewModel: viewModel)
                            case 3:
                                DiskTab(viewModel: viewModel)
                            case 4:
                                SystemTab(viewModel: viewModel)
                            default:
                                OverviewTab(viewModel: viewModel, site: site)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle(site.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") {
                        viewModel.stopMonitoring()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink {
                        MetricsChartView(siteId: site.id)
                    } label: {
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .foregroundColor(.blue)
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        viewModel.refresh()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .refreshable {
                await viewModel.refreshAsync()
            }
        }
        .onAppear {
            viewModel.startMonitoring()
        }
    }
}

// MARK: - Tab Views

@available(iOS 15.0, *)
struct OverviewTab: View {
    @ObservedObject var viewModel: SiteDetailViewModel
    let site: SiteConfiguration
    
    var body: some View {
        VStack(spacing: 16) {
            if let info = viewModel.serverInfo {
                ServerOverviewCard(site: site, info: info)
            }
            
            if let clients = viewModel.clientsCount {
                ClientsCard(count: clients)
            }
            
            if let cpu = viewModel.cpuData {
                CpuCard(cpu: cpu, thresholds: site.thresholds)
            }
            
            if let memory = viewModel.memoryData {
                MemoryCard(memory: memory, thresholds: site.thresholds)
            }
            
            if let swap = viewModel.swapData {
                SwapCard(swap: swap)
            }
            
            if let load = viewModel.loadData {
                LoadCard(load: load)
            }
        }
    }
}

@available(iOS 15.0, *)
struct ProcessesTab: View {
    @ObservedObject var viewModel: SiteDetailViewModel
    
    var body: some View {
        VStack(spacing: 16) {
            if let processes = viewModel.topProcesses, !processes.isEmpty {
                TopProcessesCard(processes: processes)
            } else {
                Text("Данные о процессах недоступны")
                    .foregroundColor(.secondary)
                    .padding()
            }
            
            if let users = viewModel.usersCount {
                UsersCard(count: users)
            }
        }
    }
}

@available(iOS 15.0, *)
struct NetworkTab: View {
    @ObservedObject var viewModel: SiteDetailViewModel
    
    var body: some View {
        VStack(spacing: 16) {
            if let network = viewModel.networkData {
                NetworkCard(network: network)
            }
            
            if let tcp = viewModel.tcpConnections {
                TcpConnectionsCard(connections: tcp)
            }
            
            if let udp = viewModel.udpConnections {
                UdpConnectionsCard(connections: udp)
            }
            
            if let ipv4 = viewModel.ipv4Stats {
                IPv4Card(stats: ipv4)
            }
        }
    }
}

@available(iOS 15.0, *)
struct DiskTab: View {
    @ObservedObject var viewModel: SiteDetailViewModel
    
    var body: some View {
        VStack(spacing: 16) {
            if let diskSpace = viewModel.diskSpaceData {
                DiskSpaceCard(spaces: diskSpace)
            }
            
            if let diskIO = viewModel.diskIOData {
                DiskIOCard(io: diskIO)
            }
        }
    }
}

@available(iOS 15.0, *)
struct SystemTab: View {
    @ObservedObject var viewModel: SiteDetailViewModel
    
    var body: some View {
        VStack(spacing: 16) {
            if let uptime = viewModel.uptimeData {
                UptimeCard(uptime: uptime)
            }
            
            if let interrupts = viewModel.interruptsData {
                InterruptsCard(interrupts: interrupts)
            }
            
            if let softirqs = viewModel.softirqsData {
                SoftirqsCard(softirqs: softirqs)
            }
            
            if let sensors = viewModel.sensorsData, !sensors.isEmpty {
                SensorsCard(sensors: sensors)
            }
            
            if let requests = viewModel.apiRequests {
                ApiRequestsCard(requests: requests)
            }
        }
    }
}

// MARK: - Data Models

struct NetdataInfo: Codable {
    let version: String
    let osName: String
    let coresTotal: String
    let ramTotal: String
    let totalDiskSpace: String
    let kernelName: String
    let kernelVersion: String
    let architecture: String
    let hostname: String
    let osVersion: String
    let osVersionId: String
    
    private enum CodingKeys: String, CodingKey {
        case version
        case osName = "os_name"
        case coresTotal = "cores_total"
        case ramTotal = "ram_total"
        case totalDiskSpace = "total_disk_space"
        case kernelName = "kernel_name"
        case kernelVersion = "kernel_version"
        case architecture
        case hostname
        case osVersion = "os_version"
        case osVersionId = "os_version_id"
    }
}

struct NetdataDataPoint: Codable {
    let labels: [String]
    let data: [[Double]]
}

struct ProcessInfo: Identifiable {
    let id = UUID()
    let name: String
    let cpu: Double
    let memory: Double
}

struct DiskSpaceInfo: Identifiable {
    let id = UUID()
    let mount: String
    let used: Double
    let total: Double
}

// MARK: - ViewModel

@available(iOS 15.0, *)
class SiteDetailViewModel: ObservableObject {
    @Published var serverInfo: NetdataInfo?
    @Published var cpuData: Double?
    @Published var memoryData: (used: Double, total: Double)?
    @Published var swapData: (used: Double, total: Double)?
    @Published var loadData: (load1: Double, load5: Double, load15: Double)?
    @Published var networkData: (in: Double, out: Double)?
    @Published var clientsCount: Int?
    @Published var apiRequests: Double?
    @Published var topProcesses: [ProcessInfo]?
    @Published var usersCount: Int?
    @Published var tcpConnections: Int?
    @Published var udpConnections: Int?
    @Published var ipv4Stats: (in: Double, out: Double)?
    @Published var diskSpaceData: [DiskSpaceInfo]?
    @Published var diskIOData: (read: Double, write: Double)?
    @Published var uptimeData: Double?
    @Published var interruptsData: Double?
    @Published var softirqsData: Double?
    @Published var sensorsData: [(name: String, value: Double)]?
    @Published var isLoading = false
    @Published var error: String?

    private let site: SiteConfiguration
    private var timer: Timer?

    init(site: SiteConfiguration) {
        self.site = site
    }

    func startMonitoring() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: Double(site.monitorInterval) / 1000.0, repeats: true) { _ in
            self.refresh()
        }
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        Task {
            await refreshAsync()
        }
    }

    @MainActor
    func refreshAsync() async {
        isLoading = true
        error = nil

        guard let snapshot = CThreatBridge.fetchSiteMetricsSnapshot(config: site) else {
            self.error = "Не удалось загрузить метрики через C# bridge"
            isLoading = false
            return
        }

        apply(snapshot: snapshot)
        SiteConfigStore.shared.updateLastChecked(for: site)
        CThreatBridge.appendMetricPoint(siteId: site.id, snapshot: snapshot)
        checkThresholdsAndNotify(snapshot: snapshot)

        isLoading = false
    }

    private func apply(snapshot: SiteMetricsSnapshot) {
        cpuData = snapshot.cpuUsage
        if let used = snapshot.memoryUsed, let total = snapshot.memoryTotal {
            memoryData = (used, total)
        } else {
            memoryData = nil
        }
        if let used = snapshot.swapUsed, let total = snapshot.swapTotal {
            swapData = (used, total)
        } else {
            swapData = nil
        }
        if let load1 = snapshot.load1, let load5 = snapshot.load5, let load15 = snapshot.load15 {
            loadData = (load1, load5, load15)
        } else {
            loadData = nil
        }
        if let netIn = snapshot.networkIn, let netOut = snapshot.networkOut {
            networkData = (netIn, netOut)
        } else {
            networkData = nil
        }

        clientsCount = snapshot.clientsCount
        apiRequests = snapshot.apiRequests
        tcpConnections = snapshot.tcpConnections
        udpConnections = snapshot.udpConnections

        if let inPackets = snapshot.ipv4In, let outPackets = snapshot.ipv4Out {
            ipv4Stats = (inPackets, outPackets)
        } else {
            ipv4Stats = nil
        }

        if let read = snapshot.diskRead, let write = snapshot.diskWrite {
            diskIOData = (read, write)
        } else {
            diskIOData = nil
        }

        uptimeData = snapshot.uptimeSeconds
        interruptsData = snapshot.interrupts
        softirqsData = snapshot.softirqs

        // Placeholder values until dedicated C# collectors are added.
        diskSpaceData = nil
        topProcesses = nil
        usersCount = nil
        sensorsData = nil
        serverInfo = nil
    }

    private func checkThresholdsAndNotify(snapshot: SiteMetricsSnapshot) {
        let notificationService = NotificationService.shared

        guard let alerts = CThreatBridge.evaluateThresholds(snapshot: snapshot, thresholds: site.thresholds, siteName: site.name) else {
            return
        }

        for alert in alerts {
            let severity: NotificationSeverity
            switch alert.severity {
            case "critical":
                severity = .critical
            case "warning":
                severity = .warning
            default:
                severity = .info
            }

            notificationService.scheduleThresholdNotification(
                site: site,
                metric: alert.metric,
                value: alert.value,
                threshold: alert.threshold,
                severity: severity
            )
        }
    }
}

// MARK: - Card Views

@available(iOS 15.0, *)
struct ErrorView: View {
    let error: String
    let onRetry: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 50))
                .foregroundColor(.orange)
            
            Text("Ошибка подключения")
                .font(.headline)
            
            Text(error)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Повторить") {
                onRetry()
            }
            .buttonStyle(.bordered)
        }
        .padding()
    }
}

@available(iOS 15.0, *)
struct ServerOverviewCard: View {
    let site: SiteConfiguration
    let info: NetdataInfo
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "server.rack")
                    .foregroundColor(.blue)
                Text(site.name)
                    .font(.headline)
                Spacer()
                Circle()
                    .fill(Color.green)
                    .frame(width: 10, height: 10)
            }
            
            Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 8) {
                GridRow {
                    InfoItem(title: "ОС", value: "\(info.osName) \(info.osVersion)")
                    InfoItem(title: "Ядро", value: "\(info.kernelVersion)")
                }
                GridRow {
                    InfoItem(title: "Архитектура", value: info.architecture)
                    InfoItem(title: "CPU ядер", value: info.coresTotal)
                }
                GridRow {
                    InfoItem(title: "RAM", value: formatBytes(Double(info.ramTotal) ?? 0))
                    InfoItem(title: "Диск", value: formatBytes(Double(info.totalDiskSpace) ?? 0))
                }
            }
            
            Text("Netdata \(info.version)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private func formatBytes(_ bytes: Double) -> String {
        let gb = bytes / 1_073_741_824
        if gb >= 1 {
            return String(format: "%.0f GB", gb)
        }
        let mb = bytes / 1_048_576
        return String(format: "%.0f MB", mb)
    }
}

@available(iOS 15.0, *)
struct InfoItem: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.caption)
                .bold()
        }
    }
}

@available(iOS 15.0, *)
struct ClientsCard: View {
    let count: Int
    
    var body: some View {
        HStack {
            Image(systemName: "person.3.fill")
                .foregroundColor(.blue)
            VStack(alignment: .leading) {
                Text("Подключенные клиенты")
                    .font(.headline)
                Text("\(count) активных подключений")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text("\(count)")
                .font(.title2)
                .bold()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

@available(iOS 15.0, *)
struct CpuCard: View {
    let cpu: Double
    let thresholds: MonitoringThresholds
    
    var color: Color {
        if cpu >= Double(thresholds.cpuCritical) { return .red }
        if cpu >= Double(thresholds.cpuWarning) { return .orange }
        return .green
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "cpu")
                    .foregroundColor(color)
                Text("CPU Usage")
                    .font(.headline)
                Spacer()
                Text(String(format: "%.1f%%", cpu))
                    .font(.title2)
                    .bold()
                    .foregroundColor(color)
            }
            
            ProgressView(value: cpu, total: 100)
                .progressViewStyle(LinearProgressViewStyle(tint: color))
                .scaleEffect(y: 2)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

@available(iOS 15.0, *)
struct MemoryCard: View {
    let memory: (used: Double, total: Double)
    let thresholds: MonitoringThresholds
    
    var usagePercent: Double {
        guard memory.total > 0 else { return 0 }
        return memory.used / memory.total * 100
    }
    
    var color: Color {
        if usagePercent >= Double(thresholds.memoryCritical) { return .red }
        if usagePercent >= Double(thresholds.memoryWarning) { return .orange }
        return .green
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "memorychip")
                    .foregroundColor(color)
                Text("Memory")
                    .font(.headline)
                Spacer()
                Text(String(format: "%.1f%%", usagePercent))
                    .font(.title2)
                    .bold()
                    .foregroundColor(color)
            }
            
            ProgressView(value: usagePercent, total: 100)
                .progressViewStyle(LinearProgressViewStyle(tint: color))
                .scaleEffect(y: 2)
            
            HStack {
                Text("Использовано: \(formatBytes(memory.used))")
                Spacer()
                Text("Всего: \(formatBytes(memory.total))")
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private func formatBytes(_ bytes: Double) -> String {
        let gb = bytes / 1_073_741_824
        if gb >= 1 {
            return String(format: "%.1f GB", gb)
        }
        let mb = bytes / 1_048_576
        return String(format: "%.0f MB", mb)
    }
}

@available(iOS 15.0, *)
struct SwapCard: View {
    let swap: (used: Double, total: Double)
    
    var usagePercent: Double {
        guard swap.total > 0 else { return 0 }
        return swap.used / swap.total * 100
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "arrow.left.arrow.right")
                    .foregroundColor(usagePercent > 50 ? .orange : .green)
                Text("Swap")
                    .font(.headline)
                Spacer()
                Text(String(format: "%.1f%%", usagePercent))
                    .font(.title2)
                    .bold()
            }
            
            ProgressView(value: usagePercent, total: 100)
                .progressViewStyle(LinearProgressViewStyle(tint: usagePercent > 50 ? .orange : .green))
            
            HStack {
                Text("Использовано: \(formatBytes(swap.used))")
                Spacer()
                Text("Всего: \(formatBytes(swap.total))")
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private func formatBytes(_ bytes: Double) -> String {
        let gb = bytes / 1_073_741_824
        if gb >= 1 {
            return String(format: "%.1f GB", gb)
        }
        let mb = bytes / 1_048_576
        return String(format: "%.0f MB", mb)
    }
}

@available(iOS 15.0, *)
struct LoadCard: View {
    let load: (load1: Double, load5: Double, load15: Double)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Load Average")
                .font(.headline)
            
            HStack(spacing: 20) {
                LoadItem(value: load.load1, label: "1 мин")
                LoadItem(value: load.load5, label: "5 мин")
                LoadItem(value: load.load15, label: "15 мин")
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

@available(iOS 15.0, *)
struct LoadItem: View {
    let value: Double
    let label: String
    
    var color: Color {
        if value > 4 { return .red }
        if value > 2 { return .orange }
        return .green
    }
    
    var body: some View {
        VStack {
            Text(String(format: "%.2f", value))
                .font(.title3)
                .bold()
                .foregroundColor(color)
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

@available(iOS 15.0, *)
struct TopProcessesCard: View {
    let processes: [ProcessInfo]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Top Processes")
                .font(.headline)
            
            ForEach(processes.prefix(10)) { process in
                HStack {
                    Text(process.name)
                        .font(.caption)
                        .lineLimit(1)
                    Spacer()
                    Text("CPU: \(String(format: "%.1f", process.cpu))%")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("MEM: \(String(format: "%.1f", process.memory))%")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

@available(iOS 15.0, *)
struct UsersCard: View {
    let count: Int
    
    var body: some View {
        HStack {
            Image(systemName: "person.fill")
                .foregroundColor(.blue)
            Text("Активных пользователей")
                .font(.headline)
            Spacer()
            Text("\(count)")
                .font(.title2)
                .bold()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

@available(iOS 15.0, *)
struct NetworkCard: View {
    let network: (in: Double, out: Double)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Network Traffic")
                .font(.headline)
            
            HStack(spacing: 20) {
                NetworkItem(icon: "arrow.down", value: network.in, label: "Входящий", color: .green)
                NetworkItem(icon: "arrow.up", value: network.out, label: "Исходящий", color: .blue)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

@available(iOS 15.0, *)
struct NetworkItem: View {
    let icon: String
    let value: Double
    let label: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Text(label)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Text(formatSpeed(value))
                .font(.title3)
                .bold()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func formatSpeed(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_048_576 {
            return String(format: "%.1f MB/s", bytesPerSec / 1_048_576)
        }
        if bytesPerSec >= 1024 {
            return String(format: "%.1f KB/s", bytesPerSec / 1024)
        }
        return String(format: "%.0f B/s", bytesPerSec)
    }
}

@available(iOS 15.0, *)
struct TcpConnectionsCard: View {
    let connections: Int
    
    var body: some View {
        HStack {
            Image(systemName: "network")
                .foregroundColor(.blue)
            Text("TCP Connections")
                .font(.headline)
            Spacer()
            Text("\(connections)")
                .font(.title2)
                .bold()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

@available(iOS 15.0, *)
struct UdpConnectionsCard: View {
    let connections: Int
    
    var body: some View {
        HStack {
            Image(systemName: "dot.radiowaves.left.and.right")
                .foregroundColor(.green)
            Text("UDP Connections")
                .font(.headline)
            Spacer()
            Text("\(connections)")
                .font(.title2)
                .bold()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

@available(iOS 15.0, *)
struct IPv4Card: View {
    let stats: (in: Double, out: Double)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("IPv4 Packets")
                .font(.headline)
            
            HStack(spacing: 20) {
                VStack(alignment: .leading) {
                    Text("Входящие")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(Int(stats.in))/s")
                        .font(.title3)
                        .bold()
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("Исходящие")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(Int(stats.out))/s")
                        .font(.title3)
                        .bold()
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

@available(iOS 15.0, *)
struct DiskSpaceCard: View {
    let spaces: [DiskSpaceInfo]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Disk Space")
                .font(.headline)
            
            ForEach(spaces) { space in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(space.mount)
                            .font(.caption)
                            .bold()
                        Spacer()
                        Text("\(Int(space.used / space.total * 100))%")
                            .font(.caption)
                            .foregroundColor(space.used / space.total > 0.9 ? .red : .secondary)
                    }
                    
                    ProgressView(value: space.used, total: space.total)
                        .progressViewStyle(LinearProgressViewStyle(tint: space.used / space.total > 0.9 ? .red : .blue))
                    
                    HStack {
                        Text("Использовано: \(formatBytes(space.used))")
                        Spacer()
                        Text("Всего: \(formatBytes(space.total))")
                    }
                    .font(.caption2)
                    .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private func formatBytes(_ bytes: Double) -> String {
        let gb = bytes / 1_073_741_824
        if gb >= 1 {
            return String(format: "%.1f GB", gb)
        }
        let mb = bytes / 1_048_576
        return String(format: "%.0f MB", mb)
    }
}

@available(iOS 15.0, *)
struct DiskIOCard: View {
    let io: (read: Double, write: Double)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Disk I/O")
                .font(.headline)
            
            HStack(spacing: 20) {
                VStack(alignment: .leading) {
                    HStack {
                        Image(systemName: "arrow.down.circle")
                            .foregroundColor(.green)
                        Text("Чтение")
                            .font(.caption)
                    }
                    Text(formatSpeed(io.read))
                        .font(.title3)
                        .bold()
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    HStack {
                        Text("Запись")
                            .font(.caption)
                        Image(systemName: "arrow.up.circle")
                            .foregroundColor(.blue)
                    }
                    Text(formatSpeed(io.write))
                        .font(.title3)
                        .bold()
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private func formatSpeed(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_048_576 {
            return String(format: "%.1f MB/s", bytesPerSec / 1_048_576)
        }
        if bytesPerSec >= 1024 {
            return String(format: "%.1f KB/s", bytesPerSec / 1024)
        }
        return String(format: "%.0f B/s", bytesPerSec)
    }
}

@available(iOS 15.0, *)
struct UptimeCard: View {
    let uptime: Double
    
    var body: some View {
        HStack {
            Image(systemName: "clock")
                .foregroundColor(.blue)
            Text("Uptime")
                .font(.headline)
            Spacer()
            Text(formatUptime(uptime))
                .font(.title3)
                .bold()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private func formatUptime(_ seconds: Double) -> String {
        let days = Int(seconds) / 86400
        let hours = (Int(seconds) % 86400) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        
        if days > 0 {
            return "\(days)d \(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
}

@available(iOS 15.0, *)
struct InterruptsCard: View {
    let interrupts: Double
    
    var body: some View {
        HStack {
            Image(systemName: "bolt.fill")
                .foregroundColor(.yellow)
            Text("Interrupts")
                .font(.headline)
            Spacer()
            Text("\(Int(interrupts))/s")
                .font(.title3)
                .bold()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

@available(iOS 15.0, *)
struct SoftirqsCard: View {
    let softirqs: Double
    
    var body: some View {
        HStack {
            Image(systemName: "bolt.horizontal.fill")
                .foregroundColor(.orange)
            Text("SoftIRQs")
                .font(.headline)
            Spacer()
            Text("\(Int(softirqs))/s")
                .font(.title3)
                .bold()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

@available(iOS 15.0, *)
struct SensorsCard: View {
    let sensors: [(name: String, value: Double)]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Temperature Sensors")
                .font(.headline)
            
            ForEach(sensors.indices, id: \.self) { index in
                HStack {
                    Text(sensors[index].name)
                        .font(.caption)
                    Spacer()
                    Text(String(format: "%.1f°C", sensors[index].value))
                        .font(.caption)
                        .bold()
                        .foregroundColor(sensors[index].value > 80 ? .red : sensors[index].value > 60 ? .orange : .green)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

@available(iOS 15.0, *)
struct ApiRequestsCard: View {
    let requests: Double
    
    var body: some View {
        HStack {
            Image(systemName: "arrow.clockwise")
                .foregroundColor(.purple)
            Text("API Requests")
                .font(.headline)
            Spacer()
            Text("\(Int(requests))/s")
                .font(.title3)
                .bold()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}
