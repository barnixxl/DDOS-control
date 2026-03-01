import Foundation
import Combine

class SiteConfigStore: ObservableObject {
    static let shared = SiteConfigStore()
    
    private let userDefaultsKey = "siteConfigurations"
    
    @Published var configurations: [SiteConfiguration] = []
    @Published var activeConfiguration: SiteConfiguration?
    
    private init() {
        loadConfigurations()
    }
    
    func loadConfigurations() {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey) else {
            configurations = []
            return
        }
        
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            configurations = try decoder.decode([SiteConfiguration].self, from: data)
            
            if let active = configurations.first(where: { $0.isActive }) {
                activeConfiguration = active
            }
        } catch {
            print("Error loading configurations: \(error)")
            configurations = []
        }
    }
    
    func saveConfigurations() {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(configurations)
            UserDefaults.standard.set(data, forKey: userDefaultsKey)
        } catch {
            print("Error saving configurations: \(error)")
        }
    }
    
    func addConfiguration(_ config: SiteConfiguration) {
        configurations.append(config)
        if config.isActive {
            setActiveConfiguration(config)
        }
        saveConfigurations()
    }
    
    func updateConfiguration(_ config: SiteConfiguration) {
        if let index = configurations.firstIndex(where: { $0.id == config.id }) {
            configurations[index] = config
            if config.isActive {
                activeConfiguration = config
            }
            saveConfigurations()
        }
    }
    
    func deleteConfiguration(_ config: SiteConfiguration) {
        configurations.removeAll { $0.id == config.id }
        if activeConfiguration?.id == config.id {
            activeConfiguration = configurations.first
        }
        saveConfigurations()
    }
    
    func setActiveConfiguration(_ config: SiteConfiguration) {
        configurations = configurations.map { c in
            var updated = c
            updated.isActive = c.id == config.id
            return updated
        }
        activeConfiguration = config
        saveConfigurations()
    }
    
    func updateLastChecked(for config: SiteConfiguration) {
        if let index = configurations.firstIndex(where: { $0.id == config.id }) {
            configurations[index].lastChecked = Date()
            saveConfigurations()
        }
    }
}
