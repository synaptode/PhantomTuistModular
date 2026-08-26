#!/usr/bin/swift
import Foundation

let codeSignFilePath = "Tuist/ProjectDescriptionHelpers/SettingsDictionary/CodeSign.swift"

func writeContentInFile(path: String, content: String) {
    let fileURL = URL(fileURLWithPath: path)
    let data = Data(content.utf8)
    try? data.write(to: fileURL)
}

func handleSIGINT(_ signal: Int32) -> Void {
    exit(0)
}

signal(SIGINT, handleSIGINT)

print("Enter your Apple Developer ID Code Signing Identity: ", terminator: "")
guard let codeSigningIdentity = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines),
      !codeSigningIdentity.isEmpty else {
    fatalError("Code signing identity is empty")
}

let codeSignContent = """
import ProjectDescription

public extension SettingsDictionary {
    static let codeSign = SettingsDictionary()
        .codeSignIdentityAppleDevelopment()
        .automaticCodeSigning(devTeam: "\(codeSigningIdentity)")
}

"""

writeContentInFile(path: codeSignFilePath, content: codeSignContent)

print("✅ Code Sign extension generated successfully!")

