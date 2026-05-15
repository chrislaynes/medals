import Foundation
import SwiftUI

/// User-tunable generation settings persisted via AppStorage.
@Observable
@MainActor
final class ChatSettings {
    private let defaults = UserDefaults.standard

    private enum Key {
        static let systemPrompt = "settings.systemPrompt"
        static let temperature = "settings.temperature"
        static let topP = "settings.topP"
        static let maxTokens = "settings.maxTokens"
    }

    static let defaultSystemPrompt =
        "You are a helpful, concise assistant running entirely on the user's iPhone."

    var systemPrompt: String {
        didSet { defaults.set(systemPrompt, forKey: Key.systemPrompt) }
    }

    var temperature: Double {
        didSet { defaults.set(temperature, forKey: Key.temperature) }
    }

    var topP: Double {
        didSet { defaults.set(topP, forKey: Key.topP) }
    }

    var maxTokens: Int {
        didSet { defaults.set(maxTokens, forKey: Key.maxTokens) }
    }

    init() {
        self.systemPrompt = defaults.string(forKey: Key.systemPrompt)
            ?? Self.defaultSystemPrompt
        let storedTemp = defaults.double(forKey: Key.temperature)
        self.temperature = storedTemp == 0 ? 0.7 : storedTemp
        let storedTopP = defaults.double(forKey: Key.topP)
        self.topP = storedTopP == 0 ? 0.9 : storedTopP
        let storedMax = defaults.integer(forKey: Key.maxTokens)
        self.maxTokens = storedMax == 0 ? 512 : storedMax
    }

    func resetToDefaults() {
        systemPrompt = Self.defaultSystemPrompt
        temperature = 0.7
        topP = 0.9
        maxTokens = 512
    }
}
