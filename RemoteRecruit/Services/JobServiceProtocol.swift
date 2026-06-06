// RemoteRecruit/Services/JobServiceProtocol.swift

import Foundation

/// Abstraction over the job data source. Views never depend on this directly —
/// only ViewModels do, via constructor injection.
protocol JobServiceProtocol {
    func fetchJobs(query: String) async throws -> [Job]
    func fetchJobDetail(id: Int) async throws -> Job
}

/// Domain-level errors produced by a `JobServiceProtocol` implementation.
/// Network-layer failures are wrapped into `.network` so ViewModels reason about
/// a single error type.
enum JobServiceError: LocalizedError, Equatable {
    case network(NetworkError)
    case notFound
    case unknown

    /// A user-presentable message for the error state.
    var userMessage: String {
        switch self {
        case .network(let networkError):
            switch networkError {
            case .noNetwork:
                return "You appear to be offline. Check your connection and try again."
            case .httpError:
                return "The job service is temporarily unavailable. Please try again."
            case .decodingError:
                return "We received an unexpected response. Please try again."
            case .invalidURL:
                return "Something went wrong building the request. Please try again."
            }
        case .notFound:
            return "We couldn't find that job. It may no longer be available."
        case .unknown:
            return "Something went wrong. Please try again."
        }
    }

    var errorDescription: String? { userMessage }
}
