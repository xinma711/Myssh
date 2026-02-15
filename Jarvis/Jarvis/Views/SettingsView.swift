import SwiftUI

/// App settings and configuration
struct SettingsView: View {
    @ObservedObject var settings: SettingsManager
    @State private var showingAPIKeyInput = false
    @State private var tempAPIKey = ""

    var body: some View {
        NavigationStack {
            Form {
                // LLM Provider
                Section("AI Provider") {
                    Picker("Provider", selection: $settings.provider) {
                        ForEach(LLMProvider.allCases) { provider in
                            Text(provider.displayName).tag(provider)
                        }
                    }

                    Picker("Model", selection: $settings.model) {
                        ForEach(settings.provider.availableModels, id: \.self) { model in
                            Text(model).tag(model)
                        }
                    }

                    HStack {
                        Text("API Key")
                        Spacer()
                        if settings.apiKey != nil {
                            Text("Configured")
                                .foregroundStyle(.green)
                            Button("Change") {
                                tempAPIKey = ""
                                showingAPIKeyInput = true
                            }
                            .font(.caption)
                        } else {
                            Button("Set Key") {
                                tempAPIKey = ""
                                showingAPIKeyInput = true
                            }
                        }
                    }
                }

                // Model Parameters
                Section("Model Parameters") {
                    HStack {
                        Text("Temperature")
                        Spacer()
                        Text(String(format: "%.1f", settings.temperature))
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $settings.temperature, in: 0...2, step: 0.1)

                    Stepper("Max Tokens: \(settings.maxTokens)", value: $settings.maxTokens, in: 256...8192, step: 256)
                }

                // Voice
                Section("Voice") {
                    Toggle("Voice Response", isOn: $settings.voiceEnabled)
                    Toggle("Haptic Feedback", isOn: $settings.hapticEnabled)
                }

                // System Prompt
                Section("System Prompt") {
                    TextEditor(text: $settings.systemPrompt)
                        .frame(minHeight: 100)
                        .font(.caption)

                    Button("Reset to Default") {
                        settings.systemPrompt = SettingsManager.defaultSystemPrompt
                    }
                    .font(.caption)
                    .foregroundStyle(.red)
                }

                // About
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Inspired by")
                        Spacer()
                        Text("OpenClaw")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Enter API Key", isPresented: $showingAPIKeyInput) {
                TextField("API Key", text: $tempAPIKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("Save") {
                    if !tempAPIKey.isEmpty {
                        settings.apiKey = tempAPIKey
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Enter your \(settings.provider.displayName) API key.")
            }
        }
    }
}
