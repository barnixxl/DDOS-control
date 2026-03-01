import SwiftUI

@available(iOS 15.0, *)
struct EventLogView: View {
    @StateObject private var eventService = EventLogService.shared
    @State private var selectedSeverity: NotificationSeverity?
    @State private var selectedTimeRange: TimeFilter = .all
    @State private var searchText = ""
    
    enum TimeFilter: String, CaseIterable {
        case all = "Все"
        case hour = "Час"
        case day = "День"
        case week = "Неделя"
        
        var date: Date? {
            switch self {
            case .all: return nil
            case .hour: return Calendar.current.date(byAdding: .hour, value: -1, to: Date())
            case .day: return Calendar.current.date(byAdding: .day, value: -1, to: Date())
            case .week: return Calendar.current.date(byAdding: .day, value: -7, to: Date())
            }
        }
    }
    
    var filteredEvents: [LogEvent] {
        eventService.events.filter { event in
            var match = true
            
            if let severity = selectedSeverity {
                match = match && event.severity == severity
            }
            
            if let startDate = selectedTimeRange.date {
                match = match && event.timestamp >= startDate
            }
            
            if !searchText.isEmpty {
                match = match && (
                    event.title.localizedCaseInsensitiveContains(searchText) ||
                    event.message.localizedCaseInsensitiveContains(searchText)
                )
            }
            
            return match
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Filters
                VStack(spacing: 12) {
                    // Search
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField("Поиск событий...", text: $searchText)
                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(10)
                    .padding(.horizontal)
                    
                    // Severity filter
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterChip(
                                title: "Все",
                                isSelected: selectedSeverity == nil,
                                color: .gray
                            ) {
                                selectedSeverity = nil
                            }
                            
                            ForEach(NotificationSeverity.allCases, id: \.self) { severity in
                                FilterChip(
                                    title: severity.description,
                                    isSelected: selectedSeverity == severity,
                                    color: severity.color
                                ) {
                                    selectedSeverity = severity
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    // Time filter
                    Picker("Время", selection: $selectedTimeRange) {
                        ForEach(TimeFilter.allCases, id: \.self) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)
                }
                .padding(.vertical, 8)
                .background(Color(.systemBackground))
                
                // Events list
                List {
                    if filteredEvents.isEmpty {
                        Section {
                            VStack(spacing: 16) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(.green)
                                Text("Нет событий")
                                    .font(.headline)
                                Text("Все системы работают нормально")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity, minHeight: 200)
                            .listRowBackground(Color.clear)
                        }
                    } else {
                        Section(header: Text("\(filteredEvents.count) событий")) {
                            ForEach(filteredEvents) { event in
                                EventRow(event: event)
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) {
                                            deleteEvent(event)
                                        } label: {
                                            Label("Удалить", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("Журнал событий")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            eventService.events.removeAll()
                            eventService.saveEvents()
                        } label: {
                            Label("Очистить все", systemImage: "trash")
                        }
                        
                        Button {
                            eventService.clearOldEvents(olderThan: 7)
                        } label: {
                            Label("Удалить старше недели", systemImage: "calendar.badge.minus")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }
    
    private func deleteEvent(_ event: LogEvent) {
        eventService.events.removeAll { $0.id == event.id }
        eventService.saveEvents()
    }
}

@available(iOS 15.0, *)
struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? color : Color(.tertiarySystemBackground))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(16)
        }
    }
}

@available(iOS 15.0, *)
struct EventRow: View {
    let event: LogEvent
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                // Severity icon
                Image(systemName: event.severity.icon)
                    .font(.title3)
                    .foregroundColor(event.severity.color)
                    .frame(width: 32, height: 32)
                    .background(event.severity.color.opacity(0.2))
                    .cornerRadius(8)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.title)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    Text(event.timestamp, style: .date)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if isExpanded {
                Text(event.message)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
                    .transition(.opacity)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.2)) {
                isExpanded.toggle()
            }
        }
    }
}

@available(iOS 15.0, *)
struct MetricsChartView: View {
    let siteId: UUID
    @StateObject private var metricsService = MetricsHistoryService.shared
    @State private var selectedMetric: MetricType = .cpu
    @State private var timeRange: TimeRange = .day
    @State private var showAverages = false
    
    enum MetricType: String, CaseIterable {
        case cpu = "CPU"
        case memory = "Memory"
        case network = "Network"
        case load = "Load"
        
        var color: Color {
            switch self {
            case .cpu: return .blue
            case .memory: return .green
            case .network: return .orange
            case .load: return .purple
            }
        }
        
        var icon: String {
            switch self {
            case .cpu: return "cpu"
            case .memory: return "memorychip"
            case .network: return "network"
            case .load: return "gauge"
            }
        }
    }
    
    var history: [MetricDataPoint] {
        metricsService.getHistory(for: siteId, timeRange: timeRange)
    }
    
    var averages: MetricAverages {
        metricsService.getAverageMetrics(for: siteId, timeRange: timeRange)
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Metric selector
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(MetricType.allCases, id: \.self) { metric in
                                MetricTypeButton(
                                    type: metric,
                                    isSelected: selectedMetric == metric
                                ) {
                                    withAnimation {
                                        selectedMetric = metric
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    // Time range selector
                    Picker("Время", selection: $timeRange) {
                        ForEach(TimeRange.allCases, id: \.self) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)
                    
                    // Main chart
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: selectedMetric.icon)
                                .foregroundColor(selectedMetric.color)
                            Text("\(selectedMetric.rawValue) Usage")
                                .font(.headline)
                            Spacer()
                            Button {
                                withAnimation {
                                    showAverages.toggle()
                                }
                            } label: {
                                Image(systemName: showAverages ? "chart.bar.fill" : "chart.bar")
                                    .foregroundColor(selectedMetric.color)
                            }
                        }
                        .padding(.horizontal)
                        
                        if history.isEmpty {
                            VStack(spacing: 16) {
                                Image(systemName: "chart.line.uptrend.xyaxis")
                                    .font(.system(size: 50))
                                    .foregroundColor(.secondary)
                                Text("Нет данных")
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                                Text("Данные появятся после начала мониторинга")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity, minHeight: 200)
                        } else {
                            // Line chart
                            LineChart(
                                data: chartData,
                                color: selectedMetric.color,
                                lineWidth: 2
                            )
                            .frame(height: 200)
                            .padding(.horizontal)
                            
                            // Current value
                            if let current = currentValue {
                                HStack {
                                    Text("Текущее:")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(String(format: "%.1f%@", current, unit))
                                        .font(.title3)
                                        .bold()
                                        .foregroundColor(selectedMetric.color)
                                    Spacer()
                                }
                                .padding(.horizontal)
                            }
                        }
                    }
                    .padding(.vertical, 12)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(16)
                    .padding(.horizontal)
                    
                    // Averages card
                    if showAverages && !history.isEmpty {
                        AveragesCard(averages: averages, metric: selectedMetric)
                            .padding(.horizontal)
                    }
                    
                    // Mini charts grid
                    if !history.isEmpty {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            MiniChartCard(
                                title: "CPU",
                                value: averages.avgCpu,
                                max: averages.maxCpu,
                                color: .blue,
                                data: history.compactMap { $0.cpu }
                            )
                            
                            MiniChartCard(
                                title: "Memory",
                                value: averages.avgMemory,
                                max: averages.maxMemory,
                                color: .green,
                                data: history.compactMap { $0.memory }
                            )
                            
                            MiniChartCard(
                                title: "Network In",
                                value: averages.avgNetworkIn / 1024 / 1024, // MB
                                max: nil,
                                color: .orange,
                                data: history.compactMap { $0.networkIn }
                            )
                            
                            MiniChartCard(
                                title: "Load",
                                value: averages.avgLoad,
                                max: nil,
                                color: .purple,
                                data: history.compactMap { $0.load1 }
                            )
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Графики метрик")
            .navigationBarTitleDisplayMode(.large)
        }
    }
    
    private var chartData: [Double] {
        switch selectedMetric {
        case .cpu:
            return history.compactMap { $0.cpu }
        case .memory:
            return history.compactMap { $0.memory }
        case .network:
            return history.compactMap { ($0.networkIn ?? 0) / 1024 / 1024 } // MB
        case .load:
            return history.compactMap { $0.load1 }
        }
    }
    
    private var currentValue: Double? {
        guard let last = history.last else { return nil }
        switch selectedMetric {
        case .cpu:
            return last.cpu
        case .memory:
            return last.memory
        case .network:
            return (last.networkIn ?? 0) / 1024 / 1024
        case .load:
            return last.load1
        }
    }
    
    private var unit: String {
        switch selectedMetric {
        case .cpu, .memory:
            return "%"
        case .network:
            return " MB/s"
        case .load:
            return ""
        }
    }
}

@available(iOS 15.0, *)
struct MetricTypeButton: View {
    let type: MetricsChartView.MetricType
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: type.icon)
                    .font(.title2)
                Text(type.rawValue)
                    .font(.caption)
            }
            .frame(width: 70, height: 70)
            .background(isSelected ? type.color : Color(.tertiarySystemBackground))
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(12)
        }
    }
}

@available(iOS 15.0, *)
struct LineChart: View {
    let data: [Double]
    let color: Color
    let lineWidth: CGFloat
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Grid lines
                VStack(spacing: 0) {
                    ForEach(0..<5) { i in
                        HStack {
                            Text("\(100 - i * 25)%")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .frame(width: 30, alignment: .trailing)
                            
                            Rectangle()
                                .fill(Color.gray.opacity(0.2))
                                .frame(height: 0.5)
                        }
                        
                        if i < 4 {
                            Spacer()
                        }
                    }
                }
                
                // Chart area
                HStack {
                    // Y-axis space
                    Rectangle()
                        .fill(Color.clear)
                        .frame(width: 35)
                    
                    // Chart
                    if data.count > 1 {
                        LineShape(data: data)
                            .stroke(
                                color,
                                style: StrokeStyle(
                                    lineWidth: lineWidth,
                                    lineCap: .round,
                                    lineJoin: .round
                                )
                            )
                            .background(
                                LineShape(data: data)
                                    .fill(color.opacity(0.1))
                            )
                    }
                }
            }
        }
    }
}

struct LineShape: Shape {
    let data: [Double]
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        guard data.count > 1 else { return path }
        
        let maxValue = data.max() ?? 1
        let minValue = data.min() ?? 0
        let range = maxValue - minValue
        
        let xStep = rect.width / CGFloat(data.count - 1)
        
        for (index, value) in data.enumerated() {
            let x = CGFloat(index) * xStep
            let y = rect.height - ((value - minValue) / (range == 0 ? 1 : range)) * rect.height
            
            if index == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        
        // Close path for fill
        if let first = data.first, let last = data.last {
            let firstX: CGFloat = 0
            let firstY = rect.height - ((first - minValue) / (range == 0 ? 1 : range)) * rect.height
            let lastX = rect.width
            let lastY = rect.height - ((last - minValue) / (range == 0 ? 1 : range)) * rect.height
            
            path.addLine(to: CGPoint(x: lastX, y: rect.height))
            path.addLine(to: CGPoint(x: 0, y: rect.height))
            path.addLine(to: CGPoint(x: firstX, y: firstY))
        }
        
        return path
    }
}

@available(iOS 15.0, *)
struct AveragesCard: View {
    let averages: MetricAverages
    let metric: MetricsChartView.MetricType
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Статистика за период")
                .font(.headline)
            
            Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 12) {
                switch metric {
                case .cpu:
                    GridRow {
                        StatItem(title: "Среднее", value: String(format: "%.1f%%", averages.avgCpu), color: .blue)
                        StatItem(title: "Максимум", value: String(format: "%.1f%%", averages.maxCpu), color: .red)
                    }
                    GridRow {
                        StatItem(title: "Минимум", value: String(format: "%.1f%%", averages.minCpu), color: .green)
                        StatItem(title: "Размах", value: String(format: "%.1f%%", averages.maxCpu - averages.minCpu), color: .orange)
                    }
                case .memory:
                    GridRow {
                        StatItem(title: "Среднее", value: String(format: "%.1f%%", averages.avgMemory), color: .blue)
                        StatItem(title: "Максимум", value: String(format: "%.1f%%", averages.maxMemory), color: .red)
                    }
                    GridRow {
                        StatItem(title: "Минимум", value: String(format: "%.1f%%", averages.minMemory), color: .green)
                        StatItem(title: "Размах", value: String(format: "%.1f%%", averages.maxMemory - averages.minMemory), color: .orange)
                    }
                case .network:
                    GridRow {
                        StatItem(title: "Входящий", value: String(format: "%.1f MB/s", averages.avgNetworkIn / 1024 / 1024), color: .green)
                        StatItem(title: "Исходящий", value: String(format: "%.1f MB/s", averages.avgNetworkOut / 1024 / 1024), color: .blue)
                    }
                case .load:
                    GridRow {
                        StatItem(title: "Средний load", value: String(format: "%.2f", averages.avgLoad), color: .purple)
                        StatItem(title: "", value: "", color: .clear)
                    }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }
}

@available(iOS 15.0, *)
struct StatItem: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.subheadline)
                .bold()
                .foregroundColor(color)
        }
    }
}

@available(iOS 15.0, *)
struct MiniChartCard: View {
    let title: String
    let value: Double
    let max: Double?
    let color: Color
    let data: [Double]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
            }
            
            Text(String(format: "%.1f%@", value, title.contains("Memory") || title == "CPU" ? "%" : ""))
                .font(.title3)
                .bold()
                .foregroundColor(color)
            
            if data.count > 1 {
                MiniLineChart(data: data, color: color)
                    .frame(height: 40)
            }
        }
        .padding()
        .background(Color(.tertiarySystemBackground))
        .cornerRadius(12)
    }
}

@available(iOS 15.0, *)
struct MiniLineChart: View {
    let data: [Double]
    let color: Color
    
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                guard data.count > 1 else { return }
                
                let maxValue = data.max() ?? 1
                let minValue = data.min() ?? 0
                let range = maxValue - minValue
                let xStep = geometry.size.width / CGFloat(data.count - 1)
                
                for (index, value) in data.enumerated() {
                    let x = CGFloat(index) * xStep
                    let y = geometry.size.height - ((value - minValue) / (range == 0 ? 1 : range)) * geometry.size.height
                    
                    if index == 0 {
                        path.move(to: CGPoint(x: x, y: y))
                    } else {
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
            }
            .stroke(color, lineWidth: 2)
        }
    }
}
