import SwiftUI

/// First-launch onboarding to collect API key
struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    @State private var apiKey = ""
    @State private var selectedProvider: LLMProvider = .anthropic

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()

                // Hero
                VStack(spacing: 16) {
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 80))
                        .foregroundStyle(.blue.gradient)

                    Text("Welcome to Jarvis")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Your personal AI assistant,\npowered by large language models.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                // Setup form
                VStack(spacing: 16) {
                    // Provider picker
                    Picker("AI Provider", selection: $selectedProvider) {
                        ForEach(LLMProvider.allCases) { provider in
                            Text(provider.displayName).tag(provider)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    // API Key input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("API Key")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        SecureField("Enter your \(selectedProvider.displayName) API key", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    .padding(.horizontal)

                    Text("Your API key is stored locally on your device and never sent to any server other than the AI provider you select.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }

                Spacer()

                // Get started button
                Button {
                    appState.settingsManager.provider = selectedProvider
                    appState.settingsManager.model = selectedProvider.defaultModel
                    appState.settingsManager.apiKey = apiKey
                    appState.isOnboarded = true
                } label: {
                    Text("Get Started")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(apiKey.isEmpty ? .gray : .blue)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(apiKey.isEmpty)
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
        }
    }
}
