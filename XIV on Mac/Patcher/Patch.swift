//
//  Patch.swift
//  XIV on Mac
//
//  Created by Marc-Aurel Zent on 25.02.22.
//

import Foundation
import XIVLauncher

public struct Patch: Codable {
    let version, hashType: String
    private let _url: String
    let hashBlockSize: Int
    let hashes: [String]?
    let length: Int64

    enum CodingKeys: String, CodingKey {
        case version = "VersionId"
        case hashType = "HashType"
        case _url = "Url"
        case hashBlockSize = "HashBlockSize"
        case hashes = "Hashes"
        case length = "Length"
    }

    static var dir: URL {
        Settings.region.directory.appendingPathComponent("patch")
    }

    var url: URL {
        URL(string: _url)!
    }

    var name: String {
        [repo.rawValue, String(url.lastPathComponent.dropLast(6))].joined(
            separator: "/")
    }

    var path: String {
        url.pathComponents.dropFirst().joined(separator: "/")
    }

    var repo: FFXIVRepo {
        // Chinese paths have an additional component in front.
        url.pathComponents.lazy.compactMap(FFXIVRepo.init).first
            ?? (url.pathComponents.contains("boot") ? .boot : .game)
    }

    static func totalLength(_ patches: [Patch]) -> Int64 {
        patches.map { $0.length }.reduce(0, +)
    }

    static func totalLength(_ patches: ArraySlice<Patch>) -> Int64 {
        totalLength(Array(patches))
    }

    private static let keepKey = "KeepPatches"
    static var keep: Bool {
        get {
            UserDefaults.standard.bool(forKey: keepKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: keepKey)
        }
    }

    static var userAgent: String {
        String(cString: getPatcherUserAgent())
    }

    static var bootPatches: [Patch] {
        get throws {
            try JSONDecoder().decode(
                xlResult: getBootPatches(), orThrow: XLError.runtimeError)
        }
    }

    /// Korea and China only. Global game patches are part of the login result.
    static var gamePatches: [Patch] {
        get throws {
            try JSONDecoder().decode(
                xlResult: getGamePatches(), orThrow: XLError.runtimeError)
        }
    }

    func install() throws {
        let patchPath = Patch.dir.appendingPathComponent(path).path
        let patchPathCString = FileManager.default.fileSystemRepresentation(
            withPath: patchPath)
        let valid = checkPatchValidity(
            patchPathCString, Int(length), hashBlockSize, hashType,
            hashes?.joined(separator: ",") ?? "")
        guard valid else {
            try? FileManager.default.removeItem(atPath: patchPath)
            throw PatchError.failed(
                NSLocalizedString("PATCH_ERROR_INFORMATIVE", comment: ""))
        }
        var repo = self.repo
        let res = String(
            cString: installPatch(patchPathCString, repo.patchURL.path))
        if res == "OK" {
            repo.ver = version
            Log.information("Updated ver to \(repo.ver)")
        } else {
            throw PatchError.failed(res)
        }
        if !Patch.keep {
            try? FileManager.default.removeItem(atPath: patchPath)
        }
    }
}

private enum PatchError: LocalizedError {
    case failed(String)
    var errorDescription: String? {
        switch self {
        case .failed(let message): return message
        }
    }
}
