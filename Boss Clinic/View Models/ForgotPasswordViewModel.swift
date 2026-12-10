//
//  ForgotPasswordViewModel.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 10/12/26.
//

import Foundation




@MainActor
class ForgotPasswordViewModel: ObservableObject {

    @Published var isLoading: Bool = false
    @Published var errorMessage: String? = nil
    @Published var successMessage: String? = nil
    @Published var isResetLinkSent: Bool = false
    @Published var isOffline: Bool = false

    func sendResetLink(email: String) {

        isLoading = true
        errorMessage = nil
        isOffline = false
        isResetLinkSent = false

        ForgotPasswordAPICaller.shared.sendResetLink(email: email) { [weak self] result in

            guard let self = self else { return }

            self.isLoading = false

            switch result {

            case .success(let response):

                self.successMessage = response.message
                self.isResetLinkSent = true

                print("✅ \(response.message)")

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
