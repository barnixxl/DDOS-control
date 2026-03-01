import SwiftUI
import UserNotifications

@available(iOS 15.0, *)
@main
struct ddoccontrolApp: App {
    @State private var showLaunchScreen = true
    @StateObject private var notificationService = NotificationService.shared
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .opacity(showLaunchScreen ? 0 : 1)
                    .onAppear {
                        // Request notification permission after launch screen
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                            notificationService.requestAuthorization()
                        }
                    }
                
                if showLaunchScreen {
                    LaunchScreen {
                        withAnimation(.easeInOut(duration: 0.5)) {
                            showLaunchScreen = false
                        }
                    }
                    .transition(.opacity)
                    .zIndex(1)
                }
            }
        }
    }
}
