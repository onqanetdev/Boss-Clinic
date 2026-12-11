//
//  AppointmentScreen.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 30/06/26.
//


import SwiftUI

// MARK: - Model

struct Medication: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let subtitle: String
}

// MARK: - Colours used on this screen

private enum MedicationColors {
    static let card        = Color(red: 0.09, green: 0.09, blue: 0.09)
    static let accent      = Color(red: 0.36, green: 0.80, blue: 0.62)   // pill icon green
    static let deleteText  = Color(red: 0.95, green: 0.47, blue: 0.47)
    static let deleteFill  = Color(red: 0.95, green: 0.30, blue: 0.30).opacity(0.12)
    static let deleteBorder = Color(red: 0.95, green: 0.30, blue: 0.30).opacity(0.35)
}

// MARK: - Screen

struct AppointmentScreen: View {

    /// true when this screen is pushed from another page (e.g. Today's Schedule).
    /// false when it's a tab, where there's nothing to go back to.
    var showsBackButton: Bool = false

    @Environment(\.dismiss) private var dismiss

    @State private var showAddMedication = false
    @State private var selectedMedication: ActiveMedication?

    // Edit / Delete
    @State private var medicationToEdit: ActiveMedication?
    @State private var showEditMedication = false
    @State private var medicationToDelete: ActiveMedication?
    @State private var showDeleteAlert = false

    @StateObject private var medicationVM = MedicationListViewModel()
    @StateObject private var deleteVM = DeleteMedicationViewModel()

    @State private var showOfflineAlert = false
    @State private var showDeleteSuccessAlert = false
    @State private var deleteSuccessMessage = ""

    var body: some View {

        ZStack {

            Color.black.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {

                // MARK: Title + Add button
                HStack(spacing: 12) {
                    if showsBackButton {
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
                        .accessibilityLabel("Back")
                    }

                    Text("All Medications")
                        .font(.custom("Inter24pt-Bold", size: 23))
                        .foregroundColor(.white)

                    Spacer()

                    Button {
                        showAddMedication = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .semibold))
                            Text("Add")
                                .font(.custom("Inter18pt-SemiBold", size: 15))
                        }
                        .foregroundColor(.black)
                        .padding(.horizontal, 18)
                        .frame(height: 40)
                        .background(Capsule().fill(Color.white))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 20)
                .padding(.bottom, 16)
                .padding(.horizontal, 20)

                if medicationVM.medications.isEmpty && !medicationVM.isLoading {

                    emptyState

                } else {

                    ScrollView(showsIndicators: false) {

                        LazyVStack(spacing: 14) {

                            ForEach(medicationVM.medications) { medication in

                                MedicationCard(
                                    medication: medication,
                                    subtitle: subtitle(for: medication),
                                    onTap: {
                                        print("📌 Medication tapped — id: \(medication.id), name: \(medication.name)")
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            selectedMedication = medication
                                        }
                                    },
                                    onEdit: {
                                        medicationToEdit = medication
                                        showEditMedication = true
                                    },
                                    onDelete: {
                                        medicationToDelete = medication
                                        showDeleteAlert = true
                                    }
                                )
                                .onAppear {
                                    medicationVM.fetchNextPageIfNeeded(currentItem: medication)
                                }
                            }

                            if medicationVM.isLoadingMore {

                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .padding(.vertical, 16)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                    }
                    .refreshable {
                        await medicationVM.refreshMedicationList()
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.bottom, 50)

            if medicationVM.isLoading {
                MedicationSkeletonScreen()
            }

            // MARK: Deleting overlay
            if deleteVM.isDeleting {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()

                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.5)
            }

            // MARK: Detail popup
            if let medication = selectedMedication {
                Color.black.opacity(0.6)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedMedication = nil
                        }
                    }
                    .transition(.opacity)

                MedicationDetailCard(medication: medication) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedMedication = nil
                    }
                }
                .padding(.horizontal, 20)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationDestination(isPresented: $showAddMedication) {
            AddMedicationScreen()
        }
        .navigationDestination(isPresented: $showEditMedication) {
            if let medicationToEdit {
                EditScreen(medication: medicationToEdit)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .medicationUpdated)) { _ in
            medicationVM.fetchMedicationList(pageNumber: 0, perPageContent: 10, reset: true)
        }
        .alert("Delete Medication?", isPresented: $showDeleteAlert, presenting: medicationToDelete) { medication in
            Button("Delete", role: .destructive) {
                deleteMedication(medication)
            }
            Button("Cancel", role: .cancel) {
                medicationToDelete = nil
            }
        } message: { medication in
            Text("\(medication.name) and its reminders will be removed. This can't be undone.")
        }
        .onAppear {
            medicationVM.fetchMedicationList(pageNumber: 0, perPageContent: 10, reset: true)
        }
        .onReceive(NotificationCenter.default.publisher(for: .medicationAdded)) { _ in
            medicationVM.fetchMedicationList(pageNumber: 0, perPageContent: 10, reset: true)
        }
        .onChange(of: medicationVM.isOffline) { offline in
            if offline {
                showOfflineAlert = true
            }
        }
        // MARK: Delete results
        .onChange(of: deleteVM.deleteResponse) { response in
            guard let response else { return }
            deleteSuccessMessage = response.message
            showDeleteSuccessAlert = true
            medicationVM.fetchMedicationList(pageNumber: 0, perPageContent: 10, reset: true)
        }
        .onChange(of: deleteVM.isOffline) { offline in
            if offline {
                showOfflineAlert = true
            }
        }
        .alert("Medication Deleted", isPresented: $showDeleteSuccessAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(deleteSuccessMessage)
        }
        .alert(
            "Something Went Wrong",
            isPresented: Binding(
                get: { deleteVM.errorMessage != nil },
                set: { _ in deleteVM.errorMessage = nil }
            )
        ) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(deleteVM.errorMessage ?? "")
        }
        .alert("No Internet Connection", isPresented: $showOfflineAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Please check your internet connection and try again.")
        }
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 72, height: 72)

                Image(systemName: "pills")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(.bottom, 4)

            Text("No medications yet")
                .font(.custom("Inter18pt-SemiBold", size: 17))
                .foregroundColor(.white)

            Text("Tap + Add to add your first medication.")
                .font(.custom("Inter18pt-Regular", size: 14))
                .foregroundColor(Color.white.opacity(0.5))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 60)
    }

    // MARK: - Helpers

    /// "1 Cream · Once daily"
    private func subtitle(for medication: ActiveMedication) -> String {
        let dosePart = [medication.dose, medication.medicineType?.capitalized]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        let frequencyPart = readableFrequency(medication.frequency)

        return [dosePart, frequencyPart]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    /// "twice_daily" → "Twice daily", "everyday" → "Everyday"
    private func readableFrequency(_ value: String?) -> String {
        guard let value, !value.isEmpty else { return "" }
        let spaced = value.replacingOccurrences(of: "_", with: " ").lowercased()
        return spaced.prefix(1).uppercased() + spaced.dropFirst()
    }

    /// Calls the delete API. The list refreshes once the response arrives (see onChange above).
    private func deleteMedication(_ medication: ActiveMedication) {
        print("📌 Delete medication tapped — id: \(medication.id), name: \(medication.name)")
        deleteVM.deleteMedication(medicationID: "\(medication.id)")
        medicationToDelete = nil
    }
}


// MARK: - Medication Card

private struct MedicationCard: View {

    let medication: ActiveMedication
    let subtitle: String
    let onTap: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(spacing: 0) {

            // Top: icon, name, subtitle, chevron — opens the detail popup
            Button(action: onTap) {
                HStack(spacing: 16) {

                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(MedicationColors.accent.opacity(0.15))
                            .frame(width: 56, height: 56)

                        Image(systemName: "pill")
                            .font(.system(size: 22, weight: .medium))
                            .foregroundColor(MedicationColors.accent)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(medication.name)
                            .font(.custom("Inter18pt-SemiBold", size: 17))
                            .foregroundColor(.white)
                            .lineLimit(1)

                        Text(subtitle)
                            .font(.custom("Inter18pt-Regular", size: 14))
                            .foregroundColor(.white.opacity(0.5))
                            .lineLimit(1)

                        // "Start 2026-12-11 · End 2026-12-13"
                        Text(dateLine)
                            .font(.custom("Inter18pt-Regular", size: 13))
                            .foregroundColor(.white.opacity(0.4))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding(16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Bottom: Edit / Delete
            HStack(spacing: 12) {

                Button(action: onEdit) {
                    HStack(spacing: 8) {
                        Image(systemName: "pencil")
                            .font(.system(size: 14, weight: .medium))
                        Text("Edit")
                            .font(.custom("Inter18pt-SemiBold", size: 15))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white.opacity(0.06))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                Button(action: onDelete) {
                    HStack(spacing: 8) {
                        Image(systemName: "trash")
                            .font(.system(size: 14, weight: .medium))
                        Text("Delete")
                            .font(.custom("Inter18pt-SemiBold", size: 15))
                    }
                    .foregroundColor(MedicationColors.deleteText)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(MedicationColors.deleteFill)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(MedicationColors.deleteBorder, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(MedicationColors.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    // MARK: Dates

    /// "Start 2026-12-11 · End 2026-12-13"
    private var dateLine: String {
        "Start \(apiDate(medication.startDate)) · End \(apiDate(medication.endDate))"
    }

    /// "2026-12-11T16:00:00.000000Z" or "2026-12-11" → "2026-12-11"
    private func apiDate(_ value: String?) -> String {
        guard let value, value.count >= 10 else { return "-" }
        return String(value.prefix(10))
    }
}


// MARK: - Detail popup

private struct MedicationDetailCard: View {

    let medication: ActiveMedication
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {

            HStack(alignment: .top) {
                HStack(spacing: 16) {
                    icon

                    VStack(alignment: .leading, spacing: 6) {
                        Text(medication.name)
                            .font(.custom("Inter18pt-SemiBold", size: 18))
                            .foregroundColor(.white)

                        statusBadge
                    }
                }

                Spacer()

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                }
            }

            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    statBox(title: "Dose", value: medication.dose ?? "-")
                    statBox(title: "Type", value: (medication.medicineType ?? "-").capitalized)
                }
                HStack(spacing: 12) {
                    statBox(title: "Frequency", value: medication.frequency ?? "-")
                    statBox(title: "Remaining Stock", value: "\(medication.remainingStock ?? 0) / \(medication.totalDayStock ?? 0)")
                }
            }

            detailRow(title: "Scheduled Times", value: medication.time.joined(separator: ", "))

            HStack {
                detailColumn(title: "Start Date", value: medication.startDate?.asFormattedDate ?? "-")
                Spacer()
                detailColumn(title: "End Date", value: medication.endDate?.asFormattedDate ?? "-")
            }

            if !medication.instructions.orEmpty.isEmpty {
                detailRow(title: "Instructions", value: medication.instructions ?? "")
            }

            if !medication.notes.orEmpty.isEmpty {
                detailRow(title: "Notes", value: medication.notes ?? "")
            }
        }
        .padding(20)
        .background(Color(red: 0.11, green: 0.11, blue: 0.11))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.4), radius: 20, y: 10)
    }

    private var icon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14)
                .fill(MedicationColors.accent.opacity(0.15))
                .frame(width: 48, height: 48)

            Image(systemName: "pill")
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(MedicationColors.accent)
        }
    }

    private var statusBadge: some View {
        Text(medication.status.capitalized)
            .font(.custom("Inter18pt-SemiBold", size: 12))
            .foregroundColor(statusColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(statusColor.opacity(0.15))
            .clipShape(Capsule())
    }

    private var statusColor: Color {
        medication.status.lowercased() == "active" ? .green : .orange
    }

    private func statBox(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.custom("Inter18pt-Regular", size: 12))
                .foregroundColor(.gray)

            Text(value)
                .font(.custom("Inter18pt-SemiBold", size: 16))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func detailRow(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.custom("Inter18pt-Regular", size: 13))
                .foregroundColor(.gray)

            Text(value)
                .font(.custom("Inter18pt-Regular", size: 14))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func detailColumn(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.custom("Inter18pt-Regular", size: 13))
                .foregroundColor(.gray)

            Text(value)
                .font(.custom("Inter18pt-Regular", size: 14))
                .foregroundColor(.white)
        }
    }
}



#Preview {
    NavigationStack {
        AppointmentScreen()
    }
}

