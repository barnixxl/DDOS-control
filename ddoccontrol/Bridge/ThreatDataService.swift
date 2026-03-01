import Foundation
import Combine

@available(iOS 15.0, *)
class ThreatDataService: ObservableObject {
    @Published var events: [ThreatEvent] = []
    @Published var isLoading = false
    
    private var cancellables = Set<AnyCancellable>()
    private var timer: AnyCancellable?

    init() {
        startPolling()
    }

    func startPolling() {
        timer = Timer.publish(every: 10, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.refresh()
            }
        refresh()
    }

    func refresh() {
        isLoading = true
        DispatchQueue.global(qos: .userInitiated).async {
            if let newEvents = CThreatBridge.fetchLatestThreatEvents(count: 10) {
                DispatchQueue.main.async {
                    self.events = newEvents
                    self.isLoading = false
                }
            } else {
                DispatchQueue.main.async {
                    self.isLoading = false
                }
            }
        }
    }
}
