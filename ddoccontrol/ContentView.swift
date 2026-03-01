import SwiftUI

@available(iOS 15.0, *)
struct ContentView: View {
    @StateObject private var configStore = SiteConfigStore.shared
    @State private var showingAddSite = false
    @State private var selectedSite: SiteConfiguration?
    
    var body: some View {
        NavigationView {
            Group {
                if configStore.configurations.isEmpty {
                    EmptySitesView(onAdd: { showingAddSite = true })
                } else {
                    SitesListView(
                        onSelect: { site in
                            selectedSite = site
                        },
                        onAdd: { showingAddSite = true }
                    )
                }
            }
            .navigationTitle("DDoS Control")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    HStack(spacing: 16) {
                        NavigationLink {
                            EducationView()
                        } label: {
                            Image(systemName: "book.fill")
                                .font(.title3)
                                .foregroundColor(.blue)
                        }
                        
                        NavigationLink {
                            EventLogView()
                        } label: {
                            Image(systemName: "list.bullet.rectangle.fill")
                                .font(.title3)
                                .foregroundColor(.orange)
                        }
                    }
                }
                
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddSite = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showingAddSite) {
                AddSiteView()
            }
            .sheet(item: $selectedSite) { site in
                SiteDetailView(site: site)
            }
        }
    }
}

@available(iOS 15.0, *)
struct EmptySitesView: View {
    let onAdd: () -> Void
    
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "shield.checkered")
                .font(.system(size: 80))
                .foregroundColor(.blue.opacity(0.6))
            
            Text("DDoS Control")
                .font(.title)
                .bold()
            
            Text("Добавьте сервер для мониторинга безопасности")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Требования:")
                    .font(.headline)
                
                Label("IP сервера и порты", systemImage: "server.rack")
                Label("API мониторинга (Netdata)", systemImage: "chart.line.uptrend.xyaxis")
                Label("Пороговые значения", systemImage: "slider.horizontal.3")
            }
            .font(.caption)
            .foregroundColor(.secondary)
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
            
            Button {
                onAdd()
            } label: {
                Label("Добавить сервер", systemImage: "plus.circle.fill")
                    .font(.headline)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
            .padding(.top, 8)
        }
    }
}

@available(iOS 15.0, *)
struct SitesListView: View {
    @ObservedObject var configStore = SiteConfigStore.shared
    let onSelect: (SiteConfiguration) -> Void
    let onAdd: () -> Void
    
    @State private var editingSite: SiteConfiguration?
    
    var body: some View {
        List {
            ForEach(configStore.configurations) { config in
                SiteRow(config: config, isActive: config.id == configStore.activeConfiguration?.id)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        onSelect(config)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            configStore.deleteConfiguration(config)
                        } label: {
                            Label("Удалить", systemImage: "trash")
                        }
                        
                        Button {
                            editingSite = config
                        } label: {
                            Label("Изменить", systemImage: "pencil")
                        }
                        .tint(.blue)
                    }
            }
        }
        .listStyle(.insetGrouped)
        .sheet(item: $editingSite) { config in
            AddSiteView(editingConfig: config)
        }
    }
}

@available(iOS 15.0, *)
struct SiteRow: View {
    let config: SiteConfiguration
    let isActive: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: isActive ? "antenna.radiowaves.left.and.right" : "server.rack")
                .font(.title2)
                .foregroundColor(isActive ? .green : .blue)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(config.name)
                        .font(.headline)
                    if isActive {
                        Text("Активен")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.2))
                            .foregroundColor(.green)
                            .cornerRadius(4)
                    }
                }
                
                Text(config.apiBaseURL)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                if config.useHTTPS {
                    Text("HTTPS ✓")
                        .font(.caption2)
                        .foregroundColor(.green)
                }
                
                if let lastChecked = config.lastChecked {
                    Text("Проверка: \(lastChecked.formatted(.relative(presentation: .named)))")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}
