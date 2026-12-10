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
    @Published var loginResponse: EmailLoginResponse? = nil
    @Published var errorMessage: String? = nil
    @Published var isLoginSuccessful: Bool = false
    @Published var isOffline: Bool = false

    // MARK: - Login with email + password

    func loginWithEmail(emailLoginReqModel: EmailLoginReqModel) {

        isLoading = true
        errorMessage = nil
        isOffline = false
        isLoginSuccessful = false

        LoginAPICaller.shared.loginWithEmail(
            email: emailLoginReqModel.email,
            password: emailLoginReqModel.password
        ) { [weak self] result in

            guard let self = self else { return }

            self.isLoading = false

            switch result {

            case .success(let response):

                self.loginResponse = response
                self.isLoginSuccessful = true

                print("✅ \(response.message)")
                print("👤 User: \(response.data.user.name)")

            case .failure(let error):

                switch error {
                case .noInternet:
                    self.isOffline = true

                case .validationError(let message):
                    self.errorMessage = message

                default:
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
}
