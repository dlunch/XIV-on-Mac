//
//  KoreanLogin.swift
//  XIV on Mac
//
//  Created by Inseok Lee on 31.12.26.
//

import AppKit
import CommonCrypto
import KeychainAccess
import XIVLauncher

/// The steps of a login attempt, which XIVLauncher keeps the session of.
enum KoreanLogin {
    private struct Challenge: Decodable {
        let captchaImage: Data

        enum CodingKeys: String, CodingKey {
            case captchaImage = "CaptchaImage"
        }
    }

    private struct Response: Decodable {
        let otpRequired: Bool

        enum CodingKeys: String, CodingKey {
            case otpRequired = "OtpRequired"
        }
    }

    /// Starts a new attempt, which ends the previous one.
    static func fetchCaptcha() throws -> NSImage {
        let challenge: Challenge = try JSONDecoder().decode(
            xlResult: koreanPrepareLogin(), orThrow: XLError.loginError)
        guard let image = NSImage(data: challenge.captchaImage) else {
            throw XLError.loginError(
                "The login server returned an unexpected response.")
        }
        return image
    }

    /// - Returns: Whether the account needs a one-time password to continue.
    static func login(username: String, password: String, captchaCode: String)
        throws -> Bool
    {
        let response: Response = try JSONDecoder().decode(
            xlResult: koreanLogin(username, password, captchaCode),
            orThrow: XLError.loginError)
        return response.otpRequired
    }

    static func submit(oneTimePassword: String) throws {
        let resultCString = koreanSubmitOtp(oneTimePassword)!
        defer { free(UnsafeMutableRawPointer(mutating: resultCString)) }
        let result = String(cString: resultCString)
        guard result == "OK" else {
            throw XLError.loginError(result).tryMap
        }
    }

    static func startGame(_ dalamudOk: Bool) throws -> ProcessInformation {
        try JSONDecoder().decode(
            xlResult: koreanStartGame(dalamudOk), orThrow: XLError.startError)
    }
}

/// An account of the U-OTP service, which issues the one-time passwords of the Korean game.
struct KoreanOTPAccount: Codable {
    let oid: UInt64
    let seed: Data

    private static let keychain = Keychain(
        server: FFXIVRegion.korea.loginServer!, protocolType: .https)

    static func stored(username: String) -> KoreanOTPAccount? {
        keychain[data: "\(username)(OTP secret)"].flatMap {
            try? JSONDecoder().decode(KoreanOTPAccount.self, from: $0)
        }
    }

    func store(username: String) {
        KoreanOTPAccount.keychain[data: "\(username)(OTP secret)"] =
            try! JSONEncoder().encode(self)
    }

    func token(at date: Date = Date()) -> String {
        // The service counts seconds since 2000 in Korean time with 365-day years and 30-day months.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        let time = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second], from: date)
        let now =
            UInt64(time.year! - 2000) * 31_536_000
            + UInt64(time.month! - 1) * 2_592_000
            + UInt64(time.day! - 1) * 86_400 + UInt64(time.hour!) * 3_600
            + UInt64(time.minute!) * 60 + UInt64(time.second!)

        func bytes(_ value: UInt64) -> [UInt8] {
            [0, 0, 0] + withUnsafeBytes(of: value.bigEndian, Array.init)
        }
        var key = [UInt8](repeating: 0, count: Int(CC_SHA1_DIGEST_LENGTH))
        let account = bytes(oid) + seed
        CC_SHA1(account, CC_LONG(account.count), &key)
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA1_DIGEST_LENGTH))
        let step = bytes(now / 10)
        CCHmac(
            CCHmacAlgorithm(kCCHmacAlgSHA1), key, key.count, step, step.count,
            &digest)

        let offset = Int(digest[digest.count - 1] & 0xF)
        var token = digest[offset..<offset + 4].reduce(UInt32(0)) {
            $0 << 8 | UInt32($1)
        }
        // Two bits tell the server which third of a 30 second window the token is from.
        token &= 0xFFFFDB
        switch now % 30 {
        case 10..<20: token |= 4
        case 20..<30: token |= 32
        default: break
        }
        return String(format: "%07u", token % 10_000_000)
    }
}
