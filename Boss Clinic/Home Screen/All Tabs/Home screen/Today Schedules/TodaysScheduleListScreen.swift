//
//  TodaysScheduleListScreen.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 01/07/26.
//

import SwiftUI

// MARK: - Colours used on this screen

private enum ScheduleColors {
    static let background = Color(red: 0.04, green: 0.04, blue: 0.04)
    static let card       = Color(red: 0.10, green: 0.10, blue: 0.10)
    static let cardBorder = Color.white.opacity(0.08)
    static let iconTile   = Color.white.opacity(0.06)
    static let secondary  = Color.white.opacity(0.55)

    static let green      = Color(red: 0.37, green: 0.83, blue: 0.64)
    static let greenTile  = Color(red: 0.13, green: 0.22, blue: 0.19)
    static let blue       = Color(red: 0.45, green: 0.68, blue: 0.95)
    static let blueTile   = Color(red: 0.11, green: 0.17, blue: 0.25)
}

private struct ScheduleCardStyle: ViewModifier {
    var cornerRadius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(ScheduleColors.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(ScheduleColors.cardBorder, lineWidth: 1)
            )
    }
}

// MARK: - Screen

struct TodaysScheduleListScreen: View {

    let schedules: [TodaySchedule]

    @Environment(\.dismiss) private var dismiss

    @State private var showMedications = false
    @State private var showReminders = false

    /// "Wednesday, 9 Dec"
    private var todayText: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, d MMM"
        return formatter.string(from: Date())
    }

    var body: some View {
        ZStack {
            ScheduleColors.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    header
                        .padding(.bottom, 28)

                    quickActions
                        .padding(.bottom, 32)

                    Text("Doses")
                        .font(.custom("Inter18pt-SemiBold", size: 20))
                        .foregroundColor(.white)
                        .padding(.bottom, 14)

                    if schedules.isEmpty {
                        emptyState
                    } else {
                        dosesCard
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationDestination(isPresented: $showMedications) {
            AppointmentScreen(showsBackButton: true)
        }
        // TODO: replace with your Reminder screen
        .navigationDestination(isPresented: $showReminders) {
            NotificationScreen(showsBackButton: true)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 18) {
            Button {
                dismiss()
            } label: {
                RoundedRectangle(cornerRadius: 16)
                    .fill(ScheduleColors.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(ScheduleColors.cardBorder, lineWidth: 1)
                    )
                    .frame(width: 56, height: 56)
                    .overlay(
                        Image(systemName: "arrow.left")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(.white)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back")

            VStack(alignment: .leading, spacing: 4) {
                Text("Today's Schedule")
                    .font(.custom("Inter18pt-SemiBold", size: 30))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(todayText)
                    .font(.custom("Inter18pt-Regular", size: 16))
                    .foregroundColor(ScheduleColors.secondary)
            }
        }
    }

    // MARK: - Quick actions

    private var quickActions: some View {
        HStack(spacing: 14) {
            quickActionCard(
                icon: "pills",
                iconColor: ScheduleColors.green,
                tileColor: ScheduleColors.greenTile,
                title: "Medications",
                subtitle: "View all"
            ) {
                showMedications = true
            }

            quickActionCard(
                icon: "alarm",
                iconColor: ScheduleColors.blue,
                tileColor: ScheduleColors.blueTile,
                title: "Reminders",
                subtitle: "Manage alerts"
            ) {
                showReminders = true
            }
        }
    }

    private func quickActionCard(
        icon: String,
        iconColor: Color,
        tileColor: Color,
        title: String,
        subtitle: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 14)
                    .fill(tileColor)
                    .frame(width: 44, height: 44)
                    .overlay(
                        Image(systemName: icon)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(iconColor)
                    )

                // Title and subtitle each stay on one line; on narrow
                // phones they shrink slightly instead of wrapping or cutting off.
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.custom("Inter18pt-SemiBold", size: 16))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    Text(subtitle)
                        .font(.custom("Inter18pt-Regular", size: 14))
                        .foregroundColor(ScheduleColors.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .layoutPriority(1)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
            .modifier(ScheduleCardStyle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Doses

    private var dosesCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(schedules.enumerated()), id: \.element.id) { index, schedule in
                doseRow(schedule)

                if index < schedules.count - 1 {
                    Divider()
                        .overlay(Color.white.opacity(0.08))
                }
            }
        }
        .padding(.horizontal, 18)
        .modifier(ScheduleCardStyle())
    }

    private func doseRow(_ schedule: TodaySchedule) -> some View {
        HStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 14)
                .fill(ScheduleColors.iconTile)
                .frame(width: 56, height: 56)
                .overlay(
                    Image(systemName: "pills")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(.white)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(schedule.medicineName)
                    .font(.custom("Inter18pt-SemiBold", size: 17))
                    .foregroundColor(.white)
                    .lineLimit(1)

                HStack(spacing: 5) {
                    Image(systemName: "clock")
                        .font(.system(size: 13))
                    Text(schedule.time)
                        .font(.custom("Inter18pt-Regular", size: 15))
                }
                .foregroundColor(ScheduleColors.secondary)
            }

            Spacer()

            // Same badge as the home screen (defined in HomeScreen.swift)
            HomeStatusBadge(status: schedule.status)
        }
        .padding(.vertical, 14)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        Text("Nothing scheduled for today.")
            .font(.custom("Inter18pt-Regular", size: 14))
            .foregroundColor(ScheduleColors.secondary)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(ScheduleCardStyle())
    }
}

#Preview {
    NavigationStack {
        TodaysScheduleListScreen(schedules: [])
    }
}

