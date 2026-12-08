//
//  LoginViewModel.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 14/07/26.
//

import Foundation

@MainActor
class LoginViewModel: ObservableObject {

    @Published var isLoading: Bool = false
    @Published var otpResponse: OTPResponse? = nil
    @Published var errorMessage: String? = nil
    @Published var isOTPSent: Bool = false
    @Published var isOffline: Bool = false

    // Email + password login
    @Published var emailLoginResponse: EmailLoginResponse? = nil
    @Published var isEmailLoginSuccessful: Bool = false

    var loginReqModel = LoginReqModel(phone: "")

    // MARK: - Login with phone (OTP)

    func loginUser(loginReqModel: LoginReqModel) {

        isLoading = true
        errorMessage = nil
        isOffline = false

        LoginAPICaller.shared.loginUser(phone: loginReqModel.phone) { [weak self] result in

            guard let self = self else { return }

            self.isLoading = false

            switch result {

            case .success(let response):

                self.otpResponse = response
                self.isOTPSent = true

                print("✅ \(response.message)")
                print("📱 Phone: \(response.data.phone)")
                print("🔐 OTP: \(response.data.otp)")

            case .failure(let error):
                self.handle(error)
            }
        }
    }

    // MARK: - Login with email + password

    func loginWithEmail(emailLoginReqModel: EmailLoginReqModel) {

        isLoading = true
        errorMessage = nil
        isOffline = false
        isEmailLoginSuccessful = false

        LoginAPICaller.shared.loginWithEmail(
            email: emailLoginReqModel.email,
            password: emailLoginReqModel.password
        ) { [weak self] result in

            guard let self = self else { return }

            self.isLoading = false

            switch result {

            case .success(let response):

                self.emailLoginResponse = response
                self.isEmailLoginSuccessful = true

                print("✅ \(response.message)")
                print("👤 User: \(response.data.user.name)")

            case .failure(let error):
                self.handle(error)
            }
        }
    }

    // MARK: - Error handling

    private func handle(_ error: NetworkError) {
        switch error {
        case .noInternet:
            isOffline = true

        case .validationError(let message):
            errorMessage = message

        default:
            errorMessage = error.localizedDescription
        }
    }
}
