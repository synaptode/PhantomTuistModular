#!/usr/bin/swift
import Foundation

let environmentFilePath = "Plugin/EnvironmentPlugin/ProjectDescriptionHelpers/ProjectEnvironment.swift"

func handleSIGINT(_ signal: Int32) {
    exit(0)
}

signal(SIGINT, handleSIGINT)

func writeCodeInFile(filePath: String, codes: String) {
    let fileURL = URL(fileURLWithPath: filePath)
    guard let writeHandle = try? FileHandle(forWritingTo: fileURL) else {
        fatalError("Failed to find \(filePath)")
    }
    writeHandle.seek(toFileOffset: 0)
    try? writeHandle.write(contentsOf: Data(codes.utf8))
    try? writeHandle.close()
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

print("")
print("✅ ProjectEnvironment is created successfully!")
