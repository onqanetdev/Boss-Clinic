//
//  EditMedicationAPICaller.swift
//  Boss Clinic
//

import Foundation

class EditMedicationAPICaller {

    static let shared = EditMedicationAPICaller()

    /// Sends the edited medication as a raw JSON body, matching the Postman request.
    func editMedication(
        body: [String: Any],
        completion: @escaping (Result<EditMedicationResponse, NetworkError>) -> Void
    ) {

        // ✅ Internet check
        guard NetworkMonitor.shared.isConnected else {
            DispatchQueue.main.async {
                completion(.failure(.noInternet))
            }
            return
        }

        // ✅ Access token (saved at login)
        guard let token = UserDefaults.standard.string(forKey: "accessToken"),
              !token.isEmpty else {
            print("❌ EDIT MEDICATION: No access token found")
            DispatchQueue.main.async {
                SessionManager.shared.logout()
            }
            return
        }

        let urlString = baseURL + APIEndpoint.patientEditMedication.rawValue

        guard let url = URL(string: urlString) else {
            completion(.failure(.urlError))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        print("📌 EDIT MEDICATION URL: \(urlString)")
        if let httpBody = request.httpBody,
           let bodyString = String(data: httpBody, encoding: .utf8) {
            print("📌 EDIT MEDICATION BODY: \(bodyString)")
        }

        URLSession.shared.dataTask(with: request) { data, response, error in

            if let error = error {
                print("❌ EDIT MEDICATION ERROR: \(error.localizedDescription)")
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

            print("📌 EDIT MEDICATION STATUS CODE: \(httpResponse.statusCode)")

            if let json = String(data: data, encoding: .utf8) {
                print("📌 EDIT MEDICATION RESPONSE: \(json)")
            }

            switch httpResponse.statusCode {

            case 200...299:
                do {
                    let response = try JSONDecoder().decode(EditMedicationResponse.self, from: data)
                    print("✅ \(response.message)")

                    DispatchQueue.main.async {
                        completion(.success(response))
                    }
                } catch {
                    print("❌ EDIT MEDICATION DECODING ERROR: \(error)")
                    DispatchQueue.main.async {
                        completion(.failure(.decodingError))
                    }
                }

            case 401:
                print("❌ EDIT MEDICATION: Unauthorized, logging out")
                DispatchQueue.main.async {
                    SessionManager.shared.logout()
                }

            default:
                let message = (try? JSONDecoder().decode(APIErrorResponse.self, from: data))?.message
                    ?? "Something went wrong. Please try again."

                DispatchQueue.main.async {
                    completion(.failure(.validationError(message)))
                }
            }

        }.resume()
    }
}

