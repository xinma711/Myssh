import Foundation

/// Service for communicating with LLM APIs (Anthropic Claude / OpenAI)
@MainActor
class LLMService: ObservableObject {
    private let settings: SettingsManager
    @Published var isProcessing = false

    init(settings: SettingsManager) {
        self.settings = settings
    }

    /// Send a conversation to the LLM and get a response
    func sendMessage(
        messages: [Message],
        tools: [[String: Any]] = [],
        systemPrompt: String? = nil
    ) async throws -> LLMResponse {
        guard let apiKey = settings.apiKey, !apiKey.isEmpty else {
            throw LLMError.missingAPIKey
        }

        isProcessing = true
        defer { isProcessing = false }

        switch settings.provider {
        case .anthropic:
            return try await callAnthropic(
                messages: messages,
                tools: tools,
                systemPrompt: systemPrompt ?? settings.systemPrompt,
                apiKey: apiKey
            )
        case .openAI:
            return try await callOpenAI(
                messages: messages,
                tools: tools,
                systemPrompt: systemPrompt ?? settings.systemPrompt,
                apiKey: apiKey
            )
        }
    }

    // MARK: - Anthropic Claude API

    private func callAnthropic(
        messages: [Message],
        tools: [[String: Any]],
        systemPrompt: String,
        apiKey: String
    ) async throws -> LLMResponse {
        let url = URL(string: "\(LLMProvider.anthropic.baseURL)/messages")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let apiMessages = messages
            .filter { $0.role != .system }
            .map { msg -> [String: Any] in
                let role: String = msg.role == .assistant ? "assistant" : "user"
                return ["role": role, "content": msg.content]
            }

        var body: [String: Any] = [
            "model": settings.model,
            "max_tokens": settings.maxTokens,
            "temperature": settings.temperature,
            "system": systemPrompt,
            "messages": apiMessages,
        ]

        if !tools.isEmpty {
            body["tools"] = tools
        }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw LLMError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw LLMError.apiError(statusCode: httpResponse.statusCode, message: errorBody)
        }

        return try parseAnthropicResponse(data: data)
    }

    private func parseAnthropicResponse(data: Data) throws -> LLMResponse {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]]
        else {
            throw LLMError.parseError
        }

        var text = ""
        var toolCalls: [ToolCall] = []

        for block in content {
            if let type = block["type"] as? String {
                if type == "text", let t = block["text"] as? String {
                    text += t
                } else if type == "tool_use",
                          let id = block["id"] as? String,
                          let name = block["name"] as? String
                {
                    let args: String
                    if let input = block["input"] {
                        let inputData = try JSONSerialization.data(withJSONObject: input)
                        args = String(data: inputData, encoding: .utf8) ?? "{}"
                    } else {
                        args = "{}"
                    }
                    toolCalls.append(ToolCall(
                        id: id, name: name, arguments: args, status: .pending
                    ))
                }
            }
        }

        let stopReason = json["stop_reason"] as? String
        return LLMResponse(
            text: text,
            toolCalls: toolCalls,
            stopReason: stopReason == "tool_use" ? .toolUse : .endTurn,
            usage: parseUsage(json: json)
        )
    }

    // MARK: - OpenAI API

    private func callOpenAI(
        messages: [Message],
        tools: [[String: Any]],
        systemPrompt: String,
        apiKey: String
    ) async throws -> LLMResponse {
        let url = URL(string: "\(LLMProvider.openAI.baseURL)/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var apiMessages: [[String: Any]] = [
            ["role": "system", "content": systemPrompt]
        ]

        for msg in messages where msg.role != .system {
            let role: String
            switch msg.role {
            case .user: role = "user"
            case .assistant: role = "assistant"
            case .tool: role = "tool"
            case .system: continue
            }
            apiMessages.append(["role": role, "content": msg.content])
        }

        var body: [String: Any] = [
            "model": settings.model,
            "max_tokens": settings.maxTokens,
            "temperature": settings.temperature,
            "messages": apiMessages,
        ]

        if !tools.isEmpty {
            let openAITools = tools.map { tool -> [String: Any] in
                [
                    "type": "function",
                    "function": [
                        "name": tool["name"] as? String ?? "",
                        "description": tool["description"] as? String ?? "",
                        "parameters": tool["input_schema"] ?? [:],
                    ],
                ]
            }
            body["tools"] = openAITools
        }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw LLMError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw LLMError.apiError(statusCode: httpResponse.statusCode, message: errorBody)
        }

        return try parseOpenAIResponse(data: data)
    }

    private func parseOpenAIResponse(data: Data) throws -> LLMResponse {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any]
        else {
            throw LLMError.parseError
        }

        let text = message["content"] as? String ?? ""
        var toolCalls: [ToolCall] = []

        if let calls = message["tool_calls"] as? [[String: Any]] {
            for call in calls {
                if let id = call["id"] as? String,
                   let function = call["function"] as? [String: Any],
                   let name = function["name"] as? String
                {
                    let args = function["arguments"] as? String ?? "{}"
                    toolCalls.append(ToolCall(
                        id: id, name: name, arguments: args, status: .pending
                    ))
                }
            }
        }

        let finishReason = firstChoice["finish_reason"] as? String
        return LLMResponse(
            text: text,
            toolCalls: toolCalls,
            stopReason: finishReason == "tool_calls" ? .toolUse : .endTurn,
            usage: parseUsage(json: json)
        )
    }

    // MARK: - Helpers

    private func parseUsage(json: [String: Any]) -> LLMResponse.Usage? {
        guard let usage = json["usage"] as? [String: Any] else { return nil }
        return LLMResponse.Usage(
            inputTokens: usage["input_tokens"] as? Int ?? usage["prompt_tokens"] as? Int ?? 0,
            outputTokens: usage["output_tokens"] as? Int ?? usage["completion_tokens"] as? Int ?? 0
        )
    }
}

// MARK: - Response Types

struct LLMResponse {
    let text: String
    let toolCalls: [ToolCall]
    let stopReason: StopReason
    let usage: Usage?

    enum StopReason {
        case endTurn
        case toolUse
        case maxTokens
    }

    struct Usage {
        let inputTokens: Int
        let outputTokens: Int
    }
}

enum LLMError: LocalizedError {
    case missingAPIKey
    case invalidResponse
    case apiError(statusCode: Int, message: String)
    case parseError

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "API key not configured. Go to Settings to add your API key."
        case .invalidResponse:
            return "Received invalid response from server."
        case .apiError(let code, let message):
            return "API error (\(code)): \(message)"
        case .parseError:
            return "Failed to parse LLM response."
        }
    }
}
