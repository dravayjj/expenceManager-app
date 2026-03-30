import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import Combine

// MARK: - Auth Manager
class AuthManager: ObservableObject {
    @Published var isLoggedIn = false
    @Published var currentUser: User? = nil
    @Published var dataStore = ExpenseDataStore()

    private var handle: AuthStateDidChangeListenerHandle?

    init() {
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            DispatchQueue.main.async {
                self?.currentUser = user
                self?.isLoggedIn = user != nil
                if let user = user {
                    self?.dataStore.startListening(userId: user.uid)
                    self?.saveUserProfile(user)
                } else {
                    self?.dataStore.stopListening()
                }
            }
        }
    }

    deinit {
        if let handle = handle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }

    func signOut() {
        try? Auth.auth().signOut()
    }

    private func saveUserProfile(_ user: User) {
        let db = Firestore.firestore()
        db.collection("users").document(user.uid).setData([
            "name": user.displayName ?? "Unknown",
            "email": user.email ?? "",
            "lastSeen": ISO8601DateFormatter().string(from: Date())
        ], merge: true)
    }
}
