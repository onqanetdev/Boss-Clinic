//
//  EmailLoginResponse.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 08/12/26.
//

import Foundation



// MARK: - Email Login Response

struct EmailLoginResponse: Codable, Equatable {
    let success: Bool
    let message: String
    let data: EmailLoginData
}

// MARK: - Email Login Data

struct EmailLoginData: Codable, Equatable {
    let user: EmailLoginUser
    let token: String
}

// MARK: - Email Login User
//
// Only the fields the app needs are decoded; the rest of the user object
// (avatar, height, medical_history, …) is ignored. Everything that can be
// null is optional. `app_link` is left out on purpose: this API sends it
// as a string ("1") while register sends a number (1).

struct EmailLoginUser: Codable, Equatable {
    let id: String
    let name: String
    let email: String?
    let phone: String?
    let isActive: Bool?
    let isProfileComplete: Bool?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case email
        case phone
        case isActive = "is_active"
        case isProfileComplete = "is_profile_complete"
    }
}

