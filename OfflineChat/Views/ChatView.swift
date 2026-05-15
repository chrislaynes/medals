import SwiftUI
import SwiftData

struct ChatView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(LLMService.self) private var llm
    @Environment(ChatSettings.self) private var settings

    let conversation: Conversation

    @State private var viewModel: ChatViewModel?
    @FocusState private var inputFocused: Bool

    var body: some View {
        Group {
            if let viewModel {
                content(viewModel: viewModel)
            } else {
                ProgressView()
            }
        }
        .navigationTitle(conversation.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if viewModel == nil {
                viewModel = ChatViewModel(
                    conversation: conversation,
                    llm: llm,
                    context: modelContext,
                    settings: settings
                )
            }
        }
    }

    @ViewBuilder
    private func content(viewModel: ChatViewModel) -> some View {
        @Bindable var viewModel = viewModel
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(conversation.sortedMessages) { message in
                            MessageBubbleView(
                                role: message.role,
                                content: message.content
                            )
                            .id(message.id)
                        }
                        if let streaming = viewModel.streamingMessageContent {
                            MessageBubbleView(
                                role: .assistant,
                                content: streaming.isEmpty ? "…" : streaming,
                                isStreaming: true
                            )
                            .id("streaming")
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 12)
                }
                .onChange(of: conversation.sortedMessages.count) {
                    scrollToBottom(proxy: proxy)
                }
                .onChange(of: viewModel.streamingMessageContent) {
                    scrollToBottom(proxy: proxy)
                }
                .onAppear { scrollToBottom(proxy: proxy, animated: false) }
            }

            inputBar(viewModel: viewModel)
        }
        .alert(
            "Generation Error",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    @ViewBuilder
    private func inputBar(viewModel: ChatViewModel) -> some View {
        @Bindable var viewModel = viewModel
        VStack(spacing: 0) {
            Divider()
            HStack(alignment: .bottom, spacing: 8) {
                TextField(
                    "Message",
                    text: $viewModel.inputText,
                    axis: .vertical
                )
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...6)
                .focused($inputFocused)
                .disabled(llm.state != .ready)

                if viewModel.isGenerating {
                    Button {
                        viewModel.stop()
                    } label: {
                        Image(systemName: "stop.circle.fill")
                            .font(.title)
                            .foregroundStyle(.red)
                    }
                } else {
                    Button {
                        viewModel.send()
                        inputFocused = false
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title)
                            .foregroundStyle(viewModel.canSend ? Color.accentColor : Color.gray)
                    }
                    .disabled(!viewModel.canSend)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.bar)
        }
    }

    private func scrollToBottom(proxy: ScrollViewProxy, animated: Bool = true) {
        let target: AnyHashable? = {
            if viewModel?.streamingMessageContent != nil {
                return "streaming"
            }
            return conversation.sortedMessages.last?.id
        }()
        guard let target else { return }
        if animated {
            withAnimation(.easeOut(duration: 0.15)) {
                proxy.scrollTo(target, anchor: .bottom)
            }
        } else {
            proxy.scrollTo(target, anchor: .bottom)
        }
    }
}
