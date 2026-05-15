import Foundation
import Observation
import MLX
import MLXLLM
import MLXLMCommon

@Observable
@MainActor
final class LLMService {
    enum LoadState: Equatable {
        case idle
        case downloading(progress: Double)
        case loading
        case ready
        case failed(String)
    }

    let configuration = ModelConfiguration(
        id: "mlx-community/Llama-3.2-1B-Instruct-4bit"
    )
    let displayName = "Llama 3.2 1B Instruct (4-bit)"

    private(set) var state: LoadState = .idle
    private(set) var isGenerating: Bool = false

    private var container: ModelContainer?
    private var currentGeneration: Task<Void, Never>?

    func loadIfNeeded() async {
        guard container == nil else { return }
        if case .downloading = state { return }
        if case .loading = state { return }

        // Conservative GPU cache for mobile.
        MLX.GPU.set(cacheLimit: 20 * 1024 * 1024)

        state = .downloading(progress: 0)
        do {
            let loaded = try await LLMModelFactory.shared.loadContainer(
                configuration: configuration
            ) { [weak self] progress in
                Task { @MainActor [weak self] in
                    self?.state = .downloading(progress: progress.fractionCompleted)
                }
            }
            state = .loading
            self.container = loaded
            state = .ready
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    func cancelGeneration() {
        currentGeneration?.cancel()
    }

    func generate(
        messages: [[String: String]],
        parameters: GenerateParameters
    ) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task { @MainActor [weak self] in
                guard let self else {
                    continuation.finish(throwing: ServiceError.deallocated)
                    return
                }
                guard let container = self.container else {
                    continuation.finish(throwing: ServiceError.notLoaded)
                    return
                }
                self.isGenerating = true
                defer { self.isGenerating = false }

                let maxTokens = parameters.maxTokens ?? 1024
                do {
                    _ = try await container.perform { context in
                        let userInput = UserInput(messages: messages)
                        let input = try await context.processor.prepare(input: userInput)
                        return try MLXLMCommon.generate(
                            input: input,
                            parameters: parameters,
                            context: context
                        ) { tokens in
                            if Task.isCancelled {
                                return .stop
                            }
                            let text = context.tokenizer.decode(tokens: tokens)
                            continuation.yield(text)
                            return tokens.count >= maxTokens ? .stop : .more
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            self.currentGeneration = task
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    enum ServiceError: LocalizedError {
        case notLoaded
        case deallocated

        var errorDescription: String? {
            switch self {
            case .notLoaded: return "The model is not loaded yet."
            case .deallocated: return "Service was released before completion."
            }
        }
    }
}
