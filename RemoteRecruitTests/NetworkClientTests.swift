// RemoteRecruitTests/NetworkClientTests.swift

import XCTest
@testable import RemoteRecruit

final class NetworkClientTests: XCTestCase {

    private var client: NetworkClient!

    override func setUp() {
        super.setUp()
        client = NetworkClient(session: MockURLProtocol.makeSession())
    }

    override func tearDown() {
        MockURLProtocol.requestHandler = nil
        client = nil
        super.tearDown()
    }

    private func makeRequest() -> URLRequest {
        // Force-unwrap is acceptable in test code with a known-good literal URL.
        URLRequest(url: URL(string: "https://remotive.com/api/remote-jobs")!)
    }

    func test_fetchJobs_decodesValidResponse() async throws {
        let json = """
        {
          "jobs": [
            {
              "id": 1,
              "title": "iOS Engineer",
              "company_name": "Apple",
              "candidate_required_location": "Worldwide",
              "salary": "$150k",
              "description": "<p>Build apps</p>",
              "job_type": "full_time",
              "url": "https://example.com/1",
              "company_logo_url": null,
              "tags": ["Engineering", "iOS"],
              "publication_date": "2026-06-01T09:00:00"
            }
          ]
        }
        """.data(using: .utf8) ?? Data()

        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: request.url ?? URL(fileURLWithPath: "/"),
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            ) ?? HTTPURLResponse()
            return (response, json)
        }

        let result: RemotiveResponse = try await client.fetch(makeRequest())

        XCTAssertEqual(result.jobs.count, 1)
        let job = try XCTUnwrap(result.jobs.first)
        XCTAssertEqual(job.id, 1)
        XCTAssertEqual(job.title, "iOS Engineer")
        XCTAssertEqual(job.companyName, "Apple")
        XCTAssertNil(job.companyLogoUrl)
        XCTAssertEqual(job.tags, ["Engineering", "iOS"])
    }

    func test_fetchJobs_throwsOnHTTPError() async {
        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: request.url ?? URL(fileURLWithPath: "/"),
                statusCode: 500,
                httpVersion: nil,
                headerFields: nil
            ) ?? HTTPURLResponse()
            return (response, Data())
        }

        do {
            let _: RemotiveResponse = try await client.fetch(makeRequest())
            XCTFail("Expected an HTTP error to be thrown")
        } catch let error as NetworkError {
            XCTAssertEqual(error, .httpError(500))
        } catch {
            XCTFail("Expected NetworkError.httpError, got \(error)")
        }
    }

    func test_fetchJobs_throwsDecodingErrorOnMalformedJSON() async {
        let badJSON = "{ not valid json".data(using: .utf8) ?? Data()
        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: request.url ?? URL(fileURLWithPath: "/"),
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            ) ?? HTTPURLResponse()
            return (response, badJSON)
        }

        do {
            let _: RemotiveResponse = try await client.fetch(makeRequest())
            XCTFail("Expected a decoding error to be thrown")
        } catch let error as NetworkError {
            XCTAssertEqual(error, .decodingError)
        } catch {
            XCTFail("Expected NetworkError.decodingError, got \(error)")
        }
    }
}
