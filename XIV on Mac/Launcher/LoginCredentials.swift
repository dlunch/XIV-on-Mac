//
//  LoginCredentials.swift
//  XIV on Mac
//
//  Created by Marc-Aurel Zent on 02.02.22.
//

import Foundation
import KeychainAccess
import OrderedCollections

public struct LoginCredentials {
    private static var keychain: Keychain? {
        Settings.region.loginServer.map {
            Keychain(server: $0, protocolType: .https)
        }
    }
    let username: String
    let password: String
    var oneTimePassword: String?

    public init(username: String) {
        self.username = username
        password = ""
        oneTimePassword = nil
    }

    public init(
        username: String, password: String, oneTimePassword: String? = nil
    ) {
        self.username = username
        self.password = password
        self.oneTimePassword = oneTimePassword
    }

    static func storedLogin(username: String) -> LoginCredentials? {
        guard let storedPassword = try? keychain?.get(username) else {
            return nil
        }
        return LoginCredentials(username: username, password: storedPassword)
    }

    static func deleteLogin(username: String) {
        keychain?[username] = nil
    }

    public func saveLogin() {
        LoginCredentials.keychain?[username] = password
    }

    public func deleteLogin() {
        LoginCredentials.deleteLogin(username: username)
    }

    static var accounts: [LoginCredentials] {
        (keychain?.allKeys() ?? []).compactMap { storedLogin(username: $0) }
            .filter { !$0.username.contains(" ") }
    }
}
