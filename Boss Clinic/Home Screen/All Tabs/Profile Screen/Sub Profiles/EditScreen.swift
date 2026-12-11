//
//  EditScreen.swift
//  Boss Clinic
//
//  Edit Medication — same look and rules as AddMedicationScreen
//  (Once / Twice / Thrice frequency, fixed timing boxes), but for one
//  existing medication, and Save calls the edit API.
//

import SwiftUI

// MARK: - Prefill helpers (Edit only)

private extension MedicationTimeEntry {
    /// Builds a time from the API: "13:00", "13:00:00" or "01:00 PM".
    init?(apiString: String) {
        let parts = apiString.trimmingCharacters(in: .whitespaces).uppercased().split(separator: " ")
        let hm = parts.first?.split(separator: ":") ?? []
        guard hm.count >= 2, let h = Int(hm[0]), let m = Int(hm[1]), (0..<60).contains(m) else { return nil }

        // 12-hour with AM/PM
        if parts.count > 1 {
            guard (1...12).contains(h) else { return nil }
            self.init(hour: h, minute: m, period: parts[1] == "PM" ? "PM" : "AM")
            return
        }

        // 24-hour
        guard (0..<24).contains(h) else { return nil }
        self.init(hour: h % 12 == 0 ? 12 : h % 12, minute: m, period: h >= 12 ? "PM" : "AM")
    }
}

private extension DoseFrequency {
    /// Matches a saved frequency: "once_daily" / "twice_daily" / "three_times_daily"
    /// (also "once" / "twice" / "thrice").
    /// Older medications were saved with values like "everyday", so if the
    /// value doesn't match, fall back to the number of saved timings (1, 2 or 3).
    static func fromSaved(_ value: String?, timingCount: Int) -> DoseFrequency? {
        if let value {
            let lowered = value.lowercased()
            if let match = DoseFrequency.allCases.first(where: {
                $0.apiValue == lowered || $0.rawValue == lowered
            }) {
                return match
            }
        }
        return DoseFrequency.allCases.first { $0.count == timingCount }
    }
}

private extension AddMedicationEntry {
    /// Fills the form from an existing medication.
    init(editing medication: ActiveMedication) {
        self.init()

        type = (medication.medicineType ?? "").uppercased()

        let savedTimes = medication.time.compactMap { MedicationTimeEntry(apiString: $0) }
        let savedFrequency = DoseFrequency.fromSaved(medication.frequency, timingCount: savedTimes.count)

        // Set the frequency without resetting the times, so the saved times are kept
        doseFrequency = savedFrequency

        if let savedFrequency {
            // Keep the saved times if there's one per dose, otherwise use the pre-filled ones
            times = savedTimes.count == savedFrequency.count ? savedTimes : savedFrequency.defaultTimes
        } else {
            times = savedTimes
        }

        startDate = editParseAPIDate(medication.startDate) ?? Date()
        endDate = editParseAPIDate(medication.endDate)

        // The API returns total and remaining; purchased = total − remaining
        let taken = max(0, (medication.totalDayStock ?? 0) - (medication.remainingStock ?? 0))
        takenDoses = taken > 0 ? "\(taken)" : ""
    }
}

/// "2026-12-05" or "2026-12-05T16:00:00.000000Z" → date (uses the first 10 characters)
private func editParseAPIDate(_ string: String?) -> Date? {
    guard let string, string.count >= 10 else { return nil }
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter.date(from: String(string.prefix(10)))
}

private enum EditDateField { case start, end }

private struct EditDatePickerTarget: Identifiable {
    let id = UUID()
    let field: EditDateField
}

private let displayDateFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "dd/MM/yyyy"
    return formatter
}()

// MARK: - Screen

struct EditScreen: View {

    let medication: ActiveMedication

    @Environment(\.dismiss) private var dismiss

    @State private var entry: AddMedicationEntry

    @State private var datePickerTarget: EditDatePickerTarget?
    @State private var tempDate = Date()

    @State private var validationMessage = ""
    @State private var showValidationAlert = false

    @StateObject private var medicationTypeVM = MedicationTypeViewModel()
    @State private var showOfflineAlert = false

    @StateObject private var editMedicationVM = EditMedicationViewModel()
    @State private var showSaveErrorAlert = false

    init(medication: ActiveMedication) {
        self.medication = medication
        _entry = State(initialValue: AddMedicationEntry(editing: medication))
    }

    var body: some View {

        ZStack {

            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {

                header

                Divider()
                    .background(Color.white.opacity(0.2))
                    .padding(.horizontal, 20)

                ScrollView(showsIndicators: false) {

                    VStack(spacing: 16) {

                        EditMedicineFormCard(
                            entry: $entry,
                            typeOptions: medicationTypeVM.medicationTypes,
                            isLoadingTypes: medicationTypeVM.isLoading,
                            onPickDate: openDatePicker
                        )

                        actionButtons
                            .padding(.top, 8)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 40)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .navigationBarBackButtonHidden(true)
        .sheet(item: $datePickerTarget) { target in
            datePickerSheet(target)
        }
        .alert("Missing Details", isPresented: $showValidationAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(validationMessage)
        }
        .onAppear {
            if medicationTypeVM.medicationTypes.isEmpty {
                medicationTypeVM.fetchMedicationTypes()
            }
            // Frequency is a fixed list (Once / Twice / Thrice) — no API call needed.
        }
        // The saved type may differ in case or be the label,
        // so match it to the API options once they load.
        .onChange(of: medicationTypeVM.medicationTypes) { options in
            entry.type = matchedValue(entry.type, in: options)
        }
        .onChange(of: medicationTypeVM.isOffline) { offline in
            if offline { showOfflineAlert = true }
        }
        .onChange(of: editMedicationVM.isOffline) { offline in
            if offline { showOfflineAlert = true }
        }
        .onChange(of: editMedicationVM.errorMessage) { message in
            if message != nil { showSaveErrorAlert = true }
        }
        .onChange(of: editMedicationVM.editResponse) { response in
            guard response?.success == true else { return }
            NotificationCenter.default.post(name: .medicationUpdated, object: nil)
            dismiss()
        }
        .alert("Something Went Wrong", isPresented: $showSaveErrorAlert) {
            Button("OK", role: .cancel) {
                editMedicationVM.errorMessage = nil
            }
        } message: {
            Text(editMedicationVM.errorMessage ?? "Please try again.")
        }
        .alert("No Internet Connection", isPresented: $showOfflineAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Please check your internet connection and try again.")
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.12))
                        .frame(width: 40, height: 40)

                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                }
            }
            .buttonStyle(.plain)

            Text("Edit Medication")
                .font(.custom("Inter24pt-Bold", size: 23))
                .foregroundColor(.white)

            Spacer()
        }
        .padding(.top, 20)
        .padding(.bottom, 16)
        .padding(.horizontal, 20)
    }

    // MARK: - Update / Cancel

    private var actionButtons: some View {
        HStack(spacing: 12) {

            Button {
                dismiss()
            } label: {
                Text("Cancel")
                    .font(.custom("Inter18pt-SemiBold", size: 15))
                    .foregroundColor(.white)
                    .frame(width: 110, height: 52)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)

            Button(action: save) {
                Group {
                    if editMedicationVM.isSaving {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .black))
                    } else {
                        Text("Update Medication")
                            .font(.custom("Inter18pt-SemiBold", size: 15))
                            .foregroundColor(.black)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .disabled(editMedicationVM.isSaving)
        }
    }

    // MARK: - Date Picker Sheet (Start / End)

    private func datePickerSheet(_ target: EditDatePickerTarget) -> some View {
        VStack(spacing: 0) {

            HStack {
                Button("Cancel") { datePickerTarget = nil }
                    .font(.custom("Inter18pt-Regular", size: 15))
                    .foregroundColor(.white.opacity(0.6))

                Spacer()

                Text(target.field == .start ? "Medicine Start Date" : "Medicine End Date")
                    .font(.custom("Inter18pt-SemiBold", size: 16))
                    .foregroundColor(.white)

                Spacer()

                Button("Done") { applyDate(target) }
                    .font(.custom("Inter18pt-SemiBold", size: 15))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)

            DatePicker("", selection: $tempDate, in: dateRange(for: target), displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .tint(.white)
                .colorScheme(.dark)
                .padding(.horizontal, 12)

            Spacer(minLength: 0)
        }
        .background(Color(red: 0.11, green: 0.11, blue: 0.11).ignoresSafeArea())
        .presentationDetents([.height(420)])
    }

    // MARK: - Actions

    /// Start Date: from today, or from the medication's original start date if that's earlier.
    /// End Date: from the start date onwards.
    private func dateRange(for target: EditDatePickerTarget) -> PartialRangeFrom<Date> {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        switch target.field {
        case .start:
            let originalStart = editParseAPIDate(medication.startDate).map { calendar.startOfDay(for: $0) }
            return min(today, originalStart ?? today)...
        case .end:
            return calendar.startOfDay(for: entry.startDate)...
        }
    }

    private func openDatePicker(_ field: EditDateField) {
        tempDate = field == .start ? entry.startDate : (entry.endDate ?? entry.startDate)
        datePickerTarget = EditDatePickerTarget(field: field)
    }

    private func applyDate(_ target: EditDatePickerTarget) {
        switch target.field {
        case .start:
            entry.startDate = tempDate
            // Clear the end date if it's now before the new start date
            if let end = entry.endDate,
               Calendar.current.startOfDay(for: end) < Calendar.current.startOfDay(for: tempDate) {
                entry.endDate = nil
            }
        case .end:
            entry.endDate = tempDate
        }

        datePickerTarget = nil
    }

    /// Returns the option value that matches `saved` by value or label, ignoring case.
    private func matchedValue(_ saved: String, in options: [MedicationTypeOption]) -> String {
        let lowered = saved.lowercased()
        guard !lowered.isEmpty else { return saved }
        return options.first(where: {
            $0.value.lowercased() == lowered || $0.label.lowercased() == lowered
        })?.value ?? saved
    }

    private func save() {
        if entry.type.isEmpty { return fail("Please select a medication type.") }
        if entry.doseFrequency == nil { return fail("Please select a frequency.") }
        if Set(entry.times.map(\.apiValue)).count != entry.times.count {
            return fail("Each medication time must be different.")
        }
        if entry.endDate == nil { return fail("Please select an end date.") }

        print("📌 Update medication tapped — id: \(medication.id)")
        editMedicationVM.editMedication(entry: entry, original: medication)
    }

    private func fail(_ message: String) {
        validationMessage = message
        showValidationAlert = true
    }
}

// MARK: - Medicine Card

private struct EditMedicineFormCard: View {

    @Binding var entry: AddMedicationEntry
    let typeOptions: [MedicationTypeOption]
    let isLoadingTypes: Bool
    let onPickDate: (EditDateField) -> Void

    /// Bridges the String-based dropdown to the DoseFrequency enum.
    /// Picking a new frequency rebuilds the timing boxes.
    private var frequencyBinding: Binding<String> {
        Binding(
            get: { entry.doseFrequency?.rawValue ?? "" },
            set: { newValue in
                withAnimation(.easeInOut(duration: 0.2)) {
                    entry.setFrequency(DoseFrequency(rawValue: newValue))
                }
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {

            // Type / Frequency
            HStack(alignment: .top, spacing: 12) {
                FormField("Medication Type") {
                    DropdownField(placeholder: isLoadingTypes ? "Loading..." : "Select Type",
                                  selection: $entry.type,
                                  options: typeOptions.map(\.value),
                                  displayText: { value in
                                      typeOptions.first(where: { $0.value == value })?.label ?? value
                                  })
                    .disabled(isLoadingTypes || typeOptions.isEmpty)
                }
                FormField("Frequency") {
                    DropdownField(placeholder: "Select frequency",
                                  selection: frequencyBinding,
                                  options: DoseFrequency.allCases.map(\.rawValue),
                                  displayText: { value in
                                      DoseFrequency(rawValue: value)?.label ?? value
                                  })
                }
            }

            // Timings — one box per dose, set by the frequency
            timesSection

            // Start date / End date
            HStack(alignment: .top, spacing: 12) {
                FormField("Medicine Start Date") {
                    DateButton(date: entry.startDate) { onPickDate(.start) }
                }
                FormField("Medicine End Date") {
                    DateButton(date: entry.endDate) { onPickDate(.end) }
                }
            }

            // Doses purchased (input) / Doses left to buy (calculated)
            HStack(alignment: .top, spacing: 12) {
                FormField("Doses Purchased") {
                    InputField(placeholder: "0", text: $entry.takenDoses, keyboard: .numberPad, digitsOnly: true)
                }
                FormField("Doses Left to Buy") {
                    ReadOnlyField(value: "\(entry.remainingStock)")
                }
            }
        }
        .padding(16)
        .background(Color(red: 0.11, green: 0.11, blue: 0.11))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: Times

    private var timesSection: some View {
        VStack(alignment: .leading, spacing: 10) {

            Text("Timings")
                .font(.custom("Inter18pt-Regular", size: 13))
                .foregroundColor(.gray)

            if entry.times.isEmpty {

                Text("Select a frequency to set the timings.")
                    .font(.custom("Inter18pt-Regular", size: 13))
                    .foregroundColor(.white.opacity(0.35))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .formFieldStyle()

            } else {

                ForEach($entry.times) { $time in

                    let index = entry.times.firstIndex(where: { $0.id == time.id }) ?? 0

                    HStack(spacing: 8) {

                        Text("Dose \(index + 1)")
                            .font(.custom("Inter18pt-Regular", size: 13))
                            .foregroundColor(.white.opacity(0.5))
                            .frame(width: 52, alignment: .leading)

                        CompactMenu(title: "\(time.hour)",
                                    options: (1...12).map { "\($0)" }) {
                            time.hour = Int($0) ?? 12
                        }

                        Text(":")
                            .font(.custom("Inter18pt-SemiBold", size: 14))
                            .foregroundColor(.white.opacity(0.5))

                        CompactMenu(title: String(format: "%02d", time.minute),
                                    options: (0..<60).map { String(format: "%02d", $0) }) {
                            time.minute = Int($0) ?? 0
                        }

                        CompactMenu(title: time.period, options: ["AM", "PM"]) {
                            time.period = $0
                        }

                        Spacer()
                    }
                }
            }
        }
    }
}

// MARK: - Form Components
// Copies of the AddMedicationScreen components. They're private, so these
// names don't clash with the ones in AddMedicationScreen.swift.

private struct FormField<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.custom("Inter18pt-Regular", size: 13))
                .foregroundColor(.gray)
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct InputField: View {
    let placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var digitsOnly: Bool = false

    var body: some View {
        TextField("", text: $text, prompt: Text(placeholder).foregroundColor(.white.opacity(0.35)))
            .font(.custom("Inter18pt-Regular", size: 14))
            .foregroundColor(.white)
            .tint(.white)
            .keyboardType(keyboard)
            .formFieldStyle()
            .onChange(of: text) { newValue in
                guard digitsOnly else { return }
                let digits = newValue.filter(\.isNumber)
                if digits != newValue {
                    text = digits
                }
            }
    }
}

private struct ReadOnlyField: View {
    let value: String

    var body: some View {
        Text(value)
            .font(.custom("Inter18pt-Regular", size: 14))
            .foregroundColor(.white.opacity(0.6))
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(maxWidth: .infinity, alignment: .leading)
            .formFieldStyle()
    }
}

private struct DropdownField: View {
    let placeholder: String
    @Binding var selection: String
    let options: [String]
    /// Maps a stored value to the text shown (e.g. API value → label)
    var displayText: (String) -> String = { $0 }

    @State private var isOpen = false
    @State private var fieldWidth: CGFloat = 0

    private let rowHeight: CGFloat = 46

    var body: some View {
        Button {
            isOpen = true
        } label: {
            HStack(spacing: 4) {
                Text(selection.isEmpty ? placeholder : displayText(selection))
                    .font(.custom("Inter18pt-Regular", size: 14))
                    .foregroundColor(selection.isEmpty ? .white.opacity(0.35) : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 4)

                Image(systemName: "chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.5))
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
                    .animation(.easeInOut(duration: 0.2), value: isOpen)
            }
            .formFieldStyle()
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(isOpen ? 0.35 : 0), lineWidth: 1)
            )
            .contentShape(Rectangle())
            .background(
                GeometryReader { geo in
                    Color.clear
                        .onAppear { fieldWidth = geo.size.width }
                        .onChange(of: geo.size.width) { fieldWidth = $0 }
                }
            )
        }
        .buttonStyle(.plain)
        .popover(isPresented: $isOpen, attachmentAnchor: .rect(.bounds), arrowEdge: .top) {
            optionsList
                .presentationCompactAdaptation(.popover)
                .presentationBackground(Color(red: 0.15, green: 0.15, blue: 0.15))
        }
    }

    private var optionsList: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                ForEach(options, id: \.self) { option in
                    Button {
                        selection = option
                        isOpen = false
                    } label: {
                        HStack {
                            Text(displayText(option))
                                .font(.custom(selection == option ? "Inter18pt-SemiBold" : "Inter18pt-Regular", size: 14))
                                .foregroundColor(.white)
                                .lineLimit(1)

                            Spacer()

                            if selection == option {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.white)
                            }
                        }
                        .padding(.horizontal, 16)
                        .frame(height: rowHeight)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if option != options.last {
                        Divider()
                            .background(Color.white.opacity(0.1))
                    }
                }
            }
        }
        .frame(width: max(fieldWidth, 180),
               height: min(CGFloat(options.count) * rowHeight, 280))
    }
}

private struct DateButton: View {
    let date: Date?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(date.map { displayDateFormatter.string(from: $0) } ?? "dd/mm/yyyy")
                    .font(.custom("Inter18pt-Regular", size: 14))
                    .foregroundColor(date == nil ? .white.opacity(0.35) : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 4)

                Image(systemName: "calendar")
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.5))
            }
            .formFieldStyle()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct CompactMenu: View {
    let title: String
    let options: [String]
    let onSelect: (String) -> Void

    var body: some View {
        Menu {
            ForEach(options, id: \.self) { option in
                Button(option) { onSelect(option) }
            }
        } label: {
            HStack(spacing: 6) {
                Text(title)
                    .font(.custom("Inter18pt-SemiBold", size: 14))
                    .foregroundColor(.white)

                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.white.opacity(0.5))
            }
            .padding(.horizontal, 12)
            .frame(height: 42)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
        }
    }
}

private extension View {
    func formFieldStyle() -> some View {
        self
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
    }
}

