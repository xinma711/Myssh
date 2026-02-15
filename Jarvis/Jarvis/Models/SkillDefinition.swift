import Foundation

/// Defines a skill (tool) that Jarvis can use
struct SkillDefinition: Identifiable, Codable {
    let id: String
    let name: String
    let description: String
    let icon: String
    let category: Category
    var isEnabled: Bool
    let parameters: [Parameter]

    enum Category: String, Codable, CaseIterable {
        case device = "Device"
        case web = "Web"
        case productivity = "Productivity"
        case system = "System"
    }

    struct Parameter: Codable {
        let name: String
        let type: String
        let description: String
        let required: Bool
    }

    /// Convert to LLM tool format for API calls
    var asToolJSON: [String: Any] {
        var properties: [String: Any] = [:]
        var requiredParams: [String] = []

        for param in parameters {
            properties[param.name] = [
                "type": param.type,
                "description": param.description,
            ]
            if param.required {
                requiredParams.append(param.name)
            }
        }

        return [
            "name": id,
            "description": description,
            "input_schema": [
                "type": "object",
                "properties": properties,
                "required": requiredParams,
            ],
        ]
    }
}
