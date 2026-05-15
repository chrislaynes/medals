import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(LLMService.self) private var llm
    @Environment(ChatSettings.self) private var settings
    @Query private var allConversations: [Conversation]

    @State private var showDeleteConfirmation = false

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                Section("Model") {
                    LabeledContent("Name", value: llm.displayName)
                    LabeledContent("ID", value: llm.configuration.name)
                        .font(.caption.monospaced())
                    LabeledContent("State", value: stateLabel)
                }

                Section("System Prompt") {
                    TextEditor(text: $settings.systemPrompt)
                        .frame(minHeight: 100)
                        .font(.body)
                }

                Section("Generation") {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Temperature")
                            Spacer()
                            Text(String(format: "%.2f", settings.temperature))
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Slider(value: $settings.temperature, in: 0.0...1.5, step: 0.05)
                    }
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Top-p")
                            Spacer()
                            Text(String(format: "%.2f", settings.topP))
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Slider(value: $settings.topP, in: 0.1...1.0, step: 0.05)
                    }
                    Stepper(
                        "Max Tokens: \(settings.maxTokens)",
                        value: $settings.maxTokens,
                        in: 64...2048,
                        step: 64
                    )
                }

                Section {
                    Button("Reset to Defaults") {
                        settings.resetToDefaults()
                    }
                    Button("Delete All Conversations", role: .destructive) {
                        showDeleteConfirmation = true
                    }
                }

                Section {
                    Text("Runs entirely on-device once the model is downloaded. No data leaves your iPhone.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog(
                "Delete all conversations?",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete All", role: .destructive) {
                    deleteAllConversations()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private var stateLabel: String {
        switch llm.state {
        case .idle: return "Idle"
        case .downloading(let p): return "Downloading \(Int(p * 100))%"
        case .loading: return "Loading"
        case .ready: return "Ready"
        case .failed(let m): return "Failed: \(m)"
        }
    }

    private func deleteAllConversations() {
        for conversation in allConversations {
            modelContext.delete(conversation)
        }
        try? modelContext.save()
    }
}
