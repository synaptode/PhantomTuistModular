import Foundation
import ProjectDescription

public enum UIFramework: String {
    case swiftUI = "SwiftUI"
    case uiKit = "UIKit"
}

public struct ProjectEnvironment {
    public let name: String
    public let organizationName: String
    public let destinations: Destinations
    public let minimumDeploymentTarget: String
    public let uiFramework: UIFramework
    public let baseSetting: SettingsDictionary
}

public let env = ProjectEnvironment(
    name: "PhantomTuistModular",
    organizationName: "Synaptode",
    destinations: [.iPhone, .iPad],
    minimumDeploymentTarget: "16.0",
    uiFramework: .uiKit,
    baseSetting: [:]
)