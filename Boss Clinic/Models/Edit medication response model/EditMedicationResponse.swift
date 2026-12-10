//
//  EditMedicationResponse.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 10/12/26.
//

import Foundation





struct EditMedicationResponse: Codable, Equatable {
    let success: Bool
    let message: String
    let data: EditedMedication?
}

// MARK: - Edited Medication
// Only the fields the app needs. Everything else in "data" is ignored,
// so a null or new field from the backend can't break decoding.

struct EditedMedication: Codable, Equatable {
    let id: String
    let name: String?
    let status: String?
}

// MARK: - Notification

extension Notification.Name {
    /// Posted after a medication is edited, so lists can refresh.
    static let medicationUpdated = Notification.Name("medicationUpdated")
}



