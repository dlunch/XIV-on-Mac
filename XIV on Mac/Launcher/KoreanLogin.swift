//
//  KoreanLogin.swift
//  XIV on Mac
//
//  Created by Inseok Lee on 31.12.26.
//

import AppKit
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
