#!/usr/bin/swift
import Foundation

let environmentFilePath = "Plugin/EnvironmentPlugin/ProjectDescriptionHelpers/ProjectEnvironment.swift"
let appProjectPath = "Projects/App/Project.swift"

func handleSIGINT(_ signal: Int32) {
    exit(0)
}

signal(SIGINT, handleSIGINT)

func writeCodeInFile(filePath: String, codes: String) {
    let fileURL = URL(fileURLWithPath: filePath)
    do {
        try Data(codes.utf8).write(to: fileURL, options: .atomic)
    } catch {
        fatalError("Failed to write \(filePath)")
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

func hasProjectManifests() -> Bool {
    let enumerator = FileManager.default.enumerator(atPath: "Projects")

    while let item = enumerator?.nextObject() as? String {
        if item.hasSuffix("/Project.swift") || item == "Project.swift" {
            return true
        }
    }

    return false
}

func envString(projectName: String, organizationName: String) -> String {
    return """
import Foundation
import ProjectDescription

public struct ProjectEnvironment {
    public let name: String
    public let organizationName: String
    public let destinations: Destinations
    public let deploymentTargets: DeploymentTargets
    public let baseSetting: SettingsDictionary
}

public let env = ProjectEnvironment(
    name: "\(projectName)",
    organizationName: "\(organizationName)",
    destinations: [.iPhone, .iPad],
    deploymentTargets: .iOS("16.0"),
    baseSetting: [:]
)
"""
}

func makeEnv(projectName: String, organizationName: String) {
    let env = envString(projectName: projectName, organizationName: organizationName)
    writeCodeInFile(filePath: environmentFilePath, codes: env)
}

func bootstrapAppIfNeeded(projectName: String, organizationName: String) {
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

    let appDelegate = """
import UIKit

@UIApplicationMain
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = UIViewController()
        window?.makeKeyAndVisible()
        return true
    }
}
"""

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
    writeCodeInFile(filePath: "Projects/App/Sources/Application/AppDelegate.swift", codes: appDelegate)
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

makeEnv(projectName: projectName, organizationName: organizationName)
bootstrapAppIfNeeded(projectName: projectName, organizationName: organizationName)

print("")
print("✅ ProjectEnvironment is created successfully!")
if hasProjectManifests() {
    print("✅ App project scaffold is ready!")
}
