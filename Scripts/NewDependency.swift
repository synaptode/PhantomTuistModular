#!/usr/bin/swift
import Foundation

func handleSIGINT(_ signal: Int32) {
    exit(0)
}

signal(SIGINT, handleSIGINT)

let currentPath = "./"

func updateFileContent(
    filePath: String,
    finding findingString: String,
    inserting insertString: String
) {
    let fileURL = URL(fileURLWithPath: filePath)
    guard let readHandle = try? FileHandle(forReadingFrom: fileURL) else {
        fatalError("❌ Failed to find \(filePath)")
    }
    guard let readData = try? readHandle.readToEnd() else {
        fatalError("❌ Failed to find \(filePath)")
    }
    try? readHandle.close()

    guard var fileString = String(data: readData, encoding: .utf8) else { fatalError() }
    let insertionIndex = fileString.range(of: findingString)?.upperBound ?? fileString.endIndex
    fileString.insert(contentsOf: insertString, at: insertionIndex)

    guard let writeHandle = try? FileHandle(forWritingTo: fileURL) else {
        fatalError("❌ Failed to find \(filePath)")
    }
    writeHandle.seek(toFileOffset: 0)
    try? writeHandle.write(contentsOf: Data(fileString.utf8))
    try? writeHandle.close()
}

func registerDependenciesSwift(url: String, version: String) {
    let filePath = currentPath + "Package.swift"
    let packageLine = ".package(url: \"\(url)\", from: \"\(version)\"),"
    guard let fileString = try? String(contentsOfFile: filePath, encoding: .utf8),
          !fileString.contains(packageLine) else {
        return
    }
    updateFileContent(
        filePath: filePath,
        finding: "    dependencies: [\n",
        inserting: "        \(packageLine)\n"
    )
}

func registerDependencySPM(name: String, package: String) {
    let filePath = currentPath + "Plugin/DependencyPlugin/ProjectDescriptionHelpers/Dependency+SPM.swift"
    let dependencyLine = "static let \(name) = TargetDependency.external(name: \"\(package)\")"
    guard let fileString = try? String(contentsOfFile: filePath, encoding: .utf8),
          !fileString.contains(dependencyLine) else {
        return
    }
    updateFileContent(
        filePath: filePath,
        finding: "public extension TargetDependency.SPM {\n",
        inserting: "    \(dependencyLine)\n"
    )
}

func registerDependency(name: String, package: String, url: String, version: String) {
    registerDependenciesSwift(url: url, version: version)
    registerDependencySPM(name: name, package: package)
}

print("Enter dependency name", terminator: " : ")
guard let dependencyName = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines), !dependencyName.isEmpty else {
    fatalError("Dependency name is empty")
}

print("Enter package name", terminator: " : ")
guard let packageName = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines), !packageName.isEmpty else {
    fatalError("Package name is empty")
}

print("Enter dependency github URL", terminator: " : ")
guard let dependencyURL = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines), !dependencyURL.isEmpty else {
    fatalError("Dependency URL is empty")
}

print("Enter dependency version", terminator: " : ")
guard let dependencyVersion = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines), !dependencyVersion.isEmpty else {
    fatalError("Dependency version is empty")
}

registerDependency(name: dependencyName, package: packageName, url: dependencyURL, version: dependencyVersion)

print("")
print("✅ New Dependency is registered successfully!")
