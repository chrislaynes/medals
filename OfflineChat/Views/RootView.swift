import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(LLMService.self) private var llm
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Conversation.updatedAt, order: .reverse) private var conversations: [Conversation]

    @State private var settings = ChatSettings()
    @State private var selection: Conversation?
    @State private var columnVisibility: NavigationSplitViewVisibility = .doubleColumn

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            ConversationListView(selection: $selection)
                .environment(settings)
        } detail: {
            if let conversation = selection {
                ChatView(conversation: conversation)
                    .environment(settings)
                    .id(conversation.id)
            } else {
                ContentUnavailableView(
                    "No Conversation Selected",
                    systemImage: "bubble.left.and.bubble.right",
                    description: Text("Pick a chat from the sidebar or start a new one.")
                )
            }
        }
        .task {
            await llm.loadIfNeeded()
        }
        .overlay {
            switch llm.state {
            case .downloading(let progress):
                ModelLoadingView(
                    title: "Downloading model",
                    subtitle: "\(llm.displayName) — one-time setup. Stays offline after.",
                    progress: progress
                )
            case .loading:
                ModelLoadingView(
                    title: "Loading model",
                    subtitle: "Preparing weights for on-device inference.",
                    progress: nil
                )
            case .failed(let message):
                ModelLoadingView(
                    title: "Model failed to load",
                    subtitle: message,
                    progress: nil,
                    retry: {
                        Task { await llm.loadIfNeeded() }
                    }
                )
            case .idle, .ready:
                EmptyView()
            }
        }
    }
}
