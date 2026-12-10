//
//  LoginView.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 22/07/26.
//

import SwiftUI
import FirebaseMessaging




struct LoginView: View {

    /// Called once the user is logged in and a token has been saved.
    var onLoginSuccess: () -> Void

    @State private var email = ""
    @State private var password = ""
    @State private var emailError: String? = nil
    @State private var passwordError: String? = nil

    @StateObject private var loginVM = LoginViewModel()
    @StateObject private var fcmVM = FCMViewModel()
    @State private var showOfflineAlert = false

    @State private var showForgotPassword = false

    var body: some View {
        ZStack {
            VStack(alignment: .leading) {

                // MARK: Email
                Text("Email")
                    .font(.custom("Inter18pt-SemiBold", size: 16))
                    .foregroundColor(Color.white)
                    .padding(.bottom, 10)

                CustomTextField(
                    text: $email,
                    placeholder: "Enter your email",
                    prefixImage: "mailbox",
                    keyboardType: .emailAddress,
                    textContentType: .emailAddress
                )
                .padding(.bottom, 10)

                if let emailError {
                    errorText(emailError)
                }

                Spacer()
                    .frame(height: 10)

                // MARK: Password
                Text("Password")
                    .font(.custom("Inter18pt-SemiBold", size: 16))
                    .foregroundColor(Color.white)
                    .padding(.bottom, 10)

                PasswordField(
                    text: $password,
                    placeholder: "Enter your password",
                    contentType: .password
                )
                .padding(.bottom, 10)

                if let passwordError {
                    errorText(passwordError)
                }

                // MARK: Forgot Password
                HStack {
                    Spacer()

                    Button {
                        showForgotPassword = true
                    } label: {
                        Text("Forgot Password?")
                            .font(.custom("Inter18pt-SemiBold", size: 14))
                            .foregroundColor(.white.opacity(0.8))
                            .underline()
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)

                PrimaryButton(title: "Login") {
                    handleLoginTap()
                }
                .padding(.top, 20)
            }

            // Loader Overlay
            if loginVM.isLoading {
                ZStack {
                    Color.black.opacity(0.4)
                        .ignoresSafeArea()

                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)
                }
            }
        }
        // Email already typed on the login screen is carried over
        .sheet(isPresented: $showForgotPassword) {
            ForgotPasswordView(email: email.trimmingCharacters(in: .whitespaces))
                .presentationDragIndicator(.visible)
        }
        .onChange(of: loginVM.isOffline) { offline in
            if offline {
                showOfflineAlert = true
            }
        }
        .onChange(of: fcmVM.isOffline) { offline in
            if offline {
                showOfflineAlert = true
            }
        }
        .alert("No Internet Connection", isPresented: $showOfflineAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Please check your internet connection and try again.")
        }

        // MARK: Logged in
        .onChange(of: loginVM.isLoginSuccessful) { success in
            guard success else { return }

            completeLogin(
                token: loginVM.loginResponse?.data.token,
                userName: loginVM.loginResponse?.data.user.name
            )
        }
        .alert(
            "Error",
            isPresented: Binding(
                get: { loginVM.errorMessage != nil },
                set: { _ in loginVM.errorMessage = nil }
            )
        ) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(loginVM.errorMessage ?? "")
        }
    }

    // MARK: - Helpers

    private func errorText(_ message: String) -> some View {
        Text(message)
            .font(.custom("Inter18pt-Regular", size: 12))
            .foregroundColor(.red)
    }

    /// Saves the token + user name, registers the FCM token,
    /// then hands over to SessionManager via onLoginSuccess.
    private func completeLogin(token: String?, userName: String?) {

        if let token {

            UserDefaults.standard.set(token, forKey: "accessToken")
            UserDefaults.standard.set(userName, forKey: "loginUserName")
            print("✅ Access Token Saved")

            if let fcmToken = Messaging.messaging().fcmToken {

                print("📲 FCM Token: \(fcmToken)")
                fcmVM.saveFCMToken(fcmToken)

            } else {

                print("⚠️ FCM Token not available.")
            }
        }

        onLoginSuccess()
    }

    private func handleLoginTap() {

        emailError = nil
        passwordError = nil

        let trimmedEmail = email.trimmingCharacters(in: .whitespaces)

        guard Validators.isValidEmail(trimmedEmail) else {
            emailError = "Please enter a valid email address."
            return
        }

        guard !password.isEmpty else {
            passwordError = "Please enter your password."
            return
        }

        let request = EmailLoginReqModel(
            email: trimmedEmail,
            password: password
        )

        loginVM.loginWithEmail(emailLoginReqModel: request)
    }
}

//#Preview {
//    LoginView()
//}
