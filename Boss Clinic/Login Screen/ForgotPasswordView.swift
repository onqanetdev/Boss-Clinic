//
//  ForgotPasswordView.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 10/12/26.
//

import Foundation
import SwiftUI



struct ForgotPasswordView: View {

    @Environment(\.dismiss) private var dismiss

    @State var email: String
    @State private var emailError: String? = nil
    @State private var showOfflineAlert = false

    @StateObject private var forgotPasswordVM = ForgotPasswordViewModel()

    var body: some View {
        ZStack {

            Color.black.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    // MARK: Close button
                    HStack {
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(Color.white.opacity(0.1)))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.bottom, 20)

                    if forgotPasswordVM.isResetLinkSent {
                        successContent
                    } else {
                        formContent
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 40)
            }
            .scrollDismissesKeyboard(.interactively)

            // Loader Overlay
            if forgotPasswordVM.isLoading {
                ZStack {
                    Color.black.opacity(0.4)
                        .ignoresSafeArea()

                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)
                }
            }
        }
        .onChange(of: forgotPasswordVM.isOffline) { offline in
            if offline {
                showOfflineAlert = true
            }
        }
        // API error (e.g. "No account found with this email address.") shows under the field
        .onChange(of: forgotPasswordVM.errorMessage) { message in
            if let message {
                emailError = message
            }
        }
        .alert("No Internet Connection", isPresented: $showOfflineAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Please check your internet connection and try again.")
        }
    }

    // MARK: - Email form

    private var formContent: some View {
        VStack(alignment: .leading, spacing: 0) {

            iconCircle(systemName: "lock.rotation", tint: .white)
                .padding(.bottom, 24)

            Text("Forgot Password")
                .font(.custom("Inter24pt-Bold", size: 24))
                .foregroundColor(.white)
                .padding(.bottom, 8)

            Text("Enter your registered email and we'll send you a link to reset your password.")
                .font(.custom("Inter18pt-Regular", size: 14))
                .foregroundColor(.white.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 30)

            Text("Email")
                .font(.custom("Inter18pt-SemiBold", size: 16))
                .foregroundColor(.white)
                .padding(.bottom, 10)

            CustomTextField(
                text: $email,
                placeholder: "Enter your email",
                prefixImage: "mailbox",
                keyboardType: .emailAddress,
                textContentType: .emailAddress
            )
            .onChange(of: email) { _ in
                emailError = nil
            }
            .padding(.bottom, 10)

            if let emailError {
                Text(emailError)
                    .font(.custom("Inter18pt-Regular", size: 12))
                    .foregroundColor(.red)
            }

            PrimaryButton(title: "Send Reset Link") {
                handleSendTap()
            }
            .padding(.top, 20)
        }
    }

    // MARK: - Success state

    private var successContent: some View {
        VStack(spacing: 16) {

            iconCircle(systemName: "envelope.badge", tint: .green)
                .padding(.top, 40)

            Text("Check Your Email")
                .font(.custom("Inter24pt-Bold", size: 24))
                .foregroundColor(.white)

            Text(forgotPasswordVM.successMessage ?? "We have emailed your password reset link.")
                .font(.custom("Inter18pt-Regular", size: 14))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)

            Text(email.trimmingCharacters(in: .whitespaces))
                .font(.custom("Inter18pt-SemiBold", size: 14))
                .foregroundColor(.white)

            Text("Open the link in the email, set a new password, then come back and log in.")
                .font(.custom("Inter18pt-Regular", size: 12))
                .foregroundColor(.white.opacity(0.45))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 10)

            PrimaryButton(title: "Back to Login") {
                dismiss()
            }
            .padding(.top, 14)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Helpers

    private func iconCircle(systemName: String, tint: Color) -> some View {
        ZStack {
            Circle()
                .fill(tint.opacity(0.12))
                .frame(width: 72, height: 72)

            Image(systemName: systemName)
                .font(.system(size: 28, weight: .semibold))
                .foregroundColor(tint)
        }
    }

    private func handleSendTap() {

        emailError = nil

        let trimmedEmail = email.trimmingCharacters(in: .whitespaces)

        guard Validators.isValidEmail(trimmedEmail) else {
            emailError = "Please enter a valid email address."
            return
        }

        forgotPasswordVM.sendResetLink(email: trimmedEmail)
    }
}

#Preview {
    ForgotPasswordView(email: "")
}


