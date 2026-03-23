import Foundation
import UIKit

class AliyunOSSManager {
    static let shared = AliyunOSSManager()

    private struct UploadPayload: Codable {
        let url: String
    }

    func uploadImage(_ image: UIImage, path: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let data = image.jpegData(compressionQuality: 0.8) else {
            completion(.failure(NSError(
                domain: "ImageError",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "Failed to convert image to data"]
            )))
            return
        }

        guard let url = URL(string: APIConfig.baseURL + "/api/v1/character/upload-image") else {
            completion(.failure(NSError(
                domain: "UploadError",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "Invalid upload URL"]
            )))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"

        if let authorization = AppSession.authorizationHeader() {
            request.setValue(authorization, forHTTPHeaderField: "Authorization")
        }

        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(path)_\(UUID().uuidString).jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(data)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        URLSession.shared.dataTask(with: request) { data, _, error in
            if let error = error {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
                return
            }

            guard let data = data else {
                DispatchQueue.main.async {
                    completion(.failure(NSError(
                        domain: "UploadError",
                        code: -1,
                        userInfo: [NSLocalizedDescriptionKey: "No upload response"]
                    )))
                }
                return
            }

            do {
                let response = try JSONDecoder().decode(APIResponse<UploadPayload>.self, from: data)
                guard response.code == 200, let payload = response.data else {
                    throw NSError(
                        domain: "UploadError",
                        code: response.code,
                        userInfo: [NSLocalizedDescriptionKey: response.message ?? "Upload failed"]
                    )
                }

                let finalURL = payload.url.hasPrefix("/") ? APIConfig.baseURL + payload.url : payload.url
                DispatchQueue.main.async {
                    completion(.success(finalURL))
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }.resume()
    }
}
