// RemoteRecruit/Services/RemotiveJobService.swift

import Foundation

/// Top-level shape of the Remotive `/api/remote-jobs` response.
struct RemotiveResponse: Decodable {
    let jobs: [Job]
}

/// Live implementation backed by the public Remotive API.
///
/// Base URL: `https://remotive.com/api/remote-jobs`
/// - `fetchJobs(query:)`  → `GET ?search={query}` (empty search returns the
///   latest jobs, limited to 20 to keep payloads small and respectful of the
///   free, unauthenticated endpoint).
/// - `fetchJobDetail(id:)` → Remotive has no single-job endpoint, so we query
///   the list and select the matching record.
struct RemotiveJobService: JobServiceProtocol {
    private let client: NetworkClient
    private let baseURLString = "https://remotive.com/api/remote-jobs"
    private let defaultLimit = 20

    init(client: NetworkClient = NetworkClient()) {
        self.client = client
    }

    func fetchJobs(query: String) async throws -> [Job] {
        let request = try makeRequest(query: query)
        do {
            let response: RemotiveResponse = try await client.fetch(request)
            return response.jobs
        } catch let networkError as NetworkError {
            throw JobServiceError.network(networkError)
        } catch {
            throw JobServiceError.unknown
        }
    }

    func fetchJobDetail(id: Int) async throws -> Job {
        // The list endpoint already contains full descriptions; re-fetch and
        // select the matching job so the detail screen always has complete data.
        let request = try makeRequest(query: "")
        do {
            let response: RemotiveResponse = try await client.fetch(request)
            guard let job = response.jobs.first(where: { $0.id == id }) else {
                throw JobServiceError.notFound
            }
            return job
        } catch let serviceError as JobServiceError {
            throw serviceError
        } catch let networkError as NetworkError {
            throw JobServiceError.network(networkError)
        } catch {
            throw JobServiceError.unknown
        }
    }

    // MARK: - Request building

    private func makeRequest(query: String) throws -> URLRequest {
        guard var components = URLComponents(string: baseURLString) else {
            throw JobServiceError.network(.invalidURL)
        }

        var items: [URLQueryItem] = []
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedQuery.isEmpty {
            items.append(URLQueryItem(name: "limit", value: String(defaultLimit)))
        } else {
            items.append(URLQueryItem(name: "search", value: trimmedQuery))
        }
        components.queryItems = items

        guard let url = components.url else {
            throw JobServiceError.network(.invalidURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }
}
