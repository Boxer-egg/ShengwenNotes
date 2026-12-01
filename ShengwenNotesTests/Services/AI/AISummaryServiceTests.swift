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

    func testParseStructuredJSONResponse() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockOpenAIURLProtocol.self]
        let session = URLSession(configuration: config)
        MockOpenAIURLProtocol.statusCode = 200

        MockOpenAIURLProtocol.mockResponse = """
        {"choices":[{"message":{"content":"{\\\"keywords\\\":[{\\\"text\\\":\\\"测试\\\",\\\"refs\\\":[1,3]}],\\\"todos\\\":[{\\\"task\\\":\\\"完成测试\\\",\\\"assignee\\\":\\\"张三\\\",\\\"due\\\":\\\"周五\\\",\\\"refs\\\":[2]}]}"}}]}
        """

        let service = AISummaryService(apiKey: "test-key", baseURL: "https://api.openai.com/v1", model: "gpt-4o-mini", urlSession: session)
        let result = try await service.summarize(transcript: "1. 测试对话")
        XCTAssertEqual(result.keywords, [SummaryKeyword(text: "测试", refs: [1, 3])])
        XCTAssertEqual(result.todos, [ActionItem(task: "完成测试", assignee: "张三", due: "周五", refs: [2])])
    }

    func testParseLegacyPlainStringArrays() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockOpenAIURLProtocol.self]
        let session = URLSession(configuration: config)
        MockOpenAIURLProtocol.statusCode = 200

        MockOpenAIURLProtocol.mockResponse = """
        {"choices":[{"message":{"content":"{\\\"keywords\\\":[\\\"测试\\\"],\\\"todos\\\":[\\\"完成测试\\\"]}"}}]}
        """

        let service = AISummaryService(apiKey: "test-key", baseURL: "https://api.openai.com/v1", model: "gpt-4o-mini", urlSession: session)
        let result = try await service.summarize(transcript: "测试对话")
        XCTAssertEqual(result.keywords, [SummaryKeyword(text: "测试", refs: [])])
        XCTAssertEqual(result.todos, [ActionItem(task: "完成测试", assignee: nil, due: nil, refs: [])])
    }

    func testUnauthorizedResponseThrowsAPIKeyInvalid() async {
        await assertStatusCode(401, throws: .apiKeyInvalid)
    }

    func testRateLimitResponseThrowsFriendlyError() async {
        await assertStatusCode(429, throws: .unknown("请求过于频繁或额度不足，请稍后重试"))
    }

    func testNotFoundResponseThrowsBaseURLHint() async {
        await assertStatusCode(404, throws: .unknown("接口地址不存在，请检查 Base URL 配置"))
    }

    func testTrailingSlashBaseURLProducesValidPath() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockOpenAIURLProtocol.self]
        let session = URLSession(configuration: config)
        MockOpenAIURLProtocol.statusCode = 200
        MockOpenAIURLProtocol.mockResponse = """
        {"choices":[{"message":{"content":"{\\\"keywords\\\":[],\\\"todos\\\":[]}"}}]}
        """

        let service = AISummaryService(apiKey: "test-key", baseURL: "https://api.openai.com/v1/", model: "gpt-4o-mini", urlSession: session)
        _ = try await service.summarize(transcript: "测试")
        XCTAssertEqual(MockOpenAIURLProtocol.lastRequestURL?.path, "/v1/chat/completions")
    }

    /// 断言指定 HTTP 状态码映射为预期的 AppError。
    private func assertStatusCode(_ statusCode: Int, throws expected: AppError) async {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockOpenAIURLProtocol.self]
        let session = URLSession(configuration: config)
        MockOpenAIURLProtocol.statusCode = statusCode

        let service = AISummaryService(apiKey: "test-key", baseURL: "https://api.openai.com/v1", model: "gpt-4o-mini", urlSession: session)
        do {
            _ = try await service.summarize(transcript: "测试")
            XCTFail("Expected error for status \(statusCode)")
        } catch {
            XCTAssertEqual(error as? AppError, expected)
        }
    }
}

final class MockOpenAIURLProtocol: URLProtocol {
    static var mockResponse: String = ""
    static var statusCode: Int = 200
    static var lastRequestURL: URL?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        MockOpenAIURLProtocol.lastRequestURL = request.url
        let data = MockOpenAIURLProtocol.mockResponse.data(using: .utf8) ?? Data()
        let response = HTTPURLResponse(url: request.url!, statusCode: MockOpenAIURLProtocol.statusCode, httpVersion: nil, headerFields: nil)
        client?.urlProtocol(self, didReceive: response!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
