//
//  HomeScreen.swift
//  Boss Clinic
//
//  Created by Onqanet on 26/06/26.
//

import SwiftUI

// MARK: - Home Theme

/// Colours used by the redesigned home screen.
private enum HomeTheme {
    static let background   = Color(red: 0.04, green: 0.04, blue: 0.04)
    static let card         = Color(red: 0.10, green: 0.10, blue: 0.10)
    static let cardBorder   = Color.white.opacity(0.08)
    static let iconTile     = Color.white.opacity(0.06)
    static let secondary    = Color.white.opacity(0.55)

    static let green        = Color(red: 0.37, green: 0.83, blue: 0.64)
    static let greenTile    = Color(red: 0.13, green: 0.22, blue: 0.19)
    static let blue         = Color(red: 0.45, green: 0.68, blue: 0.95)
    static let blueTile     = Color(red: 0.11, green: 0.17, blue: 0.25)

    static let missedText   = Color(red: 0.94, green: 0.55, blue: 0.55)
    static let missedBg     = Color(red: 0.25, green: 0.12, blue: 0.12)
    static let takenText    = Color(red: 0.37, green: 0.83, blue: 0.64)
    static let takenBg      = Color(red: 0.12, green: 0.22, blue: 0.18)
    static let upcomingText = Color(red: 0.96, green: 0.76, blue: 0.40)
    static let upcomingBg   = Color(red: 0.25, green: 0.20, blue: 0.10)

    static let cornerRadius: CGFloat = 22
}

/// Dark rounded card with a thin border, used by every home section.
private struct HomeCardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: HomeTheme.cornerRadius)
                    .fill(HomeTheme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: HomeTheme.cornerRadius)
                    .stroke(HomeTheme.cardBorder, lineWidth: 1)
            )
    }
}

private extension View {
    func homeCard() -> some View { modifier(HomeCardStyle()) }
}

// MARK: - Home Screen

struct HomeScreen: View {

    @State var isScheduled: Bool = true
    @State var isTodaySchedule: Bool = true
    @StateObject private var dashboardVM = DashboardViewModel()

    @StateObject private var reminderTakenVM = ReminderTakenViewModel()
    @StateObject private var requestRefillVM = RefillRequestViewModel()
    @StateObject private var notificationCountVM = NotificationCountViewModel()

    @StateObject private var newsletterVM = NewsletterViewModel()
    @State private var newsletters: [Newsletter] = []

    @State private var schedules: [TodaySchedule] = []
    @State var nextMedication: NextMedication?
    @State var refillReminder: [RefillReminder] = []

    @State private var showSuccessAlert = false
    @State private var successMessage = ""

    @State private var notificationCount = 0

    @State var showNotificationScreen = false
    @AppStorage("loginUserName") private var loginUserName = "Jhon"

    @State private var selectedNewsletter: Newsletter?
    @State private var showNewsletterDetail = false

    @State private var showOfflineAlert = false

    // NEW: quick actions
    @State private var showAddMedication = false
    @State private var showConsultNow = false

    // MARK: - Body

    var body: some View {
        decoratedContent
            .homeScreenAlerts(
                showSuccessAlert: $showSuccessAlert,
                showOfflineAlert: $showOfflineAlert,
                successMessage: successMessage
            )
    }

    private var decoratedContent: some View {
        mainContent
            .background(HomeTheme.background.ignoresSafeArea())
            .navigationBarBackButtonHidden(true)
            .onAppear(perform: loadInitialData)
            .modifier(dashboardObservers)
            .onReceive(NotificationCenter.default.publisher(for: .medicationMarkedAsTaken)) { _ in
                dashboardVM.fetchDashboard(pageNo: 0, pageElements: 10)
            }
            .onReceive(NotificationCenter.default.publisher(for: .medicationAdded)) { _ in
                dashboardVM.fetchDashboard(pageNo: 0, pageElements: 10)
            }
            .fullScreenCover(isPresented: $showConsultNow) {
                ConsultNowScreen()
            }
    }

    // MARK: - Layout split into small pieces

    private var mainContent: some View {
        ZStack {
            scrollContent
            loadingOverlay
            navigationLinks
        }
    }

    private var scrollContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {

                HomeHeaderView(
                    userName: loginUserName,
                    notificationCount: notificationCount,
                    onNotificationTapped: showNotifications
                )
                .padding(.bottom, 8)

                NewsLetterSectionView(newsletters: newsletters, onSelect: selectNewsletter)

                medicationSection

                HomeQuickActionsView(
                    onAppointmentsTapped: { showConsultNow = true },
                    onAddMedicationTapped: { showAddMedication = true }
                )

                scheduleSection
                    .padding(.top, 12)

                RefillSectionView(
                    refillReminders: refillReminder,
                    onRefillTapped: requestRefill,
                    onNotNowTapped: dismissRefill
                )

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 50)
        }
        .refreshable {
            await refreshDashboard()
        }
    }

    @ViewBuilder
    private var medicationSection: some View {
        if isScheduled {
            NextMedicationCardView(
                receiveNextMedication: nextMedication
            ) {
                markNextMedicationAsTaken()
            }
        } else {
            HomeNoMedicationCard()
        }
    }

    private var scheduleSection: some View {
        HomeTodayScheduleSection(schedules: isTodaySchedule ? schedules : [])
    }

    @ViewBuilder
    private var loadingOverlay: some View {
        if isBusy {
            MedicationSkeletonScreen()
        }
    }

    private var isBusy: Bool {
        dashboardVM.isLoading
            || reminderTakenVM.isLoading
            || requestRefillVM.isLoading
            || newsletterVM.isLoading
    }

    @ViewBuilder
    private var navigationLinks: some View {
        HiddenNavigationLink(
            destination: NotificationListScreen(),
            isActive: $showNotificationScreen
        )

        HiddenNavigationLink(
            destination: AddMedicationScreen(),
            isActive: $showAddMedication
        )

        if let selectedNewsletter {
            HiddenNavigationLink(
                destination: NewsletterDetailScreen(newsletter: selectedNewsletter),
                isActive: $showNewsletterDetail
            )
        }
    }

    private var dashboardObservers: DashboardObserversModifier {
        DashboardObserversModifier(
            dashboardVM: dashboardVM,
            reminderTakenVM: reminderTakenVM,
            requestRefillVM: requestRefillVM,
            notificationCountVM: notificationCountVM,
            newsletterVM: newsletterVM,
            onOfflineChange: handleOfflineChange,
            onDashboardResponse: handleDashboardResponse,
            onReminderTakenResponse: handleReminderTakenResponse,
            onReminderError: handleReminderError,
            onRefillResponse: handleRefillResponse,
            onNotificationCountResponse: handleNotificationCountResponse,
            onNewsletterResponse: handleNewsletterResponse
        )
    }

    // MARK: - Simple UI actions

    private func showNotifications() {
        print("Notification tapped")
        showNotificationScreen = true
    }

    private func selectNewsletter(_ newsletter: Newsletter) {
        selectedNewsletter = newsletter
        showNewsletterDetail = true
    }

    private func requestRefill(_ medication: RefillReminder) {
        requestRefillVM.requestRefill(medicationID: medication.id, schedule: "yes")
    }

    private func dismissRefill(_ medication: RefillReminder) {
        requestRefillVM.requestRefill(medicationID: medication.id, schedule: "no")
    }

    private func loadInitialData() {
        dashboardVM.fetchDashboard(pageNo: 0, pageElements: 10)
        notificationCountVM.fetchNotificationCount()
        newsletterVM.fetchNewsletters()
    }

    // MARK: - onChange handlers

    private func handleOfflineChange(_ isOffline: Bool) {
        if isOffline { showOfflineAlert = true }
    }

    private func handleDashboardResponse(_ response: DashboardResponse?) {
        guard let response else { return }

        schedules = response.data.todaySchedule ?? []
        nextMedication = response.data.nextMedication
        refillReminder = response.data.refillReminders ?? []

        isScheduled = nextMedication != nil
        isTodaySchedule = !schedules.isEmpty
    }

    private func handleReminderTakenResponse(_ response: MedicationTakenResponse?) {
        guard let response else { return }
        print(response.message)
        dashboardVM.fetchDashboard(pageNo: 0, pageElements: 10)
    }

    private func handleReminderError(_ error: String?) {
        guard let error else { return }
        print(error)
    }

    private func handleRefillResponse(_ response: RefillRequestResponse?) {
        guard let response else { return }
        successMessage = response.message
        showSuccessAlert = true
        dashboardVM.fetchDashboard(pageNo: 0, pageElements: 10)
    }

    private func handleNotificationCountResponse(_ response: NotificationCountResponse?) {
        guard let response else { return }
        notificationCount = response.notificationCount
    }

    private func handleNewsletterResponse(_ response: NewsletterResponse?) {
        guard let response else { return }
        newsletters = response.data?.data ?? []
    }

    private func markNextMedicationAsTaken() {
        guard let medication = nextMedication else { return }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let today = formatter.string(from: Date())

        reminderTakenVM.markReminderAsTaken(
            medicationID: medication.medicineId,
            time: medication.time,
            scheduledDate: today
        )
    }

    /// Bridges the completion-handler-based fetchDashboard() into the
    /// async world .refreshable expects, so the pull-to-refresh spinner
    /// stays visible until the dashboard has actually finished loading.
    @MainActor
    private func refreshDashboard() async {
        await withCheckedContinuation { continuation in

            dashboardVM.fetchDashboard(pageNo: 0, pageElements: 10)
            notificationCountVM.fetchNotificationCount()
            newsletterVM.fetchNewsletters()

            Task {
                while dashboardVM.isLoading {
                    try? await Task.sleep(nanoseconds: 100_000_000) // 0.1s
                }
                continuation.resume()
            }
        }
    }
}

// MARK: - Header

struct HomeHeaderView: View {

    let userName: String
    let notificationCount: Int
    let onNotificationTapped: () -> Void

    /// "Good morning" / "Good afternoon" / "Good evening" from the device clock.
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return "Good morning"
        case 12..<17: return "Good afternoon"
        default:      return "Good evening"
        }
    }

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting)
                    .font(.custom("Inter18pt-Regular", size: 16))
                    .foregroundColor(HomeTheme.secondary)

                Text("Hello, \(userName)")
                    .font(.custom("Inter18pt-SemiBold", size: 30))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            Spacer()

            NotificationBellButton(
                count: notificationCount,
                action: onNotificationTapped
            )
        }
    }
}

/// Bell inside a rounded square, with a red dot when there are unread notifications.
struct NotificationBellButton: View {

    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(HomeTheme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(HomeTheme.cardBorder, lineWidth: 1)
                    )
                    .frame(width: 52, height: 52)
                    .overlay(
                        Image(systemName: "bell")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(.white)
                    )

                if count > 0 {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 10, height: 10)
                        .offset(x: -9, y: 9)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(count > 0 ? "Notifications, \(count) unread" : "Notifications")
    }
}

// MARK: - Newsletter

struct NewsLetterSectionView: View {

    let newsletters: [Newsletter]
    let onSelect: (Newsletter) -> Void

    var body: some View {
        if !newsletters.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HomeSectionTitle(title: "News letter")

                ForEach(newsletters) { newsletter in
                    HomeNewsletterCard(newsletter: newsletter) {
                        onSelect(newsletter)
                    }
                }
            }
        }
    }
}

struct HomeNewsletterCard: View {

    let newsletter: Newsletter
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.92))
                    .frame(width: 56, height: 56)
                    .overlay(
                        Image(systemName: "doc.text")
                            .font(.system(size: 22, weight: .medium))
                            .foregroundColor(Color(white: 0.25))
                    )

                VStack(alignment: .leading, spacing: 4) {
                    // ⚠️ Rename these two if your Newsletter model uses different property names.
                    Text(newsletter.subject ?? "No Title Found")
                        .font(.custom("Inter18pt-SemiBold", size: 17))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(newsletter.message ?? "No message found")
                        .font(.custom("Inter18pt-Regular", size: 14))
                        .foregroundColor(HomeTheme.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(HomeTheme.secondary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .homeCard()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - No Medication

struct HomeNoMedicationCard: View {

    var body: some View {
        HStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 16)
                .fill(HomeTheme.greenTile)
                .frame(width: 60, height: 60)
                .overlay(
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundColor(HomeTheme.green)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text("No medication today")
                    .font(.custom("Inter18pt-SemiBold", size: 18))
                    .foregroundColor(.white)

                Text("Enjoy your day! Nothing is scheduled.")
                    .font(.custom("Inter18pt-Regular", size: 14))
                    .foregroundColor(HomeTheme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .homeCard()
    }
}

// MARK: - Quick Actions

struct HomeQuickActionsView: View {

    let onAppointmentsTapped: () -> Void
    let onAddMedicationTapped: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            HomeQuickActionCard(
                icon: "calendar.badge.plus",
                iconColor: HomeTheme.blue,
                tileColor: HomeTheme.blueTile,
                title: "Appointments",
                subtitle: "Book a doctor visit",
                action: onAppointmentsTapped
            )

            HomeQuickActionCard(
                icon: "pills",
                iconColor: HomeTheme.green,
                tileColor: HomeTheme.greenTile,
                title: "Add medication",
                subtitle: "Set a new reminder",
                action: onAddMedicationTapped
            )
        }
    }
}

//struct HomeQuickActionCard: View {
//
//    let icon: String
//    let iconColor: Color
//    let tileColor: Color
//    let title: String
//    let subtitle: String
//    let action: () -> Void
//
//    var body: some View {
//        Button(action: action) {
//            VStack(alignment: .leading, spacing: 0) {
//                RoundedRectangle(cornerRadius: 16)
//                    .fill(tileColor)
//                    .frame(width: 60, height: 60)
//                    .overlay(
//                        Image(systemName: icon)
//                            .font(.system(size: 22, weight: .medium))
//                            .foregroundColor(iconColor)
//                    )
//
//                Spacer(minLength: 28)
//
//                Text(title)
//                    .font(.custom("Inter18pt-SemiBold", size: 17))
//                    .foregroundColor(.white)
//                    .lineLimit(1)
//                    .minimumScaleFactor(0.8)
//
//                Text(subtitle)
//                    .font(.custom("Inter18pt-Regular", size: 14))
//                    .foregroundColor(HomeTheme.secondary)
//                    .lineLimit(1)
//                    .minimumScaleFactor(0.8)
//                    .padding(.top, 2)
//            }
//            .padding(18)
//            .frame(maxWidth: .infinity, minHeight: 200, alignment: .topLeading)
//            .homeCard()
//        }
//        .buttonStyle(.plain)
//    }
//}

struct HomeQuickActionCard: View {

    let icon: String
    let iconColor: Color
    let tileColor: Color
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(tileColor)
                    .frame(width: 60, height: 60)
                    .overlay(
                        Image(systemName: icon)
                            .font(.system(size: 22, weight: .medium))
                            .foregroundColor(iconColor)
                    )

                Text(title)
                    .font(.custom("Inter18pt-SemiBold", size: 17))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.top, 20)          // gap between icon and title

                Text(subtitle)
                    .font(.custom("Inter18pt-Regular", size: 14))
                    .foregroundColor(HomeTheme.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.top, 2)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .homeCard()
        }
        .buttonStyle(.plain)
    }
}




// MARK: - Today's Schedule

struct HomeTodayScheduleSection: View {

    let schedules: [TodaySchedule]

    /// Rows shown on the home screen; "View all" opens the full list.
    private let previewCount = 5
    @State private var showAllSchedules = false

    private var visibleSchedules: [TodaySchedule] {
        Array(schedules.prefix(previewCount))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HomeSectionTitle(title: "Today's schedule")

                Spacer()

                //if schedules.count > previewCount {
                    Button("View all") {
                        showAllSchedules = true
                    }
                    .font(.custom("Inter18pt-Regular", size: 16))
                    .foregroundColor(HomeTheme.secondary)
                    .buttonStyle(.plain)
                //}
            }

            if schedules.isEmpty {
                Text("Nothing scheduled for today.")
                    .font(.custom("Inter18pt-Regular", size: 14))
                    .foregroundColor(HomeTheme.secondary)
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .homeCard()
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(visibleSchedules.enumerated()), id: \.element.id) { index, schedule in
                        HomeScheduleRow(schedule: schedule)

                        if index < visibleSchedules.count - 1 {
                            Divider()
                                .overlay(Color.white.opacity(0.08))
                        }
                    }
                }
                .padding(.horizontal, 18)
                .homeCard()
            }
        }
        .navigationDestination(isPresented: $showAllSchedules) {
            TodaysScheduleListScreen(schedules: schedules)
        }
    }
}

struct HomeScheduleRow: View {

    let schedule: TodaySchedule

    var body: some View {
        HStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 14)
                .fill(HomeTheme.iconTile)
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

                Text(schedule.time)
                    .font(.custom("Inter18pt-Regular", size: 14))
                    .foregroundColor(HomeTheme.secondary)
            }

            Spacer()

            HomeStatusBadge(status: schedule.status)
        }
        .padding(.vertical, 14)
    }
}

/// Coloured pill for a dose status: missed, taken, upcoming, pending.
struct HomeStatusBadge: View {

    let status: String

    private var colors: (text: Color, background: Color) {
        switch status.lowercased() {
        case "missed":              return (HomeTheme.missedText, HomeTheme.missedBg)
        case "taken":               return (HomeTheme.takenText, HomeTheme.takenBg)
        case "upcoming", "pending": return (HomeTheme.upcomingText, HomeTheme.upcomingBg)
        default:                    return (HomeTheme.secondary, HomeTheme.iconTile)
        }
    }

    var body: some View {
        Text(status.capitalized)
            .font(.custom("Inter18pt-Regular", size: 14))
            .foregroundColor(colors.text)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(colors.background)
            )
    }
}

// MARK: - Shared pieces

struct HomeSectionTitle: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.custom("Inter18pt-SemiBold", size: 20))
            .foregroundColor(.white)
    }
}

//struct RefillSectionView: View {
//
//    let refillReminders: [RefillReminder]
//    let onRefillTapped: (RefillReminder) -> Void
//    let onNotNowTapped: (RefillReminder) -> Void
//
//    var body: some View {
//        ForEach(refillReminders) { medication in
//            RefillReminderCardView(
//                medication: medication,
//                onTappedRefill: { onRefillTapped(medication) },
//                onTappedNotNow: { onNotNowTapped(medication) }
//            )
//        }
//    }
//}

struct RefillSectionView: View {

    let refillReminders: [RefillReminder]
    let onRefillTapped: (RefillReminder) -> Void
    let onNotNowTapped: (RefillReminder) -> Void

    var body: some View {
        if !refillReminders.isEmpty {
            VStack(alignment: .leading, spacing: 12) {

                HomeSectionTitle(title: "Refill reminders")

                ForEach(refillReminders) { medication in
                    RefillReminderCardView(
                        medication: medication,
                        onTappedRefill: { onRefillTapped(medication) },
                        onTappedNotNow: { onNotNowTapped(medication) }
                    )
                }
            }
        }
    }
}


struct HiddenNavigationLink<Destination: View>: View {

    let destination: Destination
    @Binding var isActive: Bool

    var body: some View {
        NavigationLink(
            destination: destination,
            isActive: $isActive
        ) {
            EmptyView()
        }
        .hidden()
    }
}

#Preview {
    HomeScreen()
}
