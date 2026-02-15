import SwiftUI

/// Shows conversation history
struct ConversationListView: View {
    @ObservedObject var store: ConversationStore
    @Environment(\.dismiss) var dismiss

    var body: some View {
        List {
            if store.conversations.isEmpty {
                ContentUnavailableView(
                    "No Conversations",
                    systemImage: "bubble.left.and.bubble.right",
                    description: Text("Your chat history will appear here.")
                )
            }

            ForEach(store.conversations) { conversation in
                Button {
                    store.loadConversation(conversation)
                    dismiss()
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(conversation.title)
                            .font(.headline)
                            .lineLimit(1)

                        HStack {
                            Text("\(conversation.messages.count) messages")
                            Spacer()
                            Text(conversation.updatedAt, style: .relative)
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
                .foregroundStyle(.primary)
            }
            .onDelete { indexSet in
                for index in indexSet {
                    store.deleteConversation(store.conversations[index])
                }
            }
        }
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
    }
}
