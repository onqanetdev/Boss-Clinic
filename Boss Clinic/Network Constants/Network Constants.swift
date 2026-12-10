//
//  Network Constants.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 13/07/26.
//

import Foundation


enum APIEndpoint: String {
    case register = "register"
    case login = "login"
    case verifyOTP = "verify-otp"
    case profile = "profile"
    case privacyPolicy = "privacy-policy"
    case terms = "terms"
    case contacts = "contacts"
    case fcmtoken = "fcmtoken"
    case dashboard = "dashboard/today"
    case medication = "medication"
    case notificationSettings = "settings/notifications"
    case medicationOverview = "medication-overview"
    case reminderTakenByTime = "reminders/take-by-time"
    case refillRequest = "refill-request"
    case notificationList = "notifications"
    case logout = "logout"
    case notificationCount = "count-notification"
    case readNotification = "read-notification"
    case createAppointment = "appointments/patient-booking"
    case newsletters = "newsletters"
    case appointmentList = "my-appointments"
    case appointmentStatus = "appointments/status"
    
    case medicationType = "patient-medication-type"
    case patientAddMedication = "patient-add-medication"
    case forgotPassword = "forgot-password"
    case patientDeleteMedication = "patient-delete-medication"
    case patientEditMedication = "patient-edit-medication"
    
}


//let baseURL = "https://onqanet.net/dev_waqueel01/bossclinic/public/api/"
let baseURL = "https://a.bossclinic.com.au/api/"

