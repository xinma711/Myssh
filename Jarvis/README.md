# Jarvis - Personal AI Assistant for iPhone

A native iOS AI assistant app inspired by [OpenClaw](https://github.com/openclaw/openclaw), built with SwiftUI. Jarvis brings the power of large language models to your iPhone with voice interaction and a modular skills system.

## Features

- **Multi-LLM Support** - Works with Anthropic Claude and OpenAI GPT models
- **Voice Interaction** - Speech-to-text input and text-to-speech responses using iOS native APIs
- **Agent Loop** - Autonomous tool-use loop: Jarvis can chain multiple skill calls to complete complex tasks
- **Modular Skills System** - Enable/disable skills from the Skills tab:
  - Get Current Time
  - Device Info (model, battery, OS)
  - Web Search (DuckDuckGo)
  - Calculator
  - Set Reminders (local notifications)
  - Clipboard (read/write)
  - HTTP Requests
- **Conversation History** - Persistent local storage of all conversations
- **Privacy-First** - API keys stored locally, no intermediary servers
- **Customizable** - System prompt, temperature, model selection, max tokens

## Architecture

```
Jarvis/
├── Models/
│   ├── Message.swift          # Message & Conversation models
│   ├── LLMProvider.swift      # Provider definitions (Anthropic/OpenAI)
│   └── SkillDefinition.swift  # Skill/tool schema
├── Services/
│   ├── LLMService.swift       # LLM API client (Claude & GPT)
│   ├── VoiceService.swift     # STT & TTS via Speech framework
│   ├── ConversationStore.swift # Local conversation persistence
│   └── SettingsManager.swift  # UserDefaults-based settings
├── Skills/
│   ├── SkillManager.swift     # Skill registry & executor
│   └── BuiltinSkills.swift    # Built-in skill implementations
├── ViewModels/
│   └── ChatViewModel.swift    # Chat logic + agent loop
├── Views/
│   ├── ContentView.swift      # Root navigation
│   ├── ChatView.swift         # Chat interface
│   ├── ConversationListView.swift
│   ├── SkillsView.swift       # Skill management
│   ├── SettingsView.swift     # Configuration
│   └── OnboardingView.swift   # First-launch setup
└── JarvisApp.swift            # App entry point
```

## Requirements

- iOS 17.0+
- Xcode 15.2+
- An API key from [Anthropic](https://console.anthropic.com/) or [OpenAI](https://platform.openai.com/)

## Getting Started

1. Open `Jarvis.xcodeproj` in Xcode
2. Select your target device or simulator
3. Build and run (Cmd+R)
4. On first launch, select your AI provider and enter your API key
5. Start chatting with Jarvis

## How It Works

Jarvis implements an **agent loop** similar to OpenClaw:

1. User sends a message (text or voice)
2. Message is sent to the LLM with available tool definitions
3. If the LLM requests a tool call, Jarvis executes it locally
4. Tool results are fed back to the LLM
5. Steps 3-4 repeat until the LLM produces a final text response
6. Response is displayed and optionally spoken aloud

## Adding Custom Skills

Create a new struct conforming to `SkillExecutor`:

```swift
struct MyCustomSkill: SkillExecutor {
    func execute(arguments: [String: Any]) async throws -> String {
        // Your skill logic here
        return "Result"
    }
}
```

Register it in `SkillManager.registerBuiltinSkills()`:

```swift
register(
    skill: SkillDefinition(
        id: "my_skill",
        name: "My Skill",
        description: "What this skill does",
        icon: "star",
        category: .productivity,
        isEnabled: true,
        parameters: [...]
    ),
    executor: MyCustomSkill()
)
```

## Inspired By

- [OpenClaw](https://github.com/openclaw/openclaw) - The open-source personal AI assistant
- Iron Man's J.A.R.V.I.S.

## License

MIT
