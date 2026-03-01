import SwiftUI

@available(iOS 15.0, *)
struct EducationView: View {
    @State private var selectedSection = 0
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Hero section with animation
                    HeroSection()
                    
                    // Section selector
                    Picker("Раздел", selection: $selectedSection) {
                        Text("Что такое DDoS").tag(0)
                        Text("Типы атак").tag(1)
                        Text("Признаки").tag(2)
                        Text("Защита").tag(3)
                        Text("Метрики").tag(4)
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)
                    
                    // Content based on selection
                    Group {
                        switch selectedSection {
                        case 0:
                            WhatIsDDoSSection()
                        case 1:
                            AttackTypesSection()
                        case 2:
                            IndicatorsSection()
                        case 3:
                            ProtectionSection()
                        case 4:
                            MetricsSection()
                        default:
                            WhatIsDDoSSection()
                        }
                    }
                    .padding(.horizontal)
                    .animation(.easeInOut, value: selectedSection)
                }
                .padding(.vertical)
            }
            .navigationTitle("Образование")
            .navigationBarTitleDisplayMode(.large)
            .background(Color(.systemGroupedBackground))
        }
    }
}

// MARK: - Hero Section

@available(iOS 15.0, *)
struct HeroSection: View {
    @State private var isAnimating = false
    @State private var attackWaveOffset: CGFloat = 0
    @State private var shieldPulse = false
    
    var body: some View {
        ZStack {
            // Animated background
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.1, green: 0.15, blue: 0.3),
                            Color(red: 0.2, green: 0.1, blue: 0.25)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(height: 200)
            
            // Attack waves animation
            ForEach(0..<5) { i in
                AttackWave(index: i, offset: attackWaveOffset)
            }
            
            // Shield with pulse
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.3))
                    .frame(width: 120, height: 120)
                    .scaleEffect(shieldPulse ? 1.2 : 1.0)
                    .opacity(shieldPulse ? 0.5 : 1.0)
                
                Image(systemName: "shield.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.blue, .cyan],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: .blue.opacity(0.5), radius: 10)
            }
            
            // Server icon
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    VStack {
                        Image(systemName: "server.rack")
                            .font(.system(size: 30))
                            .foregroundColor(.white)
                        Text("Сервер")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding()
                }
            }
            .frame(height: 200)
            
            // Attackers
            HStack {
                VStack(spacing: 10) {
                    ForEach(0..<3) { i in
                        AttackerIcon(delay: Double(i) * 0.2)
                    }
                }
                .padding(.leading)
                Spacer()
            }
            .frame(height: 200)
        }
        .padding(.horizontal)
        .onAppear {
            withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
                attackWaveOffset = 200
            }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                shieldPulse = true
            }
        }
    }
}

@available(iOS 15.0, *)
struct AttackWave: View {
    let index: Int
    let offset: CGFloat
    
    var body: some View {
        Circle()
            .stroke(Color.red.opacity(0.3 - Double(index) * 0.05), lineWidth: 2)
            .frame(width: 50 + CGFloat(index * 40), height: 50 + CGFloat(index * 40))
            .offset(x: -80 + offset * CGFloat(index + 1) / 5)
    }
}

@available(iOS 15.0, *)
struct AttackerIcon: View {
    let delay: Double
    @State private var isVisible = false
    
    var body: some View {
        Image(systemName: "laptopcomputer")
            .font(.system(size: 20))
            .foregroundColor(.red.opacity(0.8))
            .opacity(isVisible ? 1 : 0)
            .offset(x: isVisible ? 0 : -20)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.5).delay(delay)) {
                    isVisible = true
                }
            }
    }
}

// MARK: - What is DDoS Section

@available(iOS 15.0, *)
struct WhatIsDDoSSection: View {
    var body: some View {
        VStack(spacing: 20) {
            InfoCard(
                icon: "exclamationmark.triangle.fill",
                iconColor: .orange,
                title: "DDoS = Distributed Denial of Service",
                description: "Распределенный отказ в обслуживании. Это тип кибератаки, при которой злоумышленники перегружают сервер, сайт или сеть огромным количеством трафика, делая их недоступными для обычных пользователей."
            )
            
            InfoCard(
                icon: "network",
                iconColor: .blue,
                title: "Как это работает?",
                description: "Злоумышленники используют сеть зараженных компьютеров (ботнет), чтобы одновременно отправлять миллионы запросов на целевой сервер. Сервер не справляется с нагрузкой и перестает отвечать."
            )
            
            InfoCard(
                icon: "dollarsign.circle.fill",
                iconColor: .green,
                title: "Последствия",
                description: "• Потеря дохода (простой интернет-магазина)\n• Повреждение репутации\n• Расходы на восстановление\n• Утечка данных (в сложных атаках)\n• Штрафы за нарушение SLA"
            )
            
            // Statistics visualization
            VStack(alignment: .leading, spacing: 12) {
                Text("Статистика DDoS-атак")
                    .font(.headline)
                    .padding(.horizontal)
                
                VStack(spacing: 15) {
                    StatBar(label: "Малый бизнес", value: 43, color: .red)
                    StatBar(label: "Крупные компании", value: 35, color: .orange)
                    StatBar(label: "Гос. учреждения", value: 15, color: .blue)
                    StatBar(label: "Другое", value: 7, color: .gray)
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
            }
            
            InfoCard(
                icon: "chart.line.uptrend.xyaxis",
                iconColor: .purple,
                title: "Тренды 2024",
                description: "• Увеличение мощности атак до 3.47 Tbps\n• Рост продолжительности (средняя атака 50 минут)\n• Использование IoT-устройств в ботнетах\n• Криптовалютные вымогательства\n• Атаки на API и мобильные приложения"
            )
        }
    }
}

@available(iOS 15.0, *)
struct StatBar: View {
    let label: String
    let value: Int
    let color: Color
    @State private var animate = false
    
    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .frame(width: 120, alignment: .leading)
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.gray.opacity(0.2))
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .frame(width: animate ? geometry.size.width * CGFloat(value) / 50 : 0)
                        .animation(.easeOut(duration: 1).delay(0.2), value: animate)
                }
            }
            .frame(height: 20)
            
            Text("\(value)%")
                .font(.caption)
                .bold()
                .frame(width: 40, alignment: .trailing)
        }
        .onAppear {
            animate = true
        }
    }
}

// MARK: - Attack Types Section

@available(iOS 15.0, *)
struct AttackTypesSection: View {
    var body: some View {
        VStack(spacing: 20) {
            AttackTypeCard(
                title: "Volumetric Attacks",
                subtitle: "Объемные атаки",
                icon: "waveform",
                iconColor: .red,
                description: "Цель: Забить весь доступный канал интернета. Самый распространенный тип.",
                examples: [
                    "UDP Flood - отправка UDP-пакетов",
                    "ICMP Flood (Ping of Death) - ping-запросы",
                    "DNS Amplification - усиление через DNS",
                    "NTP Amplification - усиление через NTP"
                ],
                volume: "100 Gbps - 3.47 Tbps"
            )
            
            AttackTypeCard(
                title: "Protocol Attacks",
                subtitle: "Протокольные атаки",
                icon: "network.badge.shield.half.filled",
                iconColor: .orange,
                description: "Цель: Исчерпать ресурсы сервера (CPU, память, соединения).",
                examples: [
                    "SYN Flood - незавершенные TCP-соединения",
                    "Ping of Death - перегрузка ICMP",
                    "Smurf Attack - атака через broadcast",
                    "Fraggle Attack - UDP-версия Smurf"
                ],
                volume: "10k - 10M пакетов/сек"
            )
            
            AttackTypeCard(
                title: "Application Layer",
                subtitle: "Прикладной уровень (L7)",
                icon: "app.badge.checkmark",
                iconColor: .purple,
                description: "Цель: Перегрузить веб-приложение (сложнее обнаружить).",
                examples: [
                    "HTTP Flood - запросы к страницам",
                    "Slowloris - медленные HTTP-запросы",
                    "RUDY - медленная отправка POST-данных",
                    "LOIC/HOIC - инструменты для атак"
                ],
                volume: "1k - 100k запросов/сек"
            )
            
            // Attack vector diagram
            VStack(alignment: .leading, spacing: 12) {
                Text("Векторы атак")
                    .font(.headline)
                    .padding(.horizontal)
                
                VStack(spacing: 10) {
                    AttackVectorRow(name: "TCP", percentage: 65, color: .blue)
                    AttackVectorRow(name: "UDP", percentage: 22, color: .green)
                    AttackVectorRow(name: "ICMP", percentage: 8, color: .orange)
                    AttackVectorRow(name: "Другие", percentage: 5, color: .gray)
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
            }
        }
    }
}

@available(iOS 15.0, *)
struct AttackTypeCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let iconColor: Color
    let description: String
    let examples: [String]
    let volume: String
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(iconColor)
                    .frame(width: 40, height: 40)
                    .background(iconColor.opacity(0.2))
                    .cornerRadius(10)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Text(volume)
                    .font(.caption)
                    .foregroundColor(iconColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(iconColor.opacity(0.1))
                    .cornerRadius(6)
            }
            
            Text(description)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Примеры:")
                        .font(.caption)
                        .bold()
                    
                    ForEach(examples, id: \.self) { example in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "arrow.right.circle.fill")
                                .foregroundColor(iconColor)
                                .font(.caption)
                            Text(example)
                                .font(.caption)
                        }
                    }
                }
                .padding(.top, 8)
            }
            
            Button {
                withAnimation(.easeInOut(duration: 0.3)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    Text(isExpanded ? "Свернуть" : "Подробнее")
                        .font(.caption)
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                }
                .foregroundColor(iconColor)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

@available(iOS 15.0, *)
struct AttackVectorRow: View {
    let name: String
    let percentage: Int
    let color: Color
    @State private var animate = false
    
    var body: some View {
        HStack {
            Text(name)
                .font(.caption)
                .frame(width: 60, alignment: .leading)
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.gray.opacity(0.2))
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .frame(width: animate ? geometry.size.width * CGFloat(percentage) / 100 : 0)
                }
            }
            .frame(height: 24)
            
            Text("\(percentage)%")
                .font(.caption)
                .bold()
                .frame(width: 40, alignment: .trailing)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1).delay(0.3)) {
                animate = true
            }
        }
    }
}

// MARK: - Indicators Section

@available(iOS 15.0, *)
struct IndicatorsSection: View {
    var body: some View {
        VStack(spacing: 20) {
            Text("Как распознать DDoS-атаку?")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            IndicatorCard(
                icon: "tortoise.fill",
                iconColor: .orange,
                title: "Медленная загрузка",
                description: "Сайт открывается в 10-100 раз медленнее обычного. Время отклика сервера резко возрастает."
            )
            
            IndicatorCard(
                icon: "xmark.octagon.fill",
                iconColor: .red,
                title: "Ошибки доступа",
                description: "Частые ошибки 503 Service Unavailable, 504 Gateway Timeout. Сайт недоступен для части пользователей."
            )
            
            IndicatorCard(
                icon: "cpu.fill",
                iconColor: .purple,
                title: "Высокая загрузка CPU",
                description: "CPU сервера загружен на 90-100% без объяснимой причины. Необычная активность процессов."
            )
            
            IndicatorCard(
                icon: "network.badge.shield.half.filled",
                iconColor: .blue,
                title: "Аномальный трафик",
                description: "Резкий всплеск входящего трафика. Много запросов с одних IP или подсетей. Необычные User-Agent."
            )
            
            IndicatorCard(
                icon: "memorychip.fill",
                iconColor: .green,
                title: "Исчерпание памяти",
                description: "RAM заполнена на 95%+. Рост числа TCP-соединений в состоянии SYN_RECV или TIME_WAIT."
            )
            
            // Warning signs animation
            VStack(alignment: .leading, spacing: 12) {
                Text("🚨 Тревожные сигналы")
                    .font(.headline)
                
                WarningGrid()
            }
        }
    }
}

@available(iOS 15.0, *)
struct IndicatorCard: View {
    let icon: String
    let iconColor: Color
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(iconColor)
                .frame(width: 44, height: 44)
                .background(iconColor.opacity(0.2))
                .cornerRadius(10)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .bold()
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

@available(iOS 15.0, *)
struct WarningGrid: View {
    let warnings = [
        ("Запросы", "10x норма", Color.red),
        ("CPU", ">90%", Color.orange),
        ("RAM", ">95%", Color.purple),
        ("Сеть", "Перегрузка", Color.blue),
        ("Ошибки", "503/504", Color.red),
        ("Соединения", ">10k", Color.green)
    ]
    
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(warnings, id: \.0) { warning in
                VStack(spacing: 4) {
                    Text(warning.0)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(warning.1)
                        .font(.caption)
                        .bold()
                        .foregroundColor(warning.2)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(Color(.tertiarySystemBackground))
                .cornerRadius(8)
            }
        }
    }
}

// MARK: - Protection Section

@available(iOS 15.0, *)
struct ProtectionSection: View {
    var body: some View {
        VStack(spacing: 20) {
            InfoCard(
                icon: "shield.fill",
                iconColor: .green,
                title: "Методы защиты от DDoS",
                description: "Комплексный подход к защите включает несколько уровней безопасности."
            )
            
            ProtectionStepCard(
                number: 1,
                title: "Мониторинг трафика",
                description: "Непрерывный анализ входящего трафика для выявления аномалий. Используйте Netdata, Grafana, Zabbix.",
                icon: "chart.line.uptrend.xyaxis"
            )
            
            ProtectionStepCard(
                number: 2,
                title: "Rate Limiting",
                description: "Ограничение количества запросов с одного IP. Настройка nginx: limit_req_zone, limit_req.",
                icon: "speedometer"
            )
            
            ProtectionStepCard(
                number: 3,
                title: "Web Application Firewall",
                description: "WAF фильтрует вредоносный трафик. Рекомендуется: Cloudflare, AWS WAF, ModSecurity.",
                icon: "network.badge.shield.half.filled"
            )
            
            ProtectionStepCard(
                number: 4,
                title: "CDN и кэширование",
                description: "Распределение нагрузки через CDN. Кэширование статического контента снижает нагрузку на сервер.",
                icon: "globe"
            )
            
            ProtectionStepCard(
                number: 5,
                title: "Масштабирование",
                description: "Автоматическое масштабирование инфраструктуры. Load Balancer распределяет трафик между серверами.",
                icon: "arrow.up.arrow.down"
            )
            
            // Best practices
            VStack(alignment: .leading, spacing: 12) {
                Text("✅ Лучшие практики")
                    .font(.headline)
                
                VStack(alignment: .leading, spacing: 10) {
                    BestPracticeRow(text: "Регулярные бэкапы данных")
                    BestPracticeRow(text: "Обновление ПО и патчей безопасности")
                    BestPracticeRow(text: "Скрытие реального IP сервера")
                    BestPracticeRow(text: "Использование fail2ban для блокировки")
                    BestPracticeRow(text: "Настройка SYN cookies")
                    BestPracticeRow(text: "Ограничение размера ICMP")
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
            }
        }
    }
}

@available(iOS 15.0, *)
struct ProtectionStepCard: View {
    let number: Int
    let title: String
    let description: String
    let icon: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Number badge
            Text("\(number)")
                .font(.title3)
                .bold()
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(
                    LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(10)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: icon)
                        .foregroundColor(.blue)
                    Text(title)
                        .font(.subheadline)
                        .bold()
                }
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

@available(iOS 15.0, *)
struct BestPracticeRow: View {
    let text: String
    
    var body: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
            Text(text)
                .font(.caption)
            Spacer()
        }
    }
}

// MARK: - Metrics Section

@available(iOS 15.0, *)
struct MetricsSection: View {
    var body: some View {
        VStack(spacing: 20) {
            InfoCard(
                icon: "chart.bar.fill",
                iconColor: .blue,
                title: "Ключевые метрики для мониторинга",
                description: "Отслеживайте эти показатели для раннего обнаружения атаки."
            )
            
            // Metrics categories
            MetricsCategoryCard(
                title: "Сетевые метрики",
                icon: "network",
                iconColor: .blue,
                metrics: [
                    "Входящий трафик (MB/s)",
                    "Исходящий трафик (MB/s)",
                    "Количество пакетов/сек",
                    "TCP-соединения (всего)",
                    "UDP-пакеты/сек",
                    "SYN-запросы/сек",
                    "ICMP-запросы/сек"
                ]
            )
            
            MetricsCategoryCard(
                title: "Системные метрики",
                icon: "cpu",
                iconColor: .orange,
                metrics: [
                    "Загрузка CPU (%)",
                    "Использование RAM (%)",
                    "Swap usage (%)",
                    "Load Average (1/5/15 мин)",
                    "Количество процессов",
                    "Interrupts/сек",
                    "Context switches/сек"
                ]
            )
            
            MetricsCategoryCard(
                title: "Веб-сервер",
                icon: "server.rack",
                iconColor: .green,
                metrics: [
                    "HTTP-запросы/сек",
                    "Коды ответов (200, 404, 503)",
                    "Время отклика (ms)",
                    "Активные соединения",
                    "Ошибки 5xx/мин",
                    "Request queue depth",
                    "SSL handshake time"
                ]
            )
            
            MetricsCategoryCard(
                title: "База данных",
                icon: "cylinder.split.1x2",
                iconColor: .purple,
                metrics: [
                    "Queries/сек",
                    "Slow queries (>1s)",
                    "Active connections",
                    "Lock wait time",
                    "Cache hit ratio",
                    "Replication lag",
                    "Deadlocks/час"
                ]
            )
            
            // Threshold recommendations
            VStack(alignment: .leading, spacing: 12) {
                Text("📊 Рекомендуемые пороги")
                    .font(.headline)
                
                VStack(spacing: 10) {
                    EducationThresholdRow(metric: "CPU Usage", warning: "70%", critical: "90%")
                    EducationThresholdRow(metric: "RAM Usage", warning: "75%", critical: "95%")
                    EducationThresholdRow(metric: "Load Average", warning: ">2", critical: ">4")
                    EducationThresholdRow(metric: "Response Time", warning: "1s", critical: "3s")
                    EducationThresholdRow(metric: "Error Rate", warning: "5%", critical: "15%")
                    EducationThresholdRow(metric: "Connections", warning: "1000", critical: "5000")
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
            }
        }
    }
}

@available(iOS 15.0, *)
struct MetricsCategoryCard: View {
    let title: String
    let icon: String
    let iconColor: Color
    let metrics: [String]
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(iconColor)
                    .frame(width: 40, height: 40)
                    .background(iconColor.opacity(0.2))
                    .cornerRadius(10)
                
                Text(title)
                    .font(.headline)
                
                Spacer()
                
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .foregroundColor(.secondary)
            }
            
            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(metrics, id: \.self) { metric in
                        HStack {
                            Image(systemName: "chart.line.uptrend.xyaxis")
                                .font(.caption)
                                .foregroundColor(iconColor)
                            Text(metric)
                                .font(.caption)
                        }
                    }
                }
                .padding(.top, 8)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.3)) {
                isExpanded.toggle()
            }
        }
    }
}

@available(iOS 15.0, *)
struct EducationThresholdRow: View {
    let metric: String
    let warning: String
    let critical: String
    
    var body: some View {
        HStack {
            Text(metric)
                .font(.caption)
            Spacer()
            HStack(spacing: 12) {
                Label(warning, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundColor(.orange)
                Label(critical, systemImage: "xmark.octagon")
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
    }
}

// MARK: - Reusable Components

@available(iOS 15.0, *)
struct InfoCard: View {
    let icon: String
    let iconColor: Color
    let title: String
    let description: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(iconColor)
                
                Text(title)
                    .font(.headline)
                
                Spacer()
            }
            
            Text(description)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

// MARK: - Preview

@available(iOS 15.0, *)
struct EducationView_Previews: PreviewProvider {
    static var previews: some View {
        EducationView()
    }
}
