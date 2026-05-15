import Foundation
import Observation
import SwiftData
import MLXLMCommon

@Observable
@MainActor
final class ChatViewModel {
    var inputText: String = ""
    var streamingMessageContent: String? = nil
    var errorMessage: String? = nil

    let conversation: Conversation
    private let llm: LLMService
    private let context: SwiftData.ModelContext
    private let settings: ChatSettings

    init(
        conversation: Conversation,
        llm: LLMService,
        context: SwiftData.ModelContext,
        settings: ChatSettings
    ) {
        self.conversation = conversation
        self.llm = llm
        self.context = context
        self.settings = settings
    }

    var canSend: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !llm.isGenerating
            && llm.state == .ready
    }

    var isGenerating: Bool { llm.isGenerating }

    func send() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !llm.isGenerating else { return }

        let userMessage = ChatMessage(role: .user, content: text)
        userMessage.conversation = conversation
        context.insert(userMessage)
        conversation.updatedAt = .now

        if conversation.title == "New Chat" {
            conversation.title = String(text.prefix(40))
        }

        inputText = ""
        try? context.save()

        Task { await generate() }
    }

    func stop() {
        llm.cancelGeneration()
    }

    private func generate() async {
        streamingMessageContent = ""
        defer { streamingMessageContent = nil }

        let history = conversation.sortedMessages

        var payload: [[String: String]] = []
        let systemPrompt = settings.systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        if !systemPrompt.isEmpty {
            payload.append(["role": "system", "content": systemPrompt])
        }
        for msg in history {
            payload.append(["role": msg.role.rawValue, "content": msg.content])
        }

        let params = GenerateParameters(
            maxTokens: settings.maxTokens,
            temperature: Float(settings.temperature),
            topP: Float(settings.topP)
        )

        do {
            var finalText = ""
            let stream = llm.generate(messages: payload, parameters: params)
            for try await chunk in stream {
                finalText = chunk
                streamingMessageContent = chunk
            }
            let trimmed = finalText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }

            let response = ChatMessage(role: .assistant, content: trimmed)
            response.conversation = conversation
            context.insert(response)
            conversation.updatedAt = .now
            try? context.save()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
