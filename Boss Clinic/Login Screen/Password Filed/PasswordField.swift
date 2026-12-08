//
//  PasswordField.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 08/12/26.
//

import Foundation
import SwiftUI


struct PasswordField: View {

    @Binding var text: String
    let placeholder: String
    /// `.password` for login, `.newPassword` for sign up
    var contentType: UITextContentType = .password

    @State private var isVisible = false

    var body: some View {
        HStack(spacing: 14) {

            Image("password")
                .resizable()
                .scaledToFit()
                .frame(width: 22, height: 22)

            Group {
                if isVisible {
                    TextField(
                        "",
                        text: $text,
                        prompt: Text(placeholder).foregroundColor(.white.opacity(0.35))
                    )
                } else {
                    SecureField(
                        "",
                        text: $text,
                        prompt: Text(placeholder).foregroundColor(.white.opacity(0.35))
                    )
                }
            }
            .font(.custom("Inter18pt-Regular", size: 15))
            .foregroundColor(.white)
            .tint(.white)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .textContentType(contentType)

            Button {
                isVisible.toggle()
            } label: {
                Image(systemName: isVisible ? "eye.slash" : "eye")
                    .font(.system(size: 15))
                    .foregroundColor(.white.opacity(0.5))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
    }
}
