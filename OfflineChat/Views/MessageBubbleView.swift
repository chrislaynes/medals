import SwiftUI

struct MessageBubbleView: View {
    let role: ChatMessage.Role
    let content: String
    var isStreaming: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if role == .user {
                Spacer(minLength: 40)
            }

            VStack(alignment: role == .user ? .trailing : .leading, spacing: 4) {
                Text(roleLabel)
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                Text(content)
                    .font(.body)
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(background)
                    .foregroundStyle(foreground)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(alignment: .bottomTrailing) {
                        if isStreaming {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 6))
                                .foregroundStyle(.secondary)
                                .padding(6)
                        }
                    }
                    .textSelection(.enabled)
            }

            if role != .user {
                Spacer(minLength: 40)
            }
        }
    }

    private var roleLabel: String {
        switch role {
        case .user: return "You"
        case .assistant: return "Assistant"
        case .system: return "System"
        }
    }

    private var background: Color {
        switch role {
        case .user: return Color.accentColor
        case .assistant: return Color(.secondarySystemBackground)
        case .system: return Color(.tertiarySystemBackground)
        }
    }

    private var foreground: Color {
        role == .user ? .white : .primary
    }
}
