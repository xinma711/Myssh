import Foundation
import UIKit
import UserNotifications

// MARK: - Current Time

struct CurrentTimeSkill: SkillExecutor {
    func execute(arguments: [String: Any]) async throws -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.timeStyle = .long
        return "Current date and time: \(formatter.string(from: Date()))"
    }
}

// MARK: - Device Info

struct DeviceInfoSkill: SkillExecutor {
    func execute(arguments: [String: Any]) async throws -> String {
        let device = await UIDevice.current
        let info = await [
            "Device: \(device.name)",
            "Model: \(device.model)",
            "System: \(device.systemName) \(device.systemVersion)",
            "Battery Level: \(Int(device.batteryLevel * 100))%",
            "Battery State: \(batteryStateString(device.batteryState))",
        ]
        return info.joined(separator: "\n")
    }

    private func batteryStateString(_ state: UIDevice.BatteryState) -> String {
        switch state {
        case .unplugged: return "Unplugged"
        case .charging: return "Charging"
        case .full: return "Full"
        case .unknown: return "Unknown"
        @unknown default: return "Unknown"
        }
    }
}

// MARK: - Web Search (using DuckDuckGo Instant Answer API)

struct WebSearchSkill: SkillExecutor {
    func execute(arguments: [String: Any]) async throws -> String {
        guard let query = arguments["query"] as? String else {
            return "Error: Missing 'query' parameter"
        }

        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let urlString = "https://api.duckduckgo.com/?q=\(encoded)&format=json&no_html=1"
        guard let url = URL(string: urlString) else {
            return "Error: Invalid search query"
        }

        let (data, _) = try await URLSession.shared.data(from: url)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return "No results found."
        }

        var results: [String] = []

        if let abstract = json["Abstract"] as? String, !abstract.isEmpty {
            results.append("Summary: \(abstract)")
        }

        if let topics = json["RelatedTopics"] as? [[String: Any]] {
            for topic in topics.prefix(5) {
                if let text = topic["Text"] as? String {
                    results.append("• \(text)")
                }
            }
        }

        return results.isEmpty ? "No results found for '\(query)'." : results.joined(separator: "\n\n")
    }
}

// MARK: - Calculator

struct CalculatorSkill: SkillExecutor {
    func execute(arguments: [String: Any]) async throws -> String {
        guard let expression = arguments["expression"] as? String else {
            return "Error: Missing 'expression' parameter"
        }

        let expr = NSExpression(format: expression)
        if let result = expr.expressionValue(with: nil, context: nil) as? NSNumber {
            return "Result: \(result)"
        }

        return "Error: Could not evaluate expression '\(expression)'"
    }
}

// MARK: - Reminder

struct ReminderSkill: SkillExecutor {
    func execute(arguments: [String: Any]) async throws -> String {
        guard let message = arguments["message"] as? String else {
            return "Error: Missing 'message' parameter"
        }

        let seconds: Double
        if let s = arguments["seconds"] as? Double {
            seconds = s
        } else if let s = arguments["seconds"] as? Int {
            seconds = Double(s)
        } else {
            seconds = 60
        }

        let center = UNUserNotificationCenter.current()
        let granted = try await center.requestAuthorization(options: [.alert, .sound])
        guard granted else {
            return "Error: Notification permission not granted"
        }

        let content = UNMutableNotificationContent()
        content.title = "Jarvis Reminder"
        content.body = message
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: trigger
        )

        try await center.add(request)
        return "Reminder set: '\(message)' in \(Int(seconds)) seconds."
    }
}

// MARK: - Clipboard

struct ClipboardSkill: SkillExecutor {
    func execute(arguments: [String: Any]) async throws -> String {
        guard let action = arguments["action"] as? String else {
            return "Error: Missing 'action' parameter"
        }

        let pasteboard = await UIPasteboard.general

        switch action {
        case "read":
            let text = await pasteboard.string ?? "(clipboard is empty)"
            return "Clipboard contents: \(text)"
        case "write":
            guard let text = arguments["text"] as? String else {
                return "Error: Missing 'text' parameter for write action"
            }
            await MainActor.run { UIPasteboard.general.string = text }
            return "Text copied to clipboard."
        default:
            return "Error: Unknown action '\(action)'. Use 'read' or 'write'."
        }
    }
}

// MARK: - HTTP Request

struct HTTPRequestSkill: SkillExecutor {
    func execute(arguments: [String: Any]) async throws -> String {
        guard let urlString = arguments["url"] as? String,
              let url = URL(string: urlString)
        else {
            return "Error: Missing or invalid 'url' parameter"
        }

        var request = URLRequest(url: url)
        request.httpMethod = (arguments["method"] as? String) ?? "GET"
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            return "Error: Invalid response"
        }

        let body = String(data: data, encoding: .utf8) ?? "(binary data)"
        let truncated = body.count > 2000 ? String(body.prefix(2000)) + "... (truncated)" : body

        return "HTTP \(httpResponse.statusCode)\n\(truncated)"
    }
}
