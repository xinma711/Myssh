import Foundation
import SwiftUI

/// ViewModel for the main chat interaction
@MainActor
class ChatViewModel: ObservableObject {
    @Published var inputText = ""
    @Published var isProcessing = false
    @Published var errorMessage: String?

    let conversationStore: ConversationStore
    private let llmService: LLMService
    private let skillManager: SkillManager
    private let voiceService: VoiceService
    private let settings: SettingsManager

    init(
        llmService: LLMService,
        skillManager: SkillManager,
        settings: SettingsManager
    ) {
        self.llmService = llmService
        self.skillManager = skillManager
        self.settings = settings
        self.conversationStore = ConversationStore()
        self.voiceService = VoiceService()
    }

    var messages: [Message] {
        conversationStore.currentConversation.messages
    }

    var voice: VoiceService { voiceService }

    // MARK: - Send Message

    func sendMessage() async {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        inputText = ""
        errorMessage = nil

        // Add user message
        let userMessage = Message(role: .user, content: text)
        conversationStore.addMessage(userMessage)

        await processWithLLM()
    }

    func sendVoiceMessage() async {
        let text = voiceService.transcribedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        voiceService.transcribedText = ""
        errorMessage = nil

        let userMessage = Message(role: .user, content: text)
        conversationStore.addMessage(userMessage)

        await processWithLLM()
    }

    // MARK: - Agent Loop (handles tool calls)

    private func processWithLLM() async {
        isProcessing = true
        defer {
            isProcessing = false
            conversationStore.saveCurrentConversation()
        }

        // Agent loop: keep calling LLM until it stops requesting tools
        var iterations = 0
        let maxIterations = 10

        repeat {
            iterations += 1

            do {
                let response = try await llmService.sendMessage(
                    messages: conversationStore.currentConversation.messages,
                    tools: skillManager.enabledToolDefinitions
                )

                if !response.text.isEmpty {
                    let assistantMsg = Message(
                        role: .assistant,
                        content: response.text,
                        toolCalls: response.toolCalls.isEmpty ? nil : response.toolCalls
                    )
                    conversationStore.addMessage(assistantMsg)

                    // Speak response if voice is enabled
                    if settings.voiceEnabled {
                        voiceService.speak(response.text)
                    }
                }

                // Handle tool calls
                if response.stopReason == .toolUse && !response.toolCalls.isEmpty {
                    for toolCall in response.toolCalls {
                        let result = await skillManager.execute(toolCall: toolCall)
                        let toolMsg = Message(
                            role: .tool,
                            content: "[\(toolCall.name)] \(result)"
                        )
                        conversationStore.addMessage(toolMsg)
                    }
                    // Continue the loop to let LLM process tool results
                    continue
                }

                // No more tool calls, exit loop
                break

            } catch {
                errorMessage = error.localizedDescription
                let errorMsg = Message(
                    role: .assistant,
                    content: "Sorry, I encountered an error: \(error.localizedDescription)"
                )
                conversationStore.addMessage(errorMsg)
                break
            }
        } while iterations < maxIterations
    }

    // MARK: - Conversation Management

    func newConversation() {
        conversationStore.newConversation()
    }

    func clearError() {
        errorMessage = nil
    }

    // MARK: - Voice

    func toggleVoice() async {
        if voiceService.isListening {
            voiceService.stopListening()
            await sendVoiceMessage()
        } else {
            let granted = await voiceService.requestPermissions()
            if granted {
                await voiceService.startListening()
            } else {
                errorMessage = "Microphone or speech recognition permission denied."
            }
        }
    }
}
