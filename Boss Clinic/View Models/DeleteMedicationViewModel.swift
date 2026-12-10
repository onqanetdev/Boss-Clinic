//
//  DeleteMedicationViewModel.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 10/12/26.
//

import Foundation


@MainActor
class DeleteMedicationViewModel: ObservableObject {

    @Published var isDeleting: Bool = false
    @Published var deleteResponse: DeleteMedicationResponse? = nil
    @Published var errorMessage: String? = nil
    @Published var isOffline: Bool = false

    // MARK: - Delete Medication API

    func deleteMedication(medicationID: String) {

        isDeleting = true
        errorMessage = nil
        isOffline = false
        deleteResponse = nil

        DeleteMedicationAPICaller.shared.deleteMedication(medicationID: medicationID) { [weak self] result in

            guard let self else { return }

            self.isDeleting = false

            switch result {

            case .success(let response):
                self.deleteResponse = response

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

