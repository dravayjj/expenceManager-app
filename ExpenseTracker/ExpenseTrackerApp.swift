import SwiftUI
import Firebase
import FirebaseAuth

@main
struct ExpenseTrackerApp: App {
    @StateObject private var authManager = AuthManager()

    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            if authManager.isLoggedIn {
                ContentView()
                    .environmentObject(authManager)
                    .environmentObject(authManager.dataStore)
            } else {
                LoginView()
                    .environmentObject(authManager)
            }
        }
    }
}
