//
//  SignUpView.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 22/07/26.
//

import SwiftUI
import FirebaseMessaging



struct SignUpView: View {

    /// Called once the user is registered and logged in
    /// (directly, or after OTP verification).
    var onSignUpSuccess: () -> Void

    @State private var fullName = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var otp = ""

    /// Ticked → backend sends an OTP and the user verifies it on the next step.
    /// Unticked → backend registers and returns a token straight away.
    @State private var verifyWithOTP = false

    @State private var signUpPhoneError: String? = nil
    @State private var emailError: String? = nil
    @State private var passwordError: String? = nil
    @State private var confirmPasswordError: String? = nil

    /// Once registration succeeds with OTP, we swap the form for an OTP entry step.
    @State private var showOTPField = false

    @StateObject private var registerVM = RegisterViewModel()
    @StateObject private var verifyOTPVM = VerifyOTPViewModel()

    @StateObject private var fcmVM = FCMViewModel()
    @State private var showOfflineAlert = false

    @State private var showOTPSentAlert = false
    @State private var otpSentMessage = ""

    private let minimumPasswordLength = 8

    var body: some View {
        ZStack {
            VStack(alignment: .leading) {

                if showOTPField {

                    // MARK: OTP
                    Text("OTP")
                        .font(.custom("Inter18pt-SemiBold", size: 16))
                        .foregroundColor(Color.white)
                        .padding(.bottom, 5)

                    Text("We've sent a code to registered email.")
                        .font(.custom("Inter18pt-Regular", size: 12))
                        .foregroundColor(.white.opacity(0.7))
                        .padding(.bottom, 5)

                    CustomTextField(
                        text: $otp,
                        placeholder: "Enter the OTP",
                        prefixImage: "password",
                        keyboardType: .numberPad,
                        textContentType: .oneTimeCode
                    )
                    .padding(.bottom, 20)

                    PrimaryButton(title: "Verify OTP") {
                        handleVerifyOTPTap()
                    }
                    .padding(.top, 20)

                } else {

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

                    // MARK: Verify with OTP
                    verifyOTPCheckbox
                        .padding(.top, 10)

                    PrimaryButton(title: "Sign Up") {
                        handleSignUpTap()
                    }
                    .padding(.top, 20)
                }
            }

            // Loader Overlay
            if registerVM.isLoading || verifyOTPVM.isLoading {
                ZStack {
                    Color.black.opacity(0.4)
                        .ignoresSafeArea()

                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)
                }
            }
        }
        .onChange(of: verifyOTPVM.isOffline) { offline in
            if offline {
                showOfflineAlert = true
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

        // MARK: Registration finished
        .onChange(of: registerVM.isRegistrationSuccessful) { success in
            guard success, let data = registerVM.registerResponse?.data else { return }

            if verifyWithOTP {

                // OTP sent → move to the OTP step, Verify OTP API is called from there
                withAnimation {
                    showOTPField = true
                }

                otpSentMessage = data.message
                    ?? "OTP has been sent. Please verify to complete registration."
                showOTPSentAlert = true

            } else if let token = data.token {

                // No OTP → API already returned a token, log the user in directly
                completeLogin(token: token, userName: data.user?.name)

            } else {

                registerVM.errorMessage = "Your account was created. Please log in to continue."
            }
        }

        // MARK: OTP verified
        .onChange(of: verifyOTPVM.isLoginSuccessful) { success in
            guard success else { return }

            completeLogin(
                token: verifyOTPVM.loginResponse?.data.token,
                userName: verifyOTPVM.loginResponse?.data.user.name
            )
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
        .alert(
            "Alert!",
            isPresented: Binding(
                get: { verifyOTPVM.errorMessage != nil },
                set: { _ in verifyOTPVM.errorMessage = nil }
            )
        ) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(verifyOTPVM.errorMessage ?? "")
        }

        .alert("OTP Sent", isPresented: $showOTPSentAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(otpSentMessage)
        }
    }

    // MARK: - Verify with OTP checkbox

    private var verifyOTPCheckbox: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                verifyWithOTP.toggle()
            }
        } label: {
            HStack(alignment: .top, spacing: 10) {

                Image(systemName: verifyWithOTP ? "checkmark.square.fill" : "square")
                    .font(.system(size: 20))
                    .foregroundColor(verifyWithOTP ? .white : .white.opacity(0.5))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Verify with OTP")
                        .font(.custom("Inter18pt-SemiBold", size: 14))
                        .foregroundColor(.white)

                    Text("We'll send a one-time code to your email to confirm your account.")
                        .font(.custom("Inter18pt-Regular", size: 12))
                        .foregroundColor(.white.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
            verifyOTP: verifyWithOTP
        )

        registerVM.registerNewUser(registerReqModel: request)
    }

    private func handleVerifyOTPTap() {
        let request = VerifyOTPReqModel(
            phone: phone,
            otp: otp
        )

        verifyOTPVM.verifyOTP(verifyOTPReqModel: request)
    }
}
