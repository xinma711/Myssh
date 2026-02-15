import SwiftUI

/// Displays and manages available skills
struct SkillsView: View {
    @ObservedObject var skillManager: SkillManager

    var body: some View {
        NavigationStack {
            List {
                ForEach(SkillDefinition.Category.allCases, id: \.rawValue) { category in
                    let skills = skillManager.skills.filter { $0.category == category }
                    if !skills.isEmpty {
                        Section(category.rawValue) {
                            ForEach(skills) { skill in
                                SkillRow(skill: binding(for: skill))
                            }
                        }
                    }
                }
            }
            .navigationTitle("Skills")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func binding(for skill: SkillDefinition) -> Binding<SkillDefinition> {
        guard let index = skillManager.skills.firstIndex(where: { $0.id == skill.id }) else {
            fatalError("Skill not found")
        }
        return $skillManager.skills[index]
    }
}

struct SkillRow: View {
    @Binding var skill: SkillDefinition

    var body: some View {
        HStack {
            Image(systemName: skill.icon)
                .font(.title3)
                .foregroundStyle(.blue)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(skill.name)
                    .font(.body)
                    .fontWeight(.medium)

                Text(skill.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer()

            Toggle("", isOn: $skill.isEnabled)
                .labelsHidden()
        }
        .padding(.vertical, 4)
    }
}
