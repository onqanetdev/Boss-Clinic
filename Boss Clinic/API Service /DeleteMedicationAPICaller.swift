//
//  DeleteMedicationAPICaller.swift
//  Boss Clinic
//
//  Created by Faizan Khan on 10/12/26.
//

import Foundation


class DeleteMedicationAPICaller {

    static let shared = DeleteMedicationAPICaller()

    func deleteMedication(
        medicationID: String,
        completion: @escaping (Result<DeleteMedicationResponse, NetworkError>) -> Void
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
            print("❌ DELETE MEDICATION: No access token found")
            DispatchQueue.main.async {
                SessionManager.shared.logout()
            }
            return
        }

        let urlString = baseURL + APIEndpoint.patientDeleteMedication.rawValue

        guard let url = URL(string: urlString) else {
            completion(.failure(.urlError))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"

        // Postman sends this as form-data, so build a multipart body
        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        request.httpBody = multipartBody(
            fields: ["medication_id": medicationID],
            boundary: boundary
        )

        print("📌 DELETE MEDICATION URL: \(urlString)")
        print("📌 DELETE MEDICATION ID: \(medicationID)")

        URLSession.shared.dataTask(with: request) { data, response, error in

            if let error = error {
                print("❌ DELETE MEDICATION ERROR: \(error.localizedDescription)")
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

            print("📌 DELETE MEDICATION STATUS CODE: \(httpResponse.statusCode)")

            if let json = String(data: data, encoding: .utf8) {
                print("📌 DELETE MEDICATION RESPONSE: \(json)")
            }

            switch httpResponse.statusCode {

            case 200...299:
                do {
                    let response = try JSONDecoder().decode(DeleteMedicationResponse.self, from: data)
                    print("✅ \(response.message)")

                    DispatchQueue.main.async {
                        completion(.success(response))
                    }
                } catch {
                    print("❌ DELETE MEDICATION DECODING ERROR: \(error)")
                    DispatchQueue.main.async {
                        completion(.failure(.decodingError))
                    }
                }

            case 401:
                print("❌ DELETE MEDICATION: Unauthorized, logging out")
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

    // MARK: - Multipart helper

    private func multipartBody(fields: [String: String], boundary: String) -> Data {
        var body = Data()

        for (key, value) in fields {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(value)\r\n".data(using: .utf8)!)
        }

        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        return body
    }
}
