import Foundation
import Security

/// 钥匙串访问封装，用于安全存储敏感配置（如 API Key）。
enum Keychain {
    /// 保存字符串到钥匙串。
    /// - Parameters:
    ///   - value: 待保存的字符串。
    ///   - key: 钥匙串账户标识。
    /// - Returns: 是否保存成功。
    @discardableResult
    static func save(_ value: String, key: String) -> Bool {
        guard let data = value.data(using: .utf8) else { return false }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        SecItemDelete(query as CFDictionary)
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    /// 从钥匙串读取字符串。
    /// - Parameter key: 钥匙串账户标识。
    /// - Returns: 保存的字符串，不存在时返回 `nil`。
    static func load(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// 从钥匙串删除指定项。
    /// - Parameter key: 钥匙串账户标识。
    static func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}
