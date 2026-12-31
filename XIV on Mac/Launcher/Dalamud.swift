//
//  Dalamud.swift
//  XIV on Mac
//
//  Created by Marc-Aurel Zent on 10.02.23.
//

import Foundation
import XIVLauncher

enum Dalamud {
    enum InstallState: UInt8 {
        case ok
        case failed
        case outOfDate
    }

    /// Waits for the updater to finish.
    static var installState: InstallState {
        InstallState(rawValue: getDalamudInstallState()) ?? .failed
    }

    enum LoadMethod: UInt8 {
        case entryPoint
        case dllInject
        case ACLonly
    }
}
