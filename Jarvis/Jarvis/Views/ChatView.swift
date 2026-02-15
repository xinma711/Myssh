import SwiftUI

/// Main chat interface
struct ChatView: View {
    @StateObject var viewModel: ChatViewModel
    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            if viewModel.messages.isEmpty {
                                WelcomeView()
                            }

                            ForEach(viewModel.messages) { message in
                                MessageBubble(message: message)
                                    .id(message.id)
                            }

                            if viewModel.isProcessing {
                                TypingIndicator()
                                    .id("typing")
                            }
                        }
                        .padding()
                    }
                    .onChange(of: viewModel.messages.count) { _, _ in
                        withAnimation {
                            proxy.scrollTo(viewModel.messages.last?.id ?? "typing", anchor: .bottom)
                        }
                    }
                }

                // Error banner
                if let error = viewModel.errorMessage {
                    ErrorBanner(message: error) {
                        viewModel.clearError()
                    }
                }

                // Voice indicator
                if viewModel.voice.isListening {
                    VoiceIndicator(transcription: viewModel.voice.transcribedText)
                }

                Divider()

                // Input bar
                InputBar(
                    text: $viewModel.inputText,
                    isProcessing: viewModel.isProcessing,
                    isListening: viewModel.voice.isListening,
                    isFocused: $isInputFocused,
                    onSend: {
                        Task { await viewModel.sendMessage() }
                    },
                    onVoice: {
                        Task { await viewModel.toggleVoice() }
                    }
                )
            }
            .navigationTitle("Jarvis")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        ConversationListView(store: viewModel.conversationStore)
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.newConversation()
                    } label: {
                        Image(systemName: "square.and.pencil")
                    }
                }
            }
        }
    }
}

// MARK: - Welcome View

struct WelcomeView: View {
    var body: some View {
        VStack(spacing: 16) {
            Spacer()
                .frame(height: 60)

            Image(systemName: "brain.head.profile")
                .font(.system(size: 60))
                .foregroundStyle(.blue.gradient)

            Text("Hello, I'm Jarvis")
                .font(.title)
                .fontWeight(.bold)

            Text("Your personal AI assistant.\nAsk me anything or use voice commands.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 12) {
                SuggestionChip(text: "What can you do?")
                SuggestionChip(text: "Tell me a joke")
            }
            HStack(spacing: 12) {
                SuggestionChip(text: "What time is it?")
                SuggestionChip(text: "Search the web")
            }
        }
        .padding()
    }
}

struct SuggestionChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.blue.opacity(0.1))
            .foregroundStyle(.blue)
            .clipShape(Capsule())
    }
}

// MARK: - Message Bubble

struct MessageBubble: View {
    let message: Message

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 60) }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                if message.role == .tool {
                    // Tool result display
                    HStack(spacing: 4) {
                        Image(systemName: "wrench.and.screwdriver")
                            .font(.caption2)
                        Text("Tool Result")
                            .font(.caption2)
                            .fontWeight(.medium)
                    }
                    .foregroundStyle(.orange)
                }

                Text(message.content)
                    .font(.body)
                    .padding(12)
                    .background(bubbleBackground)
                    .foregroundStyle(bubbleForeground)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                Text(message.timestamp, style: .time)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if message.role != .user { Spacer(minLength: 60) }
        }
    }

    private var bubbleBackground: Color {
        switch message.role {
        case .user: return .blue
        case .assistant: return Color(.systemGray6)
        case .tool: return .orange.opacity(0.1)
        case .system: return .clear
        }
    }

    private var bubbleForeground: Color {
        message.role == .user ? .white : .primary
    }
}

// MARK: - Typing Indicator

struct TypingIndicator: View {
    @State private var phase = 0.0

    var body: some View {
        HStack {
            HStack(spacing: 4) {
                ForEach(0..<3) { i in
                    Circle()
                        .fill(.secondary)
                        .frame(width: 8, height: 8)
                        .scaleEffect(phase == Double(i) ? 1.3 : 0.8)
                }
            }
            .padding(12)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .onAppear {
                withAnimation(.easeInOut(duration: 0.6).repeatForever()) {
                    phase = 2
                }
            }
            Spacer()
        }
    }
}

// MARK: - Voice Indicator

struct VoiceIndicator: View {
    let transcription: String

    var body: some View {
        HStack {
            Image(systemName: "waveform")
                .foregroundStyle(.red)
                .symbolEffect(.variableColor.iterative)

            Text(transcription.isEmpty ? "Listening..." : transcription)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.red.opacity(0.05))
    }
}

// MARK: - Error Banner

struct ErrorBanner: View {
    let message: String
    let onDismiss: () -> Void

    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle")
            Text(message)
                .font(.caption)
                .lineLimit(2)
            Spacer()
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.caption)
            }
        }
        .padding(8)
        .background(.red.opacity(0.1))
        .foregroundStyle(.red)
    }
}

// MARK: - Input Bar

struct InputBar: View {
    @Binding var text: String
    let isProcessing: Bool
    let isListening: Bool
    var isFocused: FocusState<Bool>.Binding
    let onSend: () -> Void
    let onVoice: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Voice button
            Button(action: onVoice) {
                Image(systemName: isListening ? "stop.circle.fill" : "mic.circle.fill")
                    .font(.title2)
                    .foregroundStyle(isListening ? .red : .blue)
            }
            .disabled(isProcessing)

            // Text field
            TextField("Ask Jarvis...", text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...5)
                .focused(isFocused)
                .onSubmit { onSend() }

            // Send button
            Button(action: onSend) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(text.isEmpty ? .gray : .blue)
            }
            .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty || isProcessing)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}
