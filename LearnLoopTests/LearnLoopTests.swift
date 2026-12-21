import XCTest
import UIKit
@testable import LearnLoop

final class LearnLoopTests: XCTestCase {
    func testAllThirteenModulesLoadAndAreValid() {
        let repo = CurriculumRepository.shared
        XCTAssertNil(repo.loadError, "Curriculum should load without JSON decoding errors: \(repo.loadError ?? "")")
        XCTAssertEqual(repo.modules.count, 13, "Expected 13 curriculum modules (0..12)")

        var seenModuleIds = Set<String>()
        var seenQuestionIds = Set<String>()

        for (expectedOrder, module) in repo.modules.enumerated() {
            XCTAssertEqual(module.order, expectedOrder)
            XCTAssertFalse(seenModuleIds.contains(module.id), "Duplicate module id: \(module.id)")
            seenModuleIds.insert(module.id)

            XCTAssertGreaterThanOrEqual(module.lessons.count, 3, "\(module.id) needs >= 3 lessons")
            XCTAssertGreaterThanOrEqual(module.workedExamples.count, 3, "\(module.id) needs >= 3 worked examples")
            XCTAssertGreaterThanOrEqual(module.practiceQuestions.count, 5, "\(module.id) needs >= 5 practice questions")

            for example in module.workedExamples {
                XCTAssertFalse(example.steps.isEmpty)
                for step in example.steps {
                    XCTAssertFalse(step.plainExplanation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    XCTAssertFalse(step.ultraBasicNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }

            for q in module.practiceQuestions {
                XCTAssertFalse(seenQuestionIds.contains(q.id), "Duplicate question id: \(q.id)")
                seenQuestionIds.insert(q.id)
                XCTAssertEqual(q.options.count, 4, "\(q.id) must have 4 options")
                XCTAssertEqual(q.wrongOptionDiagnoses.count, 4, "\(q.id) must have 4 wrongOptionDiagnoses")
                XCTAssertTrue((0..<4).contains(q.correctIndex), "\(q.id) invalid correctIndex")
                XCTAssertGreaterThanOrEqual(q.solutionSteps.count, 3, "\(q.id) needs >= 3 solution steps")
            }
        }
    }

    func testCheatSheetLoads() {
        let sheet = CurriculumRepository.shared.cheatSheet
        XCTAssertFalse(sheet.formulaGroups.isEmpty)
        XCTAssertFalse(sheet.calculatorGuides.isEmpty)
        XCTAssertFalse(sheet.examStrategies.isEmpty)
    }

    func testStepByStepSolverEngine() {
        // Linear: 2x + 3 = 11 -> x = 4
        let lin = StepByStepSolverEngine.solveLinear(a: 2, b: 3, c: 0, d: 11)
        XCTAssertEqual(lin.finalAnswer, "x = 4")
        XCTAssertGreaterThanOrEqual(lin.steps.count, 3)

        // Linear degenerate: 2x + 1 = 2x + 5 -> No solution
        let linDeg = StepByStepSolverEngine.solveLinear(a: 2, b: 1, c: 2, d: 5)
        XCTAssertTrue(linDeg.finalAnswer.contains("无解"))

        // Quadratic: x^2 - 5x + 6 = 0 -> 3 and 2
        let quad = StepByStepSolverEngine.solveQuadratic(a: 1, b: -5, c: 6)
        XCTAssertTrue(quad.finalAnswer.contains("3"))
        XCTAssertTrue(quad.finalAnswer.contains("2"))

        // Quadratic negative delta: x^2 + 1 = 0 -> No real roots
        let quadNeg = StepByStepSolverEngine.solveQuadratic(a: 1, b: 0, c: 1)
        XCTAssertTrue(quadNeg.finalAnswer.contains("没有实根"))

        // Simultaneous: 2x + y = 11, 3x - y = 9 -> x = 4, y = 3
        let sim = StepByStepSolverEngine.solveSimultaneous(a1: 2, b1: 1, c1: 11, a2: 3, b2: -1, c2: 9)
        XCTAssertTrue(sim.finalAnswer.contains("x = 4"))
        XCTAssertTrue(sim.finalAnswer.contains("y = 3"))

        // Percentage: selling $420 at 30% discount -> marked price $600
        let pct = StepByStepSolverEngine.solvePercentage(scenario: .sellingToMarked, value1: 420, value2: 30)
        XCTAssertTrue(pct.finalAnswer.contains("600"))
    }

    func testUserProgressStorePersistenceAndMistakeHandling() {
        let suiteName = "com.starryskyehk.learnloop.tests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserProgressStore(userDefaults: defaults)
        XCTAssertEqual(store.completedLessonIds.count, 0)

        store.toggleLessonCompleted("m0-l1")
        XCTAssertTrue(store.isLessonCompleted("m0-l1"))

        store.recordAnswer(questionId: "m0-q1", isCorrect: false)
        XCTAssertTrue(store.isInMistakeNotebook("m0-q1"))
        XCTAssertFalse(store.isQuestionMastered("m0-q1"))

        store.recordAnswer(questionId: "m0-q1", isCorrect: true)
        XCTAssertFalse(store.isInMistakeNotebook("m0-q1"))
        XCTAssertTrue(store.isQuestionMastered("m0-q1"))

        let reloaded = UserProgressStore(userDefaults: defaults)
        XCTAssertTrue(reloaded.isLessonCompleted("m0-l1"))
        XCTAssertTrue(reloaded.isQuestionMastered("m0-q1"))

        reloaded.resetAllProgress()
        XCTAssertTrue(reloaded.completedLessonIds.isEmpty)
        XCTAssertTrue(reloaded.masteredQuestionIds.isEmpty)
    }

    func testAITutorURLNormalizationAndContext() {
        XCTAssertEqual(
            AITutorService.normalizedChatCompletionsURL(from: "https://api.deepseek.com"),
            URL(string: "https://api.deepseek.com/v1/chat/completions")
        )
        XCTAssertEqual(
            AITutorService.normalizedChatCompletionsURL(from: "https://api.openai.com/v1/"),
            URL(string: "https://api.openai.com/v1/chat/completions")
        )
        XCTAssertEqual(
            AITutorService.normalizedChatCompletionsURL(from: "https://generativelanguage.googleapis.com/v1beta/openai"),
            URL(string: "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions")
        )
        XCTAssertEqual(
            AITutorService.normalizedChatCompletionsURL(from: "https://proxy.example.com/v1/chat/completions"),
            URL(string: "https://proxy.example.com/v1/chat/completions")
        )
        XCTAssertNil(AITutorService.normalizedChatCompletionsURL(from: "not-a-url"))

        let ctx = AITutorContext(
            title: "指数例题",
            topicName: "指数定律",
            problemText: "(2x^3)^2",
            officialStepsSummary: "2^2 * x^6",
            userChosenAnswer: "A. 2x^6",
            correctAnswer: "D. 4x^6"
        )
        let summary = ctx.buildInitialPromptSummary()
        XCTAssertTrue(summary.contains("2x^3"))
        XCTAssertTrue(summary.contains("A. 2x^6"))
        XCTAssertTrue(summary.contains("D. 4x^6"))
    }

    func testAITutorServiceMockedNetworkCall() async throws {
        let suiteName = "com.starryskyehk.learnloop.aitests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockAIURLProtocol.self]
        let mockSession = URLSession(configuration: config)
        let keyStorage = InMemoryAPIKeyStorage()

        MockAIURLProtocol.handler = { request in
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer sk-test-123")
            let json = """
            {
              "choices": [
                { "message": { "content": "第1步：先把括号里的2也平方变成4。" } }
              ]
            }
            """.data(using: .utf8)!
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, json)
        }

        let service = AITutorService(userDefaults: defaults, keyStorage: keyStorage, session: mockSession)
        service.saveConfiguration(config: .default, newAPIKey: "sk-test-123")
        XCTAssertTrue(service.isConfigured)

        let reply = try await service.sendChat(
            history: [AIChatMessage(role: .user, content: "请解释第一步")],
            context: .general
        )
        XCTAssertTrue(reply.contains("平方变成4"))
    }

    func testAIMathTextFormatterConvertsLaTeXAndPreservesPrices() {
        let quadratic = AIMathTextFormatter.format(#"$$x = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}$$"#)
        XCTAssertFalse(quadratic.contains("\\frac"))
        XCTAssertFalse(quadratic.contains("\\pm"))
        XCTAssertFalse(quadratic.contains("\\sqrt"))
        XCTAssertFalse(quadratic.contains("$$"))
        XCTAssertTrue(quadratic.contains("[[-b ± √(b² - 4ac)|2a]]"))

        let inline = AIMathTextFormatter.format(#"所以 \(\frac{3}{4} \times 8 = 6\)，而且 $x^2 \geq 0$"#)
        XCTAssertTrue(inline.contains("[[3|4]]"))
        XCTAssertTrue(inline.contains("×"))
        XCTAssertTrue(inline.contains("x²"))
        XCTAssertTrue(inline.contains("≥"))
        XCTAssertFalse(inline.contains("\\("))
        XCTAssertFalse(inline.contains("\\)"))

        let prices = AIMathTextFormatter.format("标价 $420，打折后售价 $294，节省 $126。")
        XCTAssertTrue(prices.contains("$420"))
        XCTAssertTrue(prices.contains("$294"))
        XCTAssertTrue(prices.contains("$126"))

        let aligned = AIMathTextFormatter.format(#"\begin{aligned} 2x + 3 &= 11 \\ x &= 4 \end{aligned}"#)
        XCTAssertFalse(aligned.contains("\\begin"))
        XCTAssertTrue(aligned.contains("2x + 3 = 11"))
        XCTAssertTrue(aligned.contains("x = 4"))

        let nested = AIMathTextFormatter.format(#"\frac{\frac{1}{2}}{x}"#)
        XCTAssertFalse(nested.contains("\\frac"))
        XCTAssertTrue(nested.contains("[[1/2|x]]"))

        let textWrapped = AIMathTextFormatter.format(#"\frac{\text{盈利}}{\text{成本}} \times 100\%"#)
        XCTAssertTrue(textWrapped.contains("[[盈利|成本]]"))
        XCTAssertTrue(textWrapped.contains("× 100%"))

        // Streaming partial LaTeX must never crash
        let partial = AIMathTextFormatter.format(#"下一步：\frac{2x"#)
        XCTAssertFalse(partial.isEmpty)
    }

    func testAITutorSessionPersistenceAndSSEParser() {
        let suiteName = "com.starryskyehk.learnloop.aisession.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("LearnLoopMediaTest-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let keyStorage = InMemoryAPIKeyStorage()
        let service = AITutorService(userDefaults: defaults, keyStorage: keyStorage, mediaDirectory: tempDir)

        let ctx = AITutorContext(
            title: "例题1",
            topicName: "指数定律",
            problemText: "(2x³)²",
            officialStepsSummary: "",
            userChosenAnswer: nil,
            correctAnswer: "4x⁶"
        )
        let key = ctx.storageKey
        XCTAssertNotEqual(key, "general")
        XCTAssertEqual(key, ctx.storageKey) // deterministic across re-creation

        let msg = AIChatMessage(role: .user, content: "这一步没看懂")
        service.saveSession(AITutorChatSession(messages: [msg], draftText: "为什么2也要平方"), for: key)

        let reloadedService = AITutorService(userDefaults: defaults, keyStorage: keyStorage, mediaDirectory: tempDir)
        let loaded = reloadedService.loadSession(for: key)
        XCTAssertEqual(loaded.messages.count, 1)
        XCTAssertEqual(loaded.messages.first?.content, "这一步没看懂")
        XCTAssertEqual(loaded.draftText, "为什么2也要平方")

        reloadedService.clearSession(for: key)
        XCTAssertTrue(reloadedService.loadSession(for: key).isEmpty)

        // SSE parser checks
        XCTAssertEqual(
            AITutorService.parseSSELine(#"data: {"choices":[{"delta":{"content":"你好"}}]}"#),
            .delta("你好")
        )
        XCTAssertEqual(AITutorService.parseSSELine("data: [DONE]"), .done)
        XCTAssertEqual(AITutorService.parseSSELine(": keep-alive"), .ignore)
        XCTAssertEqual(
            AITutorService.parseSSELine(#"data: {"choices":[{"delta":{}}]}"#),
            .ignore
        )
    }

    func testAITutorLegacyConfigDecodesWithStreamingEnabled() throws {
        let legacyJSON = """
        {
          "providerPreset": "deepSeek",
          "baseURL": "https://api.deepseek.com/v1",
          "modelName": "deepseek-chat",
          "temperature": 0.3,
          "extraInstruction": ""
        }
        """.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(AIConfiguration.self, from: legacyJSON)
        XCTAssertTrue(decoded.enableStreaming)
    }

    func testAITutorVisionPayloadAndMediaStore() async throws {
        let suiteName = "com.starryskyehk.learnloop.aivision.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("LearnLoopVisionTest-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create a tiny test UIImage and save it
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24))
        let testImage = renderer.image { ctx in
            UIColor.blue.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 24, height: 24))
        }
        guard let fileName = AITutorMediaStore.saveImage(testImage, directory: tempDir) else {
            XCTFail("Failed to save test image")
            return
        }
        XCTAssertNotNil(AITutorMediaStore.loadImage(fileName: fileName, directory: tempDir))
        XCTAssertTrue(
            AITutorMediaStore.loadBase64DataURL(fileName: fileName, directory: tempDir)?
                .hasPrefix("data:image/jpeg;base64,") == true
        )

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockAIURLProtocol.self]
        let mockSession = URLSession(configuration: config)
        let keyStorage = InMemoryAPIKeyStorage()

        MockAIURLProtocol.handler = { request in
            if let body = request.httpBody,
               let bodyStr = String(data: body, encoding: .utf8) {
                XCTAssertTrue(bodyStr.contains("image_url"))
                XCTAssertTrue(bodyStr.contains("data:image/jpeg;base64,"))
            } else if let stream = request.httpBodyStream {
                stream.open()
                defer { stream.close() }
                var data = Data()
                var buffer = [UInt8](repeating: 0, count: 4096)
                while stream.hasBytesAvailable {
                    let count = stream.read(&buffer, maxLength: buffer.count)
                    if count > 0 {
                        data.append(buffer, count: count)
                    } else {
                        break
                    }
                }
                let bodyStr = String(data: data, encoding: .utf8) ?? ""
                XCTAssertTrue(bodyStr.contains("image_url"))
                XCTAssertTrue(bodyStr.contains("data:image/jpeg;base64,"))
            }
            let json = """
            {
              "choices": [
                { "message": { "content": "我看到图片里的题目了！" } }
              ]
            }
            """.data(using: .utf8)!
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, json)
        }

        let service = AITutorService(
            userDefaults: defaults,
            keyStorage: keyStorage,
            session: mockSession,
            mediaDirectory: tempDir
        )
        service.saveConfiguration(config: .default, newAPIKey: "sk-vision-test")

        let reply = try await service.sendChat(
            history: [AIChatMessage(role: .user, content: "帮我看看这题", imageFileName: fileName)],
            context: .general
        )
        XCTAssertTrue(reply.contains("题目"))
    }
}

private final class MockAIURLProtocol: URLProtocol {
    static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else { return }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
