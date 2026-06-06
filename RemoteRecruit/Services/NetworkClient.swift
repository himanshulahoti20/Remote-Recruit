// RemoteRecruit/Services/NetworkClient.swift

import Foundation

/// Low-level networking errors surfaced by `NetworkClient`.
enum NetworkError: LocalizedError, Equatable {
    case invalidURL
    case httpError(Int)
    case decodingError
    case noNetwork

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The request address was invalid."
        case .httpError(let code):
            return "The server responded with an error (status \(code))."
        case .decodingError:
            return "The server response could not be read."
        case .noNetwork:
            return "No internet connection."
        }
    }
}

/// A thin, testable wrapper around `URLSession` that performs a request and
/// decodes the JSON response into a `Decodable` type.
struct NetworkClient {
    private let session: URLSession
    private let decoder: JSONDecoder

    init(session: URLSession = .shared, decoder: JSONDecoder = JSONDecoder()) {
        self.session = session
        self.decoder = decoder
    }

    func fetch<T: Decodable>(_ request: URLRequest) async throws -> T {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let urlError as URLError {
            // Preserve cooperative cancellation — do not remap it to a network error.
            if urlError.code == .cancelled {
                throw CancellationError()
            }
            if urlError.code == .notConnectedToInternet || urlError.code == .networkConnectionLost {
                throw NetworkError.noNetwork
            }
            throw NetworkError.noNetwork
        } catch is CancellationError {
            throw CancellationError()
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.decodingError
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            throw NetworkError.httpError(httpResponse.statusCode)
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw NetworkError.decodingError
        }
    }
}
