#!/usr/bin/swift
import Foundation

let environmentFilePath = "Plugin/EnvironmentPlugin/ProjectDescriptionHelpers/ProjectEnvironment.swift"
enum UIFramework {
    case swiftUI
    case uiKit

    var rawValue: String {
        switch self {
        case .swiftUI:
            return "SwiftUI"
        case .uiKit:
            return "UIKit"
        }
    }

    var generatedCaseName: String {
        switch self {
        case .swiftUI:
            return "swiftUI"
        case .uiKit:
            return "uiKit"
        }
    }
}

func handleSIGINT(_ signal: Int32) {
    exit(0)
}

signal(SIGINT, handleSIGINT)

func writeCodeInFile(filePath: String, codes: String) {
    let fileURL = URL(fileURLWithPath: filePath)
    do {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
            attributes: nil
        )
        try codes.write(to: fileURL, atomically: true, encoding: .utf8)
    } catch {
        fatalError("Failed to write \(filePath): \(error)")
    }
}

func createDirectory(path: String) {
    do {
        try FileManager.default.createDirectory(
            atPath: path,
            withIntermediateDirectories: true,
            attributes: nil
        )
    } catch {
        fatalError("Failed to create directory: \(path)")
    }
}

func prompt(_ message: String, default defaultValue: String) -> String {
    print(message, terminator: " : ")
    let value = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    return value.isEmpty ? defaultValue : value
}

func hasProjectManifests() -> Bool {
    let enumerator = FileManager.default.enumerator(atPath: "Projects")

    while let item = enumerator?.nextObject() as? String {
        if item.hasSuffix("/Project.swift") || item == "Project.swift" {
            return true
        }
    }

    return false
}

func parsedVersionComponents(_ version: String) -> [Int] {
    version.split(separator: ".").compactMap { Int($0) }
}

func normalizedDeploymentTarget(_ version: String) -> String {
    let trimmed = version.trimmingCharacters(in: .whitespacesAndNewlines)
    let components = trimmed.split(separator: ".", omittingEmptySubsequences: false)

    if components.count == 1, Int(components[0]) != nil {
        return "\(trimmed).0"
    }

    return trimmed
}

func isVersion(_ version: String, greaterThanOrEqualTo minimum: String) -> Bool {
    let versionComponents = parsedVersionComponents(version)
    let minimumComponents = parsedVersionComponents(minimum)
    let maxCount = max(versionComponents.count, minimumComponents.count)

    for index in 0..<maxCount {
        let versionValue = index < versionComponents.count ? versionComponents[index] : 0
        let minimumValue = index < minimumComponents.count ? minimumComponents[index] : 0

        if versionValue != minimumValue {
            return versionValue > minimumValue
        }
    }

    return true
}

func uiFramework(from value: String) -> UIFramework? {
    switch value.lowercased() {
    case "swiftui", "swift ui":
        return .swiftUI
    case "uikit", "ui kit":
        return .uiKit
    default:
        return nil
    }
}

func envString(projectName: String, organizationName: String, minimumDeploymentTarget: String, uiFramework: UIFramework) -> String {
    let normalizedDeploymentTarget = normalizedDeploymentTarget(minimumDeploymentTarget)
    return """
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
    name: "\(projectName)",
    organizationName: "\(organizationName)",
    destinations: [.iPhone, .iPad],
    minimumDeploymentTarget: "\(normalizedDeploymentTarget)",
    uiFramework: .\(uiFramework.generatedCaseName),
    baseSetting: [:]
)
"""
}

func makeEnv(projectName: String, organizationName: String, minimumDeploymentTarget: String, uiFramework: UIFramework) {
    let env = envString(
        projectName: projectName,
        organizationName: organizationName,
        minimumDeploymentTarget: minimumDeploymentTarget,
        uiFramework: uiFramework
    )
    writeCodeInFile(filePath: environmentFilePath, codes: env)
}

func bootstrapAppIfNeeded(
    projectName: String,
    organizationName: String,
    minimumDeploymentTarget: String,
    uiFramework: UIFramework
) {
    guard !hasProjectManifests() else {
        return
    }

    createDirectory(path: "Projects/App/Sources/Application")
    createDirectory(path: "Projects/App/Resources")
    createDirectory(path: "Projects/App/Support")
    createDirectory(path: "Projects/App/Tests")

    let project = """
import EnvironmentPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
    name: "\(projectName)",
    organizationName: env.organizationName.isEmpty ? "\(organizationName)" : env.organizationName,
    settings: .settings(configurations: .default),
    targets: [
        .target(
            name: "\(projectName)",
            destinations: env.destinations,
            product: .app,
            bundleId: "\(organizationName).\(projectName)",
            infoPlist: .file(path: "Support/Info.plist"),
            sources: ["Sources/**"],
            resources: ["Resources/**"],
            scripts: generateEnvironmentScripts,
            dependencies: [],
            settings: .settings(configurations: .default, defaultSettings: .recommended)
        ),
        .target(
            name: "\(projectName)Tests",
            destinations: env.destinations,
            product: .unitTests,
            bundleId: "\(organizationName).\(projectName)Tests",
            infoPlist: .default,
            sources: ["Tests/**"],
            dependencies: [
                .target(name: "\(projectName)")
            ]
        )
    ]
)
"""

    let appEntry: String
    let appRootView: String

    switch uiFramework {
    case .swiftUI:
        if !isVersion(minimumDeploymentTarget, greaterThanOrEqualTo: "14.0") {
            fatalError("SwiftUI bootstrap requires a minimum deployment target of iOS 14.0 or newer")
        }

        appEntry = """
import SwiftUI

@main
struct \(projectName)App: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
"""

        appRootView = """
import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("\(projectName)")
                .font(.title)
                .fontWeight(.semibold)
            Text("SwiftUI starter screen")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}
"""
    case .uiKit:
        appEntry = """
import UIKit

@UIApplicationMain
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = MainViewController()
        window?.makeKeyAndVisible()
        return true
    }
}
"""

        appRootView = """
import UIKit

final class MainViewController: UIViewController {
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        titleLabel.text = "\(projectName)"
        titleLabel.font = .preferredFont(forTextStyle: .largeTitle)
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0

        subtitleLabel.text = "UIKit starter screen"
        subtitleLabel.font = .preferredFont(forTextStyle: .body)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0

        let stackView = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        stackView.axis = .vertical
        stackView.alignment = .center
        stackView.spacing = 12
        stackView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(stackView)

        NSLayoutConstraint.activate([
            stackView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stackView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stackView.leadingAnchor.constraint(greaterThanOrEqualTo: view.layoutMarginsGuide.leadingAnchor),
            stackView.trailingAnchor.constraint(lessThanOrEqualTo: view.layoutMarginsGuide.trailingAnchor)
        ])
    }
}
"""
    }

    let launchScreen = """
<?xml version="1.0" encoding="UTF-8" standalone="no"?>
<document type="com.apple.InterfaceBuilder3.CocoaTouch.Storyboard.XIB" version="3.0" toolsVersion="13122.16" targetRuntime="iOS.CocoaTouch" propertyAccessControl="none" useAutolayout="YES" launchScreen="YES" useTraitCollections="YES" useSafeAreas="YES" colorMatched="YES" initialViewController="01J-lp-oVM">
    <dependencies>
        <plugIn identifier="com.apple.InterfaceBuilder.IBCocoaTouchPlugin" version="13104.12"/>
        <capability name="Safe area layout guides" minToolsVersion="9.0"/>
        <capability name="documents saved in the Xcode 8 format" minToolsVersion="8.0"/>
    </dependencies>
    <scenes>
        <scene sceneID="EHf-IW-A2E">
            <objects>
                <viewController id="01J-lp-oVM" sceneMemberID="viewController">
                    <view key="view" contentMode="scaleToFill" id="Ze5-6b-2t3">
                        <rect key="frame" x="0.0" y="0.0" width="375" height="667"/>
                        <autoresizingMask key="autoresizingMask" widthSizable="YES" heightSizable="YES"/>
                        <color key="backgroundColor" systemColor="systemBackgroundColor"/>
                        <viewLayoutGuide key="safeArea" id="6Tk-OE-BBY"/>
                    </view>
                </viewController>
                <placeholder placeholderIdentifier="IBFirstResponder" id="iYj-Kq-Ea1" userLabel="First Responder" sceneMemberID="firstResponder"/>
            </objects>
            <point key="canvasLocation" x="53" y="375"/>
        </scene>
    </scenes>
</document>
"""

    let infoPlist = """
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>$(EXECUTABLE_NAME)</string>
    <key>CFBundleIdentifier</key>
    <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
    <key>UILaunchStoryboardName</key>
    <string>LaunchScreen</string>
</dict>
</plist>
"""

    let testStub = """
// This is for the app tests
"""

    writeCodeInFile(filePath: "Projects/App/Project.swift", codes: project)
    writeCodeInFile(filePath: "Projects/App/Sources/Application/App.swift", codes: appEntry)
    writeCodeInFile(filePath: "Projects/App/Sources/Application/RootView.swift", codes: appRootView)
    writeCodeInFile(filePath: "Projects/App/Resources/LaunchScreen.storyboard", codes: launchScreen)
    writeCodeInFile(filePath: "Projects/App/Support/Info.plist", codes: infoPlist)
    writeCodeInFile(filePath: "Projects/App/Tests/TargetTest.swift", codes: testStub)
    _ = FileManager.default.createFile(atPath: "Projects/App/Tests/.gitkeep", contents: Data(), attributes: nil)
}

print("Enter your project name", terminator: " : ")
guard let projectName = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines),
      !projectName.isEmpty else {
    fatalError("Project name is empty")
}

print("Enter your organization name", terminator: " : ")
guard let organizationName = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines),
      !organizationName.isEmpty else {
    fatalError("Organization name is empty")
}

let minimumDeploymentTarget = prompt("Enter minimum deployment target", default: "16.0")
guard !minimumDeploymentTarget.isEmpty else {
    fatalError("Minimum deployment target is empty")
}

guard minimumDeploymentTarget.split(separator: ".").allSatisfy({ Int($0) != nil }) else {
    fatalError("Minimum deployment target must be a version like 16.0")
}

let normalizedMinimumDeploymentTarget = normalizedDeploymentTarget(minimumDeploymentTarget)

let uiFrameworkInput = prompt("Choose UI framework (SwiftUI/UIKit)", default: "UIKit")
guard let uiFramework = uiFramework(from: uiFrameworkInput) else {
    fatalError("UI framework must be SwiftUI or UIKit")
}

makeEnv(
    projectName: projectName,
    organizationName: organizationName,
    minimumDeploymentTarget: normalizedMinimumDeploymentTarget,
    uiFramework: uiFramework
)
bootstrapAppIfNeeded(
    projectName: projectName,
    organizationName: organizationName,
    minimumDeploymentTarget: normalizedMinimumDeploymentTarget,
    uiFramework: uiFramework
)

print("")
print("✅ ProjectEnvironment is created successfully!")
if hasProjectManifests() {
    print("✅ App project scaffold is ready!")
}
