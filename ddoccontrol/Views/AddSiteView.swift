import SwiftUI
import Combine

@available(iOS 15.0, *)
struct AddSiteView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var configStore = SiteConfigStore.shared
    
    @State private var name: String = ""
    @State private var serverIP: String = ""
    @State private var serverPort: String = "80"
    @State private var useHTTPS: Bool = false
    @State private var apiPort: String = "19999"
    @State private var apiPath: String = ""
    @State private var logPath: String = ""
    @State private var syslogServer: String = ""
    @State private var syslogPort: String = "514"
    @State private var apiKey: String = ""
    
    @State private var cpuWarning: String = "70"
    @State private var cpuCritical: String = "90"
    @State private var memoryWarning: String = "75"
    @State private var memoryCritical: String = "95"
    @State private var responseTimeWarning: String = "1000"
    @State private var responseTimeCritical: String = "3000"
    @State private var errorRateWarning: String = "5"
    @State private var errorRateCritical: String = "15"
    @State private var requestsPerMinuteWarning: String = "1000"
    @State private var diskUsageWarning: String = "80"
    @State private var diskUsageCritical: String = "95"
    @State private var detectionSensitivity: String = "50"
    
    @State private var monitorInterval: String = "5000"
    
    @State private var isConnecting: Bool = false
    @State private var connectionResult: ConnectionResult?
    @State private var showAdvanced: Bool = false
    @State private var showThresholds: Bool = false
    
    var editingConfig: SiteConfiguration?
    
    enum ConnectionResult {
        case success(String)
        case failure(String)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Название сайта")) {
                    TextField("Например: My Production Server", text: $name)
                }
                
                Section(header: Text("Базовые настройки сервера")) {
                    HStack {
                        Text("IP сервера")
                            .frame(width: 100, alignment: .leading)
                        TextField("192.168.1.100 или domain.com", text: $serverIP)
                            .autocorrectionDisabled()
                            .autocapitalization(.none)
                    }
                    
                    HStack {
                        Text("Порт сервера")
                            .frame(width: 100, alignment: .leading)
                        TextField("80", text: $serverPort)
                            .keyboardType(.numberPad)
                            .frame(width: 80)
                    }
                    
                    Toggle("HTTPS", isOn: $useHTTPS)
                }
                
                Section(header: Text("API мониторинга"), footer: Text(useHTTPS ? "Для HTTPS используйте порт 443 (стандартный)" : "Для HTTP используйте порт 19999 (Netdata)")) {
                    HStack {
                        Text("Порт API")
                            .frame(width: 100, alignment: .leading)
                        TextField(useHTTPS ? "443 (HTTPS)" : "19999", text: $apiPort)
                            .keyboardType(.numberPad)
                            .frame(width: 80)
                            .onChange(of: useHTTPS) { _, newValue in
                                if newValue && apiPort == "19999" {
                                    apiPort = "443"
                                } else if !newValue && apiPort == "443" {
                                    apiPort = "19999"
                                }
                            }
                    }
                    
                    HStack {
                        Text("Путь API")
                            .frame(width: 100, alignment: .leading)
                        TextField("/ (пусто = корень)", text: $apiPath)
                            .autocorrectionDisabled()
                            .autocapitalization(.none)
                    }
                    
                    HStack {
                        Text("API ключ")
                            .frame(width: 100, alignment: .leading)
                        TextField("Опционально", text: $apiKey)
                            .autocorrectionDisabled()
                            .autocapitalization(.none)
                    }
                }
                
                Section(header: Text("Доступ к логам (опционально)")) {
                    HStack {
                        Text("Путь к логам")
                            .frame(width: 100, alignment: .leading)
                        TextField("/var/log/nginx/", text: $logPath)
                            .autocorrectionDisabled()
                            .autocapitalization(.none)
                    }
                    
                    HStack {
                        Text("Syslog IP")
                            .frame(width: 100, alignment: .leading)
                        TextField("IP сервера", text: $syslogServer)
                            .autocorrectionDisabled()
                            .autocapitalization(.none)
                    }
                    
                    HStack {
                        Text("Syslog порт")
                            .frame(width: 100, alignment: .leading)
                        TextField("514", text: $syslogPort)
                            .keyboardType(.numberPad)
                            .frame(width: 80)
                    }
                }
                
                DisclosureGroup(isExpanded: $showThresholds) {
                    Section(header: Text("CPU")) {
                        ThresholdRow(label: "Предупреждение %", value: $cpuWarning)
                        ThresholdRow(label: "Критично %", value: $cpuCritical)
                    }
                    
                    Section(header: Text("Память")) {
                        ThresholdRow(label: "Предупреждение %", value: $memoryWarning)
                        ThresholdRow(label: "Критично %", value: $memoryCritical)
                    }
                    
                    Section(header: Text("Время отклика")) {
                        ThresholdRow(label: "Предупреждение мс", value: $responseTimeWarning)
                        ThresholdRow(label: "Критично мс", value: $responseTimeCritical)
                    }
                    
                    Section(header: Text("Ошибки и трафик")) {
                        ThresholdRow(label: "Ошибки % (предупр.)", value: $errorRateWarning)
                        ThresholdRow(label: "Ошибки % (критич.)", value: $errorRateCritical)
                        ThresholdRow(label: "Запросов/мин (предупр.)", value: $requestsPerMinuteWarning)
                    }
                    
                    Section(header: Text("Диск")) {
                        ThresholdRow(label: "Использование % (предупр.)", value: $diskUsageWarning)
                        ThresholdRow(label: "Использование % (критич.)", value: $diskUsageCritical)
                    }
                    
                    Section(header: Text("Детекция угроз")) {
                        HStack {
                            Text("Чувствительность (1-100)")
                            Spacer()
                            TextField("", text: $detectionSensitivity)
                                .keyboardType(.numberPad)
                                .frame(width: 80)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "slider.horizontal.3")
                        Text("Пороговые значения")
                        Spacer()
                        Image(systemName: showThresholds ? "chevron.up" : "chevron.down")
                            .foregroundColor(.secondary)
                    }
                }
                
                Section(header: Text("Интервал проверки")) {
                    HStack {
                        Text("Каждые (мс)")
                        Spacer()
                        TextField("5000", text: $monitorInterval)
                            .keyboardType(.numberPad)
                            .frame(width: 80)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                if let result = connectionResult {
                    Section {
                        switch result {
                        case .success(let msg):
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                Text(msg)
                                    .foregroundColor(.green)
                            }
                        case .failure(let msg):
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.red)
                                    Text(msg)
                                        .foregroundColor(.red)
                                }
                                
                                Button {
                                    saveConfiguration()
                                } label: {
                                    Text("Сохранить без проверки")
                                        .font(.caption)
                                }
                                .foregroundColor(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle(editingConfig == nil ? "Добавить сайт" : "Редактировать")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isConnecting {
                        ProgressView()
                    } else {
                        Button("Сохранить") {
                            testConnection()
                        }
                        .disabled(name.isEmpty || serverIP.isEmpty)
                    }
                }
            }
        }
        .onAppear {
            if let config = editingConfig {
                loadConfiguration(config)
            }
        }
    }
    
    private func loadConfiguration(_ config: SiteConfiguration) {
        name = config.name
        serverIP = config.serverIP
        serverPort = String(config.serverPort)
        useHTTPS = config.useHTTPS
        apiPort = String(config.apiPort)
        apiPath = config.apiPath
        logPath = config.logPath
        syslogServer = config.syslogServer
        syslogPort = String(config.syslogPort)
        apiKey = config.apiKey
        
        cpuWarning = String(config.thresholds.cpuWarning)
        cpuCritical = String(config.thresholds.cpuCritical)
        memoryWarning = String(config.thresholds.memoryWarning)
        memoryCritical = String(config.thresholds.memoryCritical)
        responseTimeWarning = String(config.thresholds.responseTimeWarning)
        responseTimeCritical = String(config.thresholds.responseTimeCritical)
        errorRateWarning = String(config.thresholds.errorRateWarning)
        errorRateCritical = String(config.thresholds.errorRateCritical)
        requestsPerMinuteWarning = String(config.thresholds.requestsPerMinuteWarning)
        diskUsageWarning = String(config.thresholds.diskUsageWarning)
        diskUsageCritical = String(config.thresholds.diskUsageCritical)
        detectionSensitivity = String(config.thresholds.detectionSensitivity)
        
        monitorInterval = String(config.monitorInterval)
    }
    
    private func testConnection() {
        isConnecting = true
        connectionResult = nil
        
        let config = buildConfiguration()
        
        Task {
            let endpoint = config.infoEndpoint
            
            do {
                guard let url = URL(string: endpoint) else {
                    await MainActor.run {
                        connectionResult = .failure("Неверный URL")
                        isConnecting = false
                    }
                    return
                }
                
                var request = URLRequest(url: url)
                request.timeoutInterval = 20
                request.httpMethod = "GET"
                
                if !apiKey.isEmpty {
                    request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                }
                
                let (data, response) = try await URLSession.shared.data(for: request)
                
                if let httpResponse = response as? HTTPURLResponse {
                    if httpResponse.statusCode == 200 {
                        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                           let version = json["version"] as? String {
                            await MainActor.run {
                                connectionResult = .success("Подключено! Netdata \(version)")
                                saveConfiguration()
                                isConnecting = false
                            }
                            return
                        }
                        await MainActor.run {
                            connectionResult = .success("Подключение успешно!")
                            saveConfiguration()
                            isConnecting = false
                        }
                        return
                    }
                    await MainActor.run {
                        connectionResult = .failure("Статус: \(httpResponse.statusCode)")
                        isConnecting = false
                    }
                    return
                }
            } catch {
                await MainActor.run {
                    connectionResult = .failure("Ошибка: \(error.localizedDescription)")
                    isConnecting = false
                }
                return
            }
        }
    }
    
    private func buildConfiguration() -> SiteConfiguration {
        let thresholds = MonitoringThresholds(
            cpuWarning: Int(cpuWarning) ?? 70,
            cpuCritical: Int(cpuCritical) ?? 90,
            memoryWarning: Int(memoryWarning) ?? 75,
            memoryCritical: Int(memoryCritical) ?? 95,
            responseTimeWarning: Int(responseTimeWarning) ?? 1000,
            responseTimeCritical: Int(responseTimeCritical) ?? 3000,
            errorRateWarning: Int(errorRateWarning) ?? 5,
            errorRateCritical: Int(errorRateCritical) ?? 15,
            requestsPerMinuteWarning: Int(requestsPerMinuteWarning) ?? 1000,
            diskUsageWarning: Int(diskUsageWarning) ?? 80,
            diskUsageCritical: Int(diskUsageCritical) ?? 95,
            detectionSensitivity: Int(detectionSensitivity) ?? 50
        )
        
        return SiteConfiguration(
            name: name,
            serverIP: serverIP,
            serverPort: Int(serverPort) ?? 80,
            useHTTPS: useHTTPS,
            apiPort: Int(apiPort) ?? 19999,
            apiPath: apiPath,
            logPath: logPath,
            syslogServer: syslogServer,
            syslogPort: Int(syslogPort) ?? 514,
            apiKey: apiKey,
            thresholds: thresholds,
            monitorInterval: Int(monitorInterval) ?? 5000,
            isActive: editingConfig?.isActive ?? configStore.configurations.isEmpty
        )
    }
    
    private func saveConfiguration() {
        var config = buildConfiguration()
        
        if let existing = editingConfig {
            config.id = existing.id
            config.createdAt = existing.createdAt
            configStore.updateConfiguration(config)
        } else {
            configStore.addConfiguration(config)
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            dismiss()
        }
    }
}

@available(iOS 15.0, *)
struct ThresholdRow: View {
    let label: String
    @Binding var value: String
    
    var body: some View {
        HStack {
            Text(label)
            Spacer()
            TextField("", text: $value)
                .keyboardType(.numberPad)
                .frame(width: 80)
                .multilineTextAlignment(.trailing)
        }
    }
}
