import Testing
import Foundation
import AgentLLM
@testable import Agent_

// TrustedRouter provider wiring — APIProvider identity, keychain/defaults keys,
// picker visibility, the LLMProviderSetup config and the model catalog decoder.

@MainActor
struct TrustedRouterProviderTests {

    @Test func identity() throws {
        #expect(APIProvider(rawValue: "trustedRouter") == .trustedRouter)
        #expect(APIProvider.trustedRouter.displayName == "TrustedRouter")
        #expect(APIProvider.selectableProviders.contains(.trustedRouter))
        let data = try JSONEncoder().encode(APIProvider.trustedRouter)
        #expect(try JSONDecoder().decode(APIProvider.self, from: data) == .trustedRouter)
    }

    @Test func keychainAndDefaultsKeys() {
        #expect(APIProvider.trustedRouter.keychainAccount == "com.agent.trustedrouter-api-key")
        #expect(APIProvider.trustedRouter.modelDefaultsKey == "trustedRouterModel")
        #expect(APIProvider.trustedRouter.temperatureDefaultsKey == "trustedRouterTemperature")
        let others = APIProvider.allCases.filter { $0 != .trustedRouter }.map(\.keychainAccount)
        #expect(!others.contains(APIProvider.trustedRouter.keychainAccount))
    }

    @Test func setupConfig() {
        let config = LLMProviderSetup.config(for: .trustedRouter)
        #expect(config.id == "trustedRouter")
        #expect(config.displayName == "TrustedRouter")
        #expect(config.kind == .cloudAPI)
        #expect(config.apiProtocol == .openAI)
        #expect(config.requiresAPIKey)
        #expect(config.endpoint.chatURL == "https://api.trustedrouter.com/v1/chat/completions")
        #expect(config.endpoint.modelsURL == "https://api.trustedrouter.com/v1/models")
        #expect(config.endpoint.authHeader == "Authorization")
        #expect(config.endpoint.authPrefix == "Bearer ")
        #expect(config.capabilities.contains(.tools))
        #expect(config.capabilities.contains(.streaming))
    }

    @Test func registeredConfigMatchesSetup() {
        LLMProviderSetup.registerAllProviders()
        #expect(APIProvider.trustedRouter.config.endpoint.chatURL == "https://api.trustedrouter.com/v1/chat/completions")
    }

    @Test func catalogKeepsOnlyModelsAgentCanDrive() throws {
        let body = """
        {"data": [
          {"id": "vendor/beta", "name": "Beta", "context_length": 128000, "supported_parameters": ["tools"],
           "architecture": {"input_modalities": ["text", "image"]}},
          {"id": "vendor/alpha", "name": "", "context_length": 8192, "supported_parameters": ["tools", "stop"],
           "architecture": {"input_modalities": ["text"]}},
          {"id": "vendor/chat-only", "name": "Chat only", "context_length": 8192, "supported_parameters": ["stop"]},
          {"id": "vendor/no-window", "name": "No window", "supported_parameters": ["tools"]},
          {"name": "No id", "context_length": 8192, "supported_parameters": ["tools"]},
          {"id": "vendor/odd", "name": "Odd", "context_length": "8192", "supported_parameters": null}
        ]}
        """
        let catalog = try AgentViewModel.toolModels(fromOpenRouterCatalog: Data(body.utf8))
        #expect(catalog.models.map(\.id) == ["vendor/beta", "vendor/alpha"])
        #expect(catalog.models.map(\.name) == ["Beta", "vendor/alpha"])
        #expect(catalog.vision == ["vendor/beta": true, "vendor/alpha": false])
        #expect(try AgentViewModel.toolModels(fromOpenRouterCatalog: Data("{}".utf8)).models.isEmpty)
    }
}
