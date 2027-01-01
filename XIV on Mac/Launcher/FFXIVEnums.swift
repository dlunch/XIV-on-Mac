//
//  FFXIVEnums.swift
//  XIV on Mac
//
//  Created by Marc-Aurel Zent on 17.03.22.
//

import Foundation

public enum FFXIVPlatform: UInt8 {
    case windows = 0
    case mac = 1
    case steam = 2
}

public enum FFXIVLanguage: UInt8 {
    case japanese = 0
    case english = 1
    case french = 3
    case german = 2

    static func guessFromLocale() -> FFXIVLanguage {
        switch Locale.current.language.languageCode?.identifier {
        case "ja"?:
            return .japanese
        case "en"?:
            return .english
        case "fr"?:
            return .french
        case "de"?:
            return .german
        default:
            return .english
        }
    }

    var code: String {
        switch self {
        case .english:
            switch TimeZone.current.identifier.split(separator: "/").first ?? ""
            {
            case "America", "Antarctica", "Pacific":
                return "en-us"
            default:
                return "en-gb"
            }
        case .french:
            return "fr"
        case .german:
            return "de"
        case .japanese:
            return "ja"
        }
    }
}

/// The raw values are the ones loadConfig expects.
public enum FFXIVRegion: UInt8, CaseIterable {
    case global = 0
    case korea = 1
    case china = 2

    var name: String {
        switch self {
        case .global:
            return String(localized: "Global")
        case .korea:
            return String(localized: "Korea")
        case .china:
            return String(localized: "China")
        }
    }

    /// The regions share everything in the application support directory except the game itself.
    var defaultGameDirectory: URL {
        switch self {
        case .global:
            return Util.applicationSupport.appendingPathComponent("ffxiv")
        case .korea:
            return Util.applicationSupport.appendingPathComponent("ffxivKorea")
        case .china:
            return Util.applicationSupport.appendingPathComponent("ffxivChina")
        }
    }

    /// Appended to the keys of settings that every region has its own value for.
    var settingSuffix: String {
        switch self {
        case .global:
            return ""
        case .korea:
            return ".Korea"
        case .china:
            return ".China"
        }
    }

    /// Identifies the accounts of a region in the keychain. The Chinese game can only be patched.
    var loginServer: String? {
        switch self {
        case .global:
            return "https://secure.square-enix.com"
        case .korea:
            return "https://newlauncher.ff14.co.kr"
        case .china:
            return nil
        }
    }

    /// Shown instead of the news, which Frontier only has for the global game.
    var website: URL? {
        switch self {
        case .global:
            return nil
        case .korea:
            return URL(string: "https://www.ff14.co.kr/")
        case .china:
            return URL(string: "https://ff.web.sdo.com/")
        }
    }

    /// The other regions only patch the game directory.
    var hasBoot: Bool { self == .global }
    var hasLicenses: Bool { self == .global }
    var hasEncryptedArguments: Bool { self == .global }
    var hasRepair: Bool { self == .global }
    var hasDalamud: Bool { self != .china }
    var hasDalamudBranches: Bool { self == .global }
}

public enum XLError: LocalizedError {
    case loginError(String)
    case startError(String)
    case runtimeError(String)

    public var errorDescription: String? {
        switch self {
        case .loginError(let message), .startError(let message),
            .runtimeError(let message):
            return message
        }
    }

    var tryMap: Error {
        switch self {
        case .loginError(let errorMessage):
            switch errorMessage {
            case "SteamAPI_Init() failed.":
                return FFXIVLoginError.noSteamTicket
            case "ID or password is incorrect.":
                return FFXIVLoginError.incorrectCredentials
            default:
                return self
            }
        case .startError(let errorMessage):
            switch errorMessage {
            default:
                return self
            }
        case .runtimeError(let errorMessage):
            switch errorMessage {
            default:
                return self
            }
        }
    }
}

extension JSONDecoder {
    /// Decodes and frees a result of XIVLauncher, which is an error message if it is not the expected JSON.
    func decode<T: Decodable>(
        xlResult: UnsafePointer<CChar>, orThrow failure: (String) -> XLError
    ) throws -> T {
        defer { free(UnsafeMutableRawPointer(mutating: xlResult)) }
        let result = String(cString: xlResult)
        do {
            return try decode(T.self, from: Data(result.utf8))
        } catch {
            throw failure(result).tryMap
        }
    }
}

public enum FFXIVLoginError: Error {
    case incorrectCredentials
    case noSteamTicket
    case steamUserError
    case notPlayable
    case noTerms
    case protocolError
    case networkError
    case noInstall
    case maintenance
    case multibox
    case killswitch
    case unexpected(code: Int)
}

extension FFXIVLoginError: LocalizedError {
    public var failureReason: String? {
        switch self {
        case .incorrectCredentials:
            return NSLocalizedString("INCORRECT_CREDENTIALS_SHORT", comment: "")
        case .noSteamTicket:
            return NSLocalizedString("NO_STEAM_TICKET_SHORT", comment: "")
        case .steamUserError:
            return NSLocalizedString("STEAM_USER_ERROR_SHORT", comment: "")
        case .notPlayable:
            return NSLocalizedString("NOT_PLAYABLE_SHORT", comment: "")
        case .noTerms:
            return NSLocalizedString("NO_TERMS_SHORT", comment: "")
        case .protocolError:
            return NSLocalizedString("PROTOCOL_ERROR_SHORT", comment: "")
        case .networkError:
            return NSLocalizedString("NETWORK_ERROR_SHORT", comment: "")
        case .noInstall:
            return NSLocalizedString("NO_INSTALL_SHORT", comment: "")
        case .maintenance:
            return NSLocalizedString("MAINTENANCE_SHORT", comment: "")
        case .multibox:
            return NSLocalizedString("MULTIBOX_SHORT", comment: "")
        case .killswitch:
            return NSLocalizedString("KILLSWITCH_SHORT", comment: "")
        case .unexpected:
            return NSLocalizedString(
                "UNEXPECTED_SHORT", comment: "Unexpected Error Title")
        }
    }

    public var errorDescription: String? {
        switch self {
        case .incorrectCredentials:
            return NSLocalizedString("INCORRECT_CREDENTIALS", comment: "")
        case .noSteamTicket:
            return NSLocalizedString("NO_STEAM_TICKET", comment: "")
        case .steamUserError:
            return NSLocalizedString("STEAM_USER_ERROR", comment: "")
        case .notPlayable:
            return NSLocalizedString("NOT_PLAYABLE", comment: "")
        case .noTerms:
            return NSLocalizedString("NO_TERMS", comment: "")
        case .protocolError:
            return NSLocalizedString("PROTOCOL_ERROR", comment: "")
        case .networkError:
            return NSLocalizedString("NETWORK_ERROR", comment: "")
        case .noInstall:
            return NSLocalizedString("NO_INSTALL", comment: "")
        case .maintenance:
            return NSLocalizedString("MAINTENANCE", comment: "")
        case .multibox:
            return NSLocalizedString("MULTIBOX", comment: "")
        case .killswitch:
            return NSLocalizedString("KILLSWITCH", comment: "")
        case .unexpected:
            return NSLocalizedString(
                "UNEXPECTED", comment: "Unexpected Error Description")
        }
    }
}
