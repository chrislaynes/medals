import SwiftUI
import SwiftData

@main
struct OfflineChatApp: App {
    @State private var llm = LLMService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(llm)
        }
        .modelContainer(for: [Conversation.self, ChatMessage.self])
    }
}
