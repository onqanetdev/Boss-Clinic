//
//  DeleteMedicationResponse.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 10/12/26.
//

import Foundation



struct DeleteMedicationResponse: Codable, Equatable {
    let success: Bool
    let message: String
    let data: DeletedMedication?
}

// MARK: - Deleted Medication
// Only the fields the app needs. Everything else in "data" is ignored,
// so a null or new field from the backend can't break decoding.

struct DeletedMedication: Codable, Equatable {
    let id: String
    let name: String?
    let status: String?
}
