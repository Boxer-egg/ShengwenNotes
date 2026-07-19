import XCTest
@testable import ShengwenNotes

final class AISummaryServiceTests: XCTestCase {
    func testMissingAPIKeyThrowsError() async {
        let service = AISummaryService(apiKey: "", baseURL: "https://api.openai.com/v1", model: "gpt-4o-mini")
        do {
            _ = try await service.summarize(transcript: "你好")
            XCTFail("Expected error")
        } catch {
            XCTAssertEqual(error as? AppError, .apiKeyMissing)
        }
    }

    func testParseValidJSONResponse() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockOpenAIURLProtocol.self]
        let session = URLSession(configuration: config)

        MockOpenAIURLProtocol.mockResponse = """
        {"choices":[{"message":{"content":"{\\\"keywords\\\":[\\\"测试\\\"],\\\"todos\\\":[\\\"完成测试\\\"]}"}}]}
        """

        let service = AISummaryService(apiKey: "test-key", baseURL: "https://api.openai.com/v1", model: "gpt-4o-mini", urlSession: session)
        let result = try await service.summarize(transcript: "测试对话")
        XCTAssertEqual(result.keywords, ["测试"])
        XCTAssertEqual(result.todos, ["完成测试"])
    }
}

final class MockOpenAIURLProtocol: URLProtocol {
    static var mockResponse: String = ""

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let data = MockOpenAIURLProtocol.mockResponse.data(using: .utf8) ?? Data()
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)
        client?.urlProtocol(self, didReceive: response!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
