//
//  ForgotPasswordAPICaller.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 10/12/26.
//

import Foundation





class ForgotPasswordAPICaller {

    static let shared = ForgotPasswordAPICaller()

    func sendResetLink(
        email: String,
        completion: @escaping (Result<ForgotPasswordResponse, NetworkError>) -> Void) {

            // ✅ Internet check
            guard NetworkMonitor.shared.isConnected else {
                DispatchQueue.main.async {
                    completion(.failure(.noInternet))
                }
                return
            }

            let urlString = baseURL + APIEndpoint.forgotPassword.rawValue

            guard let url = URL(string: urlString) else {
                completion(.failure(.urlError))
                return
            }

            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("application/json", forHTTPHeaderField: "Accept")

            let body: [String: Any] = [
                "email": email
            ]

            request.httpBody = try? JSONSerialization.data(withJSONObject: body)

            URLSession.shared.dataTask(with: request) { data, response, error in

                if let error = error {
                    print("❌ FORGOT PASSWORD ERROR: \(error.localizedDescription)")

                    DispatchQueue.main.async {
                        completion(.failure(.serverError))
                    }
                    return
                }

                guard let httpResponse = response as? HTTPURLResponse,
                      let data = data else {

                    DispatchQueue.main.async {
                        completion(.failure(.serverError))
                    }
                    return
                }

                print("📌 FORGOT PASSWORD STATUS CODE: \(httpResponse.statusCode)")

                if let json = String(data: data, encoding: .utf8) {
                    print("📌 FORGOT PASSWORD RESPONSE: \(json)")
                }

                if (200...299).contains(httpResponse.statusCode) {

                    do {

                        let response = try JSONDecoder().decode(ForgotPasswordResponse.self, from: data)

                        DispatchQueue.main.async {
                            completion(.success(response))
                        }

                    } catch {

                        print("❌ FORGOT PASSWORD DECODING ERROR: \(error)")

                        DispatchQueue.main.async {
                            completion(.failure(.decodingError))
                        }
                    }

                } else if let errorResponse = try? JSONDecoder().decode(APIErrorResponse.self, from: data) {

                    // e.g. "No account found with this email address."
                    let message = errorResponse.errors?.email?.first
                    ?? errorResponse.message
                    ?? "Something went wrong."

                    DispatchQueue.main.async {
                        completion(.failure(.validationError(message)))
                    }

                } else {

                    DispatchQueue.main.async {
                        completion(.failure(.serverError))
                    }
                }

            }.resume()
        }
}
