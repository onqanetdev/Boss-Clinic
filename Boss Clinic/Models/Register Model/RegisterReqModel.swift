//
//  RegisterReqModel.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 13/07/26.
//

import Foundation



struct RegisterReqModel {
    let name: String
    let email: String
    let phone: String
    let password: String
    let confirmPassword: String
    let verifyOTP: Bool
}

