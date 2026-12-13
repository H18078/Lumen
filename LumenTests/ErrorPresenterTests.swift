//
//  ErrorPresenterTests.swift
//  LumenTests
//
//  Provider failures must stay actionable: HTTP codes, transport errors and
//  SDK generation errors all map to Chinese guidance instead of raw JSON.
//

import AnyLanguageModel
import XCTest

@testable import Lumen

final class ErrorPresenterTests: XCTestCase {
    func testMapsUnauthorizedMessages() {
        XCTAssertTrue(ErrorPresenter.describeMessage("401 Unauthorized").contains("API Key"))
        XCTAssertTrue(ErrorPresenter.describeMessage("invalid api key").contains("API Key"))
    }

    func testMapsPermissionRouteAndRateLimits() {
        XCTAssertTrue(ErrorPresenter.describeMessage("403 Forbidden").contains("没有访问"))
        XCTAssertTrue(ErrorPresenter.describeMessage("429 rate limit exceeded").contains("频率限制"))
        XCTAssertTrue(ErrorPresenter.describeMessage("404 Not Found").contains("模型不存在"))
    }

    func testMapsContextWindowAndBillingMessages() {
        XCTAssertTrue(ErrorPresenter.describeMessage("maximum context length exceeded").contains("太长"))
        XCTAssertTrue(ErrorPresenter.describeMessage("insufficient credit").contains("额度不足"))
        XCTAssertTrue(ErrorPresenter.describeMessage("502 Bad Gateway").contains("暂时不可用"))
    }

    func testFallsBackToOriginalMessage() {
        XCTAssertEqual(ErrorPresenter.describeMessage("  something odd  "), "something odd")
        XCTAssertEqual(ErrorPresenter.describeMessage("   "), "发生了未知错误，请重试。")
    }

    func testMapsTransportErrors() {
        XCTAssertEqual(
            ErrorPresenter.describe(URLError(.timedOut)),
            "请求超时了，稍后再试一次。"
        )
        XCTAssertEqual(
            ErrorPresenter.describe(URLError(.notConnectedToInternet)),
            "网络已断开，请检查连接后重试。"
        )
        XCTAssertTrue(ErrorPresenter.describe(URLError(.cannotConnectToHost)).contains("无法连接到服务端"))
    }

    func testMapsGenerationErrors() {
        let rateLimited = LanguageModelSession.GenerationError.rateLimited(
            .init(debugDescription: "slow down")
        )
        XCTAssertEqual(ErrorPresenter.describe(rateLimited), "请求太频繁或额度已用完，请稍后再试。")

        let context = LanguageModelSession.GenerationError.exceededContextWindowSize(
            .init(debugDescription: "too long")
        )
        XCTAssertTrue(ErrorPresenter.describe(context).contains("上下文窗口"))

        let refusal = LanguageModelSession.GenerationError.refusal(
            .init(transcriptEntries: []),
            .init(debugDescription: "declined")
        )
        XCTAssertTrue(ErrorPresenter.describe(refusal).contains("拒绝"))
    }

    func testRecognisesCancellation() {
        XCTAssertTrue(ErrorPresenter.isCancellation(CancellationError()))
        XCTAssertTrue(ErrorPresenter.isCancellation(URLError(.cancelled)))
        XCTAssertFalse(ErrorPresenter.isCancellation(URLError(.timedOut)))
        XCTAssertEqual(ErrorPresenter.describe(CancellationError()), "已取消。")
    }

    func testMapsEngineErrors() {
        let missingKey = ChatEngineError.missingAPIKey(provider: "OpenAI")
        XCTAssertTrue(ErrorPresenter.describe(missingKey).contains("OpenAI"))

        XCTAssertTrue(
            ErrorPresenter.describe(ChatEngineError.emptyResponse).contains("没有返回任何内容")
        )
    }
}
