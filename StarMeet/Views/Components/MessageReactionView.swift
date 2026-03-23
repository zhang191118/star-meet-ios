import SwiftUI

// MARK: - Message Reaction Picker
struct MessageReactionPicker: View {
    let currentReactions: [MessageReaction]
    let onSelect: (MessageReaction) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(MessageReaction.allCases, id: \.self) { reaction in
                Button(action: { onSelect(reaction) }) {
                    Text(reaction.emoji)
                        .font(.title2)
                        .padding(8)
                        .background(
                            Circle()
                                .fill(currentReactions.contains(reaction)
                                    ? DesignSystem.Colors.primary.opacity(0.2)
                                    : Color.clear)
                        )
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 5, y: 2)
        )
    }
}

// MARK: - Message Reaction Display
struct MessageReactionDisplay: View {
    let reactions: [MessageReaction]

    var body: some View {
        if !reactions.isEmpty {
            HStack(spacing: 4) {
                ForEach(reactions, id: \.self) { reaction in
                    Text(reaction.emoji)
                        .font(.caption)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(DesignSystem.Colors.backgroundSecondary)
            )
        }
    }
}

// MARK: - Reaction Button
struct ReactionButton: View {
    let reactions: [MessageReaction]
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            if reactions.isEmpty {
                Image(systemName: "heart.circle")
                    .font(.system(size: 20))
                    .foregroundColor(.gray.opacity(0.5))
            } else {
                HStack(spacing: 2) {
                    ForEach(reactions.prefix(3), id: \.self) { reaction in
                        Text(reaction.emoji)
                            .font(.caption2)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill(DesignSystem.Colors.primary.opacity(0.1))
                )
            }
        }
    }
}

