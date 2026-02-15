import Foundation

/// Persists conversations to local storage
@MainActor
class ConversationStore: ObservableObject {
    @Published var conversations: [Conversation] = []
    @Published var currentConversation: Conversation

    private let storageURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.storageURL = docs.appendingPathComponent("jarvis_conversations.json")
        self.currentConversation = Conversation()
        loadConversations()
    }

    func newConversation() {
        saveCurrentConversation()
        currentConversation = Conversation()
    }

    func addMessage(_ message: Message) {
        currentConversation.messages.append(message)
        currentConversation.updatedAt = Date()

        // Auto-title from first user message
        if currentConversation.title == "New Chat",
           message.role == .user
        {
            let preview = String(message.content.prefix(40))
            currentConversation.title = preview + (message.content.count > 40 ? "..." : "")
        }
    }

    func updateLastAssistantMessage(content: String) {
        guard let lastIndex = currentConversation.messages.lastIndex(
            where: { $0.role == .assistant }
        ) else { return }

        var msg = currentConversation.messages[lastIndex]
        currentConversation.messages[lastIndex] = Message(
            id: msg.id,
            role: msg.role,
            content: content,
            timestamp: msg.timestamp,
            toolCalls: msg.toolCalls,
            isStreaming: msg.isStreaming
        )
    }

    func loadConversation(_ conversation: Conversation) {
        saveCurrentConversation()
        currentConversation = conversation
    }

    func deleteConversation(_ conversation: Conversation) {
        conversations.removeAll { $0.id == conversation.id }
        saveAll()
    }

    func saveCurrentConversation() {
        guard !currentConversation.messages.isEmpty else { return }

        if let index = conversations.firstIndex(where: { $0.id == currentConversation.id }) {
            conversations[index] = currentConversation
        } else {
            conversations.insert(currentConversation, at: 0)
        }
        saveAll()
    }

    // MARK: - Persistence

    private func loadConversations() {
        guard FileManager.default.fileExists(atPath: storageURL.path) else { return }
        do {
            let data = try Data(contentsOf: storageURL)
            conversations = try JSONDecoder().decode([Conversation].self, from: data)
        } catch {
            print("Failed to load conversations: \(error)")
        }
    }

    private func saveAll() {
        do {
            let data = try JSONEncoder().encode(conversations)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            print("Failed to save conversations: \(error)")
        }
    }
}
