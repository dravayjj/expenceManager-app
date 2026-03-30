import SwiftUI
import FirebaseAuth
import GoogleSignIn
import FirebaseCore

struct LoginView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var isLoading = false
    @State private var errorMessage = ""

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Logo
            VStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color.indigo)
                        .frame(width: 80, height: 80)
                    Text("💰")
                        .font(.system(size: 40))
                }

                Text("ExpenseTracker")
                    .font(.system(size: 28, weight: .bold, design: .rounded))

                Text("Track daily spending, set budgets,\nand sync across all your devices.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            .padding(.bottom, 48)

            // Google Sign In Button
            VStack(spacing: 12) {
                Button {
                    signInWithGoogle()
                } label: {
                    HStack(spacing: 12) {
                        if isLoading {
                            ProgressView()
                                .scaleEffect(0.8)
                        } else {
                            Image(systemName: "globe")
                                .font(.system(size: 18))
                        }
                        Text(isLoading ? "Signing in..." : "Continue with Google")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(.systemBackground))
                    .foregroundColor(.primary)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color(.systemGray4), lineWidth: 1.5)
                    )
                    .cornerRadius(14)
                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                }
                .disabled(isLoading)

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 32)

            Spacer()

            // Footer
            HStack(spacing: 4) {
                Image(systemName: "lock.fill")
                    .font(.caption2)
                Text("Your data is private and synced securely")
                    .font(.caption)
            }
            .foregroundColor(.secondary)
            .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
    }

    func signInWithGoogle() {
        guard let clientID = FirebaseApp.app()?.options.clientID else { return }
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config

        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else { return }

        isLoading = true
        errorMessage = ""

        GIDSignIn.sharedInstance.signIn(withPresenting: rootVC) { result, error in
            isLoading = false
            if  error != nil {
                errorMessage = "Sign in failed. Please try again."
                return
            }
            guard let user = result?.user,
                  let idToken = user.idToken?.tokenString else {
                errorMessage = "Could not get credentials."
                return
            }
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: user.accessToken.tokenString
            )
            Auth.auth().signIn(with: credential) { _, error in
                if error != nil {
                    errorMessage = "Firebase sign in failed."
                }
            }
        }
    }
}
