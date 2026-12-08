//
//  LoginView.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 22/07/26.
//

import SwiftUI
import FirebaseMessaging



struct LoginView: View {

    /// Called once the user is logged in and a token has been saved
    /// (phone + OTP, or email + password).
    var onLoginSuccess: () -> Void

    private enum LoginMethod: String, CaseIterable {
        case phone = "Phone"
        case email = "Email"
    }

    @State private var loginMethod: LoginMethod = .phone

    // Phone + OTP
    @State private var phone = ""
    @State private var otp = ""
    @State private var showOTPField = false
    @State private var isPhoneEditable = true
    @State private var showPhoneError = false

    // Email + password
    @State private var email = ""
    @State private var password = ""
    @State private var emailError: String? = nil
    @State private var passwordError: String? = nil

    @StateObject private var loginVM = LoginViewModel()
    @StateObject private var verifyOTPVM = VerifyOTPViewModel()
    @StateObject private var fcmVM = FCMViewModel()
    @State private var showOfflineAlert = false

    @State private var showOTPSentAlert = false
    @State private var otpSentMessage = ""

    var body: some View {
        ZStack {
            VStack(alignment: .leading) {

                // MARK: Phone / Email switch
                loginMethodPicker
                    .padding(.bottom, 20)

                if loginMethod == .phone {
                    phoneLoginFields
                } else {
                    emailLoginFields
                }

                PrimaryButton(title: primaryButtonTitle) {
                    handlePrimaryButtonTap()
                }
                .padding(.top, 20)
            }

            // Loader Overlay
            if loginVM.isLoading || verifyOTPVM.isLoading {
                ZStack {
                    Color.black.opacity(0.4)
                        .ignoresSafeArea()

                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)
                }
            }
        }
        .onChange(of: loginVM.isOffline) { offline in
            if offline {
                showOfflineAlert = true
            }
        }
        .onChange(of: verifyOTPVM.isOffline) { offline in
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

        // MARK: Phone → OTP sent
        .onChange(of: loginVM.isOTPSent) { success in
            if success {
                withAnimation {
                    showOTPField = true
                    isPhoneEditable = false
                }

                // Show the API's success message as a popup
                otpSentMessage = loginVM.otpResponse?.data.message ?? "OTP has been sent to your phone number."
                showOTPSentAlert = true
            }
        }

        // MARK: Phone → OTP verified
        .onChange(of: verifyOTPVM.isLoginSuccessful) { success in
            guard success else { return }

            completeLogin(
                token: verifyOTPVM.loginResponse?.data.token,
                userName: verifyOTPVM.loginResponse?.data.user.name
            )
        }

        // MARK: Email → logged in
        .onChange(of: loginVM.isEmailLoginSuccessful) { success in
            guard success else { return }

            completeLogin(
                token: loginVM.emailLoginResponse?.data.token,
                userName: loginVM.emailLoginResponse?.data.user.name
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
        .alert(
            "Error",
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

    // MARK: - Phone / Email picker

    private var loginMethodPicker: some View {
        HStack(spacing: 0) {
            ForEach(LoginMethod.allCases, id: \.self) { method in
                Text(method.rawValue)
                    .font(.custom("Inter18pt-SemiBold", size: 15))
                    .foregroundColor(loginMethod == method ? .white : Color.white.opacity(0.5))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        Group {
                            if loginMethod == method {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.white.opacity(0.15))
                            }
                        }
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        guard loginMethod != method else { return }
                        withAnimation(.easeInOut(duration: 0.2)) {
                            loginMethod = method
                        }
                        clearErrors()
                    }
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.25), lineWidth: 1)
        )
    }

    // MARK: - Phone + OTP fields

    @ViewBuilder
    private var phoneLoginFields: some View {

        Text("Phone")
            .font(.custom("Inter18pt-SemiBold", size: 16))
            .foregroundColor(Color.white)
            .padding(.bottom, 10)

        CustomTextField(
            text: $phone,
            placeholder: "Enter your phone",
            prefixImage: "telephone",
            keyboardType: .phonePad,
            textContentType: .telephoneNumber
        )
        .disabled(!isPhoneEditable)
        .onChange(of: phone) { newValue in
            phone = String(newValue.filter(\.isNumber).prefix(10))
        }
        .padding(.bottom, 10)

        if showPhoneError {
            errorText("Phone number must be 10 digits.")
        }

        Spacer()
            .frame(height: 10)

        if showOTPField {

            Text("OTP")
                .font(.custom("Inter18pt-SemiBold", size: 16))
                .foregroundColor(Color.white)
                .padding(.bottom, 10)

            CustomTextField(
                text: $otp,
                placeholder: "Enter the OTP",
                prefixImage: "password",
                keyboardType: .numberPad,
                textContentType: .oneTimeCode
            )
            .padding(.bottom, 10)
        }
    }

    // MARK: - Email + password fields

    @ViewBuilder
    private var emailLoginFields: some View {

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
    }

    // MARK: - Helpers

    private var primaryButtonTitle: String {
        switch loginMethod {
        case .phone: return showOTPField ? "Verify OTP" : "Submit"
        case .email: return "Login"
        }
    }

    private func errorText(_ message: String) -> some View {
        Text(message)
            .font(.custom("Inter18pt-Regular", size: 12))
            .foregroundColor(.red)
    }

    private func clearErrors() {
        showPhoneError = false
        emailError = nil
        passwordError = nil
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

    private func handlePrimaryButtonTap() {

        clearErrors()

        switch loginMethod {

        case .phone:

            if !showOTPField {

                guard phone.count == 10 else {
                    showPhoneError = true
                    return
                }

                let request = LoginReqModel(phone: phone)
                loginVM.loginUser(loginReqModel: request)

            } else {

                let request = VerifyOTPReqModel(
                    phone: phone,
                    otp: otp
                )

                verifyOTPVM.verifyOTP(verifyOTPReqModel: request)
            }

        case .email:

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
}
//#Preview {
//    LoginView()
//}
