//
//  RegisterResponse.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 13/07/26.
//

import Foundation


// MARK: - Register Response
//
// The API returns two different `data` shapes:
//
//  verify_otp = false → registered and logged in straight away
//    { "user": { ... }, "token": "..." }
//
//  verify_otp = true  → OTP sent, user must verify on the next screen
//    { "message": "...", "phone": "...", "otp": "..." }
//
// Every field is optional so both shapes decode with the same model.

struct RegisterResponse: Codable {
    let success: Bool
    let message: String
    let data: RegisterData
}

// MARK: - Register Data

struct RegisterData: Codable {

    // verify_otp = false
    let user: RegisteredUser?
    let token: String?

    // verify_otp = true
    let message: String?
    let phone: String?
    let otp: String?
}

// MARK: - Registered User

struct RegisteredUser: Codable {
    let id: String
    let name: String
    let email: String?
    let phone: String?
    let isActive: Bool?
    let appLink: Int?
    let createdAt: String?
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case email
        case phone
        case isActive = "is_active"
        case appLink = "app_link"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

