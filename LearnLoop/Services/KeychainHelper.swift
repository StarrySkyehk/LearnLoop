import Foundation
import Security

protocol APIKeyStorage {
    func saveAPIKey(_ key: String)
    func loadAPIKey() -> String
    func deleteAPIKey()
}

final class KeychainHelper: APIKeyStorage {
    private let service: String
    private let account: String

    init(
        service: String = "com.starryskyehk.learnloop.ai",
        account: String = "ai_api_key"
    ) {
        self.service = service
        self.account = account
    }

    func saveAPIKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            deleteAPIKey()
            return
        }
        guard let data = trimmed.data(using: .utf8) else { return }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        SecItemDelete(query as CFDictionary)

        var addQuery = query
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(addQuery as CFDictionary, nil)
    }

    func loadAPIKey() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let key = String(data: data, encoding: .utf8) else {
            return ""
        }
        return key
    }

    func deleteAPIKey() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

final class InMemoryAPIKeyStorage: APIKeyStorage {
    private var storedKey: String = ""

    func saveAPIKey(_ key: String) {
        storedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func loadAPIKey() -> String {
        storedKey
    }

    func deleteAPIKey() {
        storedKey = ""
    }
}
