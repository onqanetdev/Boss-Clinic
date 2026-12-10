//
//  EditMedicationViewModel.swift
//  Boss Clinic
//

import Foundation

/// Everything the edit API needs, in the app's own types.
struct EditMedicationRequest {
    let id: String
    let name: String
    let medicineType: String      // CAPSULES, CREAM, FOAM, GEL, LOTION
    let dose: String
    let strength: String
    let frequency: String
    let times: [String]           // "HH:mm", e.g. "13:00"
    let startDate: String         // "yyyy-MM-dd"
    let endDate: String           // "yyyy-MM-dd"
    let notes: String
    let instructions: String
    let takenDayStock: String

    /// Same keys as the Postman body.
    var body: [String: Any] {
        [
            "id": id,
            "name": name,
            "medicine_type": medicineType,
            "dose": dose,
            "strength": strength,
            "frequency": frequency,
            "times": times,
            "start_date": startDate,
            "end_date": endDate,
            "notes": notes,
            "instructions": instructions,
            "taken_day_stock": takenDayStock
        ]
    }
}

@MainActor
class EditMedicationViewModel: ObservableObject {

    @Published var isSaving: Bool = false
    @Published var editResponse: EditMedicationResponse? = nil
    @Published var errorMessage: String? = nil
    @Published var isOffline: Bool = false

    private static let apiDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    // MARK: - Build the request from the Add/Edit form

    /// The form has no name, strength, notes or instructions fields,
    /// so those are sent back unchanged from the original medication.
    func editMedication(entry: AddMedicationEntry, original: ActiveMedication) {

        // Medications added from the app use the type as their name ("GEL").
        // If the name was just the old type, follow the new type; otherwise keep the name.
        let originalType = (original.medicineType ?? "").lowercased()
        let name = original.name.lowercased() == originalType ? entry.type : original.name

        let request = EditMedicationRequest(
            id: "\(original.id)",
            name: name,
            medicineType: entry.type,
            dose: "\(entry.dosesPerDay)",
            strength: original.strength ?? "",
            frequency: entry.frequency,
            times: entry.times.map(\.apiValue),
            startDate: Self.apiDateFormatter.string(from: entry.startDate),
            endDate: entry.endDate.map { Self.apiDateFormatter.string(from: $0) } ?? "",
            notes: original.notes ?? "",
            instructions: original.instructions ?? "",
            takenDayStock: entry.takenDoses.isEmpty ? "0" : entry.takenDoses
        )

        editMedication(request)
    }

    // MARK: - Edit Medication API

    func editMedication(_ request: EditMedicationRequest) {

        isSaving = true
        errorMessage = nil
        isOffline = false
        editResponse = nil

        EditMedicationAPICaller.shared.editMedication(body: request.body) { [weak self] result in

            guard let self else { return }

            self.isSaving = false

            switch result {

            case .success(let response):
                self.editResponse = response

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


