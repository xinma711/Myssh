import Foundation

/// Manages available skills and executes tool calls
@MainActor
class SkillManager: ObservableObject {
    @Published var skills: [SkillDefinition] = []

    private var executors: [String: SkillExecutor] = [:]

    init() {
        registerBuiltinSkills()
    }

    /// Get all enabled skills as tool definitions for the LLM
    var enabledToolDefinitions: [[String: Any]] {
        skills.filter(\.isEnabled).map(\.asToolJSON)
    }

    /// Execute a tool call and return the result
    func execute(toolCall: ToolCall) async -> String {
        guard let executor = executors[toolCall.name] else {
            return "Error: Unknown skill '\(toolCall.name)'"
        }

        do {
            let args = try parseArguments(toolCall.arguments)
            return try await executor.execute(arguments: args)
        } catch {
            return "Error executing \(toolCall.name): \(error.localizedDescription)"
        }
    }

    private func parseArguments(_ json: String) throws -> [String: Any] {
        guard let data = json.data(using: .utf8),
              let dict = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return [:]
        }
        return dict
    }

    // MARK: - Built-in Skills Registration

    private func registerBuiltinSkills() {
        // Date & Time
        register(
            skill: SkillDefinition(
                id: "get_current_time",
                name: "Get Current Time",
                description: "Get the current date and time in the user's timezone",
                icon: "clock",
                category: .device,
                isEnabled: true,
                parameters: []
            ),
            executor: CurrentTimeSkill()
        )

        // Device Info
        register(
            skill: SkillDefinition(
                id: "get_device_info",
                name: "Device Info",
                description: "Get information about the user's device (model, OS version, battery, etc.)",
                icon: "iphone",
                category: .device,
                isEnabled: true,
                parameters: []
            ),
            executor: DeviceInfoSkill()
        )

        // Web Search
        register(
            skill: SkillDefinition(
                id: "web_search",
                name: "Web Search",
                description: "Search the web for information using a query",
                icon: "magnifyingglass",
                category: .web,
                isEnabled: true,
                parameters: [
                    .init(name: "query", type: "string", description: "The search query", required: true),
                ]
            ),
            executor: WebSearchSkill()
        )

        // Calculator
        register(
            skill: SkillDefinition(
                id: "calculate",
                name: "Calculator",
                description: "Evaluate a mathematical expression",
                icon: "function",
                category: .productivity,
                isEnabled: true,
                parameters: [
                    .init(
                        name: "expression", type: "string",
                        description: "Mathematical expression to evaluate (e.g., '2 + 3 * 4')",
                        required: true
                    ),
                ]
            ),
            executor: CalculatorSkill()
        )

        // Reminder
        register(
            skill: SkillDefinition(
                id: "set_reminder",
                name: "Set Reminder",
                description: "Set a local notification reminder",
                icon: "bell",
                category: .productivity,
                isEnabled: true,
                parameters: [
                    .init(
                        name: "message", type: "string",
                        description: "Reminder message", required: true
                    ),
                    .init(
                        name: "seconds", type: "number",
                        description: "Seconds from now to trigger reminder", required: true
                    ),
                ]
            ),
            executor: ReminderSkill()
        )

        // Clipboard
        register(
            skill: SkillDefinition(
                id: "clipboard",
                name: "Clipboard",
                description: "Read from or write to the device clipboard",
                icon: "doc.on.clipboard",
                category: .device,
                isEnabled: true,
                parameters: [
                    .init(
                        name: "action", type: "string",
                        description: "Either 'read' or 'write'", required: true
                    ),
                    .init(
                        name: "text", type: "string",
                        description: "Text to write (only for write action)", required: false
                    ),
                ]
            ),
            executor: ClipboardSkill()
        )

        // HTTP Request
        register(
            skill: SkillDefinition(
                id: "http_request",
                name: "HTTP Request",
                description: "Make an HTTP request to a URL and return the response",
                icon: "network",
                category: .web,
                isEnabled: true,
                parameters: [
                    .init(
                        name: "url", type: "string",
                        description: "The URL to request", required: true
                    ),
                    .init(
                        name: "method", type: "string",
                        description: "HTTP method (GET, POST, etc.). Default: GET", required: false
                    ),
                ]
            ),
            executor: HTTPRequestSkill()
        )
    }

    private func register(skill: SkillDefinition, executor: SkillExecutor) {
        skills.append(skill)
        executors[skill.id] = executor
    }
}

// MARK: - Skill Executor Protocol

protocol SkillExecutor {
    func execute(arguments: [String: Any]) async throws -> String
}
