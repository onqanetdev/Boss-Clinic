//
//  SignUpView.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 22/07/26.
//

import SwiftUI
import FirebaseMessaging


struct SignUpView: View {

    /// Called once the user is registered and logged in.
    var onSignUpSuccess: () -> Void

    @State private var fullName = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""

    @State private var signUpPhoneError: String? = nil
    @State private var emailError: String? = nil
    @State private var passwordError: String? = nil
    @State private var confirmPasswordError: String? = nil

    @StateObject private var registerVM = RegisterViewModel()
    @StateObject private var fcmVM = FCMViewModel()
    @State private var showOfflineAlert = false

    private let minimumPasswordLength = 8

    var body: some View {
        ZStack {
            VStack(alignment: .leading) {

                // MARK: Full Name
                Text("Full Name")
                    .font(.custom("Inter18pt-SemiBold", size: 16))
                    .foregroundColor(Color.white)
                    .padding(.bottom, 5)

                CustomTextField(
                    text: $fullName,
                    placeholder: "Enter your full name",
                    prefixImage: "user"
                )
                .padding(.bottom, 5)

                // MARK: Phone
                Text("Phone")
                    .font(.custom("Inter18pt-SemiBold", size: 16))
                    .foregroundColor(Color.white)
                    .padding(.bottom, 5)

                CustomTextField(
                    text: $phone,
                    placeholder: "Enter your phone",
                    prefixImage: "telephone",
                    keyboardType: .phonePad,
                    textContentType: .telephoneNumber
                )
                .onChange(of: phone) { newValue in
                    phone = String(newValue.filter(\.isNumber).prefix(10))
                }
                .padding(.bottom, 5)

                if let signUpPhoneError {
                    errorText(signUpPhoneError)
                }

                // MARK: Email
                Text("Email")
                    .font(.custom("Inter18pt-SemiBold", size: 16))
                    .foregroundColor(Color.white)
                    .padding(.bottom, 5)

                CustomTextField(
                    text: $email,
                    placeholder: "Enter your email",
                    prefixImage: "mailbox",
                    keyboardType: .emailAddress,
                    textContentType: .emailAddress
                )
                .padding(.bottom, 5)

                if let emailError {
                    errorText(emailError)
                }

                // MARK: Password
                Text("Password")
                    .font(.custom("Inter18pt-SemiBold", size: 16))
                    .foregroundColor(Color.white)
                    .padding(.bottom, 5)

                PasswordField(
                    text: $password,
                    placeholder: "Enter your password",
                    contentType: .newPassword
                )
                .padding(.bottom, 5)

                if let passwordError {
                    errorText(passwordError)
                }

                // MARK: Confirm Password
                Text("Confirm Password")
                    .font(.custom("Inter18pt-SemiBold", size: 16))
                    .foregroundColor(Color.white)
                    .padding(.bottom, 5)

                PasswordField(
                    text: $confirmPassword,
                    placeholder: "Re-enter your password",
                    contentType: .newPassword
                )
                .padding(.bottom, 5)

                if let confirmPasswordError {
                    errorText(confirmPasswordError)
                }

                PrimaryButton(title: "Sign Up") {
                    handleSignUpTap()
                }
                .padding(.top, 20)
            }

            // Loader Overlay
            if registerVM.isLoading {
                ZStack {
                    Color.black.opacity(0.4)
                        .ignoresSafeArea()

                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)
                }
            }
        }
        .onChange(of: registerVM.isOffline) { offline in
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

        // MARK: Registration finished → log in with the returned token
        .onChange(of: registerVM.isRegistrationSuccessful) { success in
            guard success, let data = registerVM.registerResponse?.data else { return }

            if let token = data.token {
                completeLogin(token: token, userName: data.user?.name)
            } else {
                registerVM.errorMessage = "Your account was created. Please log in to continue."
            }
        }
        .alert(
            "Alert!",
            isPresented: Binding(
                get: { registerVM.errorMessage != nil },
                set: { _ in registerVM.errorMessage = nil }
            )
        ) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(registerVM.errorMessage ?? "")
        }
    }

    // MARK: - Helpers

    private func errorText(_ message: String) -> some View {
        Text(message)
            .font(.custom("Inter18pt-Regular", size: 12))
            .foregroundColor(.red)
            .padding(.top, 2)
    }

    /// Saves the token + user name, registers the FCM token,
    /// then hands over to SessionManager via onSignUpSuccess.
    private func completeLogin(token: String, userName: String?) {

        UserDefaults.standard.set(token, forKey: "accessToken")
        UserDefaults.standard.set(userName, forKey: "loginUserName")
        print("✅ Access Token Saved")

        if let fcmToken = Messaging.messaging().fcmToken {

            print("📲 FCM Token: \(fcmToken)")
            fcmVM.saveFCMToken(fcmToken)

        } else {

            print("⚠️ FCM Token not available.")
        }

        onSignUpSuccess()
    }

    private func handleSignUpTap() {
        // Clear previous validation errors
        signUpPhoneError = nil
        emailError = nil
        passwordError = nil
        confirmPasswordError = nil

        guard !fullName.trimmingCharacters(in: .whitespaces).isEmpty else {
            registerVM.errorMessage = "Please enter your full name."
            return
        }

        guard Validators.isValidPhone(phone) else {
            signUpPhoneError = "Phone number must be 10 digits."
            return
        }

        guard Validators.isValidEmail(email) else {
            emailError = "Please enter a valid email address."
            return
        }

        guard password.count >= minimumPasswordLength else {
            passwordError = "Password must be at least \(minimumPasswordLength) characters."
            return
        }

        guard confirmPassword == password else {
            confirmPasswordError = "Passwords do not match."
            return
        }

        let request = RegisterReqModel(
            name: fullName.trimmingCharacters(in: .whitespaces),
            email: email.trimmingCharacters(in: .whitespaces),
            phone: phone,
            password: password,
            confirmPassword: confirmPassword,
            verifyOTP: false   // always false — no OTP step on sign up
        )

        registerVM.registerNewUser(registerReqModel: request)
    }
}



