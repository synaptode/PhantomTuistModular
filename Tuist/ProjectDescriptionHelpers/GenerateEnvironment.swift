import ConfigurationPlugin
import Foundation
import ProjectDescription

public let generateEnvironmentScripts: [TargetScript] = {
    let environment = ProcessInfo.processInfo.environment["TUIST_ENV"] ?? ""
    return environment == "DEV" ? [.swiftLint] : []
}()
