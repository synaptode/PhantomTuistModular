#!/usr/bin/swift
import Foundation

func handleSIGINT(_ signal: Int32) {
    exit(0)
}

signal(SIGINT, handleSIGINT)

enum LayerType: String {
    case feature = "Feature"
    case domain = "Domain"
    case core = "Core"
    case shared = "Shared"
    case common = "Common"
    case networkService = "NetworkService"
    case navigations = "Navigations"
    case mainAssembly = "MainAssembly"
}

enum MicroTargetType: String {
    case interface = "Interface"
    case sources = ""
    case testing = "Testing"
    case unitTest = "Tests"
    case uiTest = "UITests"
}

struct ModuleInfo {
    let moduleName: String
    let hasInterface: Bool
    let hasTesting: Bool
    let hasUnitTests: Bool
    let hasUITests: Bool
}

let fileManager = FileManager.default
let currentPath = "./"
let bash = Bash()

func moduleProjectPath(for moduleName: String) -> String {
    "Projects/\(layer.rawValue)/\(moduleName)"
}

func moduleXCConfigPath(for moduleName: String) -> String {
    "XCConfig/\(moduleName)"
}

func modulePathsFilePath() -> String {
    currentPath + "Plugin/DependencyPlugin/ProjectDescriptionHelpers/ModulePaths.swift"
}

func moduleCaseLine(for moduleName: String) -> String {
    "        case \(moduleName)\n"
}

func modulePathsSectionHeader() -> String {
    "public extension ModulePaths {\n    enum \(layer.rawValue): String, MicroTargetPathConvertable {\n"
}

func layerDependencyName() -> String {
    let rawValue = layer.rawValue
    guard let firstCharacter = rawValue.first else {
        return rawValue
    }

    return firstCharacter.lowercased() + rawValue.dropFirst()
}

func moduleAlreadyExists(moduleName: String) -> Bool {
    if fileManager.fileExists(atPath: moduleProjectPath(for: moduleName)) {
        return true
    }

    if fileManager.fileExists(atPath: moduleXCConfigPath(for: moduleName)) {
        return true
    }

    guard let modulePathsContent = try? String(contentsOfFile: modulePathsFilePath(), encoding: .utf8) else {
        return false
    }

    guard let sectionStart = modulePathsContent.range(of: modulePathsSectionHeader()) else {
        return false
    }

    let sectionEnd = modulePathsContent[sectionStart.upperBound...].range(of: "\npublic extension ModulePaths {\n")?.lowerBound
        ?? modulePathsContent.endIndex
    let sectionContent = modulePathsContent[sectionStart.upperBound..<sectionEnd]
    return sectionContent.contains(moduleCaseLine(for: moduleName))
}

func failIfModuleAlreadyExists(moduleName: String) {
    if moduleAlreadyExists(moduleName: moduleName) {
        print("")
        print("Module \(moduleName) already exists.")
        print("Overwrite it? (y\\n, default = n)", terminator: " : ")
        let shouldOverwrite = readLine()?.lowercased() == "y"

        if !shouldOverwrite {
            exit(0)
        }

        removeExistingModuleArtifacts(moduleName: moduleName)
    }
}

func removeExistingModuleArtifacts(moduleName: String) {
    removeItemIfExists(path: moduleProjectPath(for: moduleName))
    removeItemIfExists(path: moduleXCConfigPath(for: moduleName))
    removeModulePathEntry(moduleName: moduleName)
}

func registerModuleDependency() {
    registerModulePaths()
    makeProjectDirectory()
    registerXCConfig()

    let layerPrefix = layerDependencyName()
    let moduleEnum = ".\(layerPrefix)(.\(moduleName))"
    let baseTestDependency = targetDependency(moduleName)
    let testTargetDependencies = hasTesting ?
        [baseTestDependency, targetDependency("\(moduleName)Testing")] :
        [baseTestDependency]
    var targetLines: [String] = []
    if hasInterface {
        makeScaffold(target: .interface)
        targetLines.append(".interface(module: \(moduleEnum))")
    }
    var implementsLine = ".implements(module: \(moduleEnum)"
    if hasInterface {
        implementsLine += ", dependencies: [\n\(tab(3)).\(layerPrefix)(target: .\(moduleName), type: .interface)\n\(tab(2))])"
    } else {
        implementsLine += ")"
    }
    targetLines.append(implementsLine)
    if hasTesting {
        makeScaffold(target: .testing)
        let testingDependency = hasInterface ?
            ".\(layerPrefix)(target: .\(moduleName), type: .interface)" :
            ".\(layerPrefix)(target: .\(moduleName))"
        targetLines.append(".testing(module: \(moduleEnum), dependencies: [\n\(tab(3))\(testingDependency)\n\(tab(2))])")
    }
    if hasUnitTests {
        makeScaffold(target: .unitTest)
        targetLines.append(".tests(module: \(moduleEnum), dependencies: [\n\(tab(3))\(testTargetDependencies.joined(separator: ",\n\(tab(3))"))\n\(tab(2))])")
    }
    if hasUITests {
        makeScaffold(target: .uiTest)
        targetLines.append(".uiTests(module: \(moduleEnum), dependencies: [\n\(tab(3))\(testTargetDependencies.joined(separator: ",\n\(tab(3))"))\n\(tab(2))])")
    }
    let targetString = "[\n\(tab(2))" + targetLines.joined(separator: ",\n\(tab(2))") + "\n\(tab(1))]"
    makeProjectSwift(targetString: targetString)
    makeSourceScaffold()
}

func tab(_ count: Int) -> String {
    String(repeating: "    ", count: count)
}

func targetDependency(_ name: String) -> String {
    ".target(name: \"\(name)\")"
}

func registerModulePaths() {
    guard (try? String(contentsOfFile: modulePathsFilePath(), encoding: .utf8)) != nil else {
        fatalError("❌ Failed to read ModulePaths.swift")
    }

    guard !moduleAlreadyExists(moduleName: moduleName) else {
        print("Module \(moduleName) is already registered in ModulePaths.swift")
        exit(1)
    }

    updateFileContent(
        filePath: modulePathsFilePath(),
        finding: "enum \(layer.rawValue): String, MicroTargetPathConvertable {\n",
        inserting: "        case \(moduleName)\n"
    )
    print("Register \(moduleName) to ModulePaths.swift")
}

func removeModulePathEntry(moduleName: String) {
    guard let modulePathsContent = try? String(contentsOfFile: modulePathsFilePath(), encoding: .utf8) else {
        fatalError("❌ Failed to read ModulePaths.swift")
    }

    guard let sectionStart = modulePathsContent.range(of: modulePathsSectionHeader()) else {
        return
    }

    let sectionEnd = modulePathsContent[sectionStart.upperBound...].range(of: "\npublic extension ModulePaths {\n")?.lowerBound
        ?? modulePathsContent.endIndex
    let sectionRange = sectionStart.upperBound..<sectionEnd
    var sectionContent = String(modulePathsContent[sectionRange])

    guard let lineRange = sectionContent.range(of: moduleCaseLine(for: moduleName)) else {
        return
    }

    sectionContent.removeSubrange(lineRange)
    let updatedContent = String(modulePathsContent[..<sectionRange.lowerBound]) + sectionContent + String(modulePathsContent[sectionRange.upperBound...])
    writeContentInFile(path: modulePathsFilePath(), content: updatedContent)
}

func removeItemIfExists(path: String) {
    if fileManager.fileExists(atPath: path) {
        do {
            try fileManager.removeItem(atPath: path)
        } catch {
            fatalError("❌ failed to remove existing item: \(path)")
        }
    }
}

func registerXCConfig() {
    makeDirectory(path: moduleXCConfigPath(for: moduleName))
    let xcconfigContent = "#include \"../Shared.xcconfig\""
    for configuration in ["DEV", "STAGE", "PROD"] {
        writeContentInFile(
            path: "\(moduleXCConfigPath(for: moduleName))/\(configuration).xcconfig",
            content: xcconfigContent
        )
    }
}

func makeDirectory(path: String) {
    do {
        try fileManager.createDirectory(atPath: path, withIntermediateDirectories: true, attributes: nil)
    } catch {
        fatalError("❌ failed to create directory: \(path)")
    }
}

func makeProjectSwift(targetString: String) {
    let projectSwift = """
import DependencyPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.module(
    name: ModulePaths.\(layer.rawValue).\(moduleName).rawValue,
    targets: \(targetString)
)

"""
    writeContentInFile(
        path: "\(moduleProjectPath(for: moduleName))/Project.swift",
        content: projectSwift
    )
}

func makeProjectDirectory() {
    makeDirectory(path: moduleProjectPath(for: moduleName))
}

func makeSourceScaffold() {
    _ = try? bash.run(
        commandName: "tuist",
        arguments: ["scaffold", "Sources", "--name", "\(moduleName)", "--layer", "\(layer.rawValue)"]
    )
}

func makeScaffold(target: MicroTargetType) {
    _ = try? bash.run(
        commandName: "tuist",
        arguments: ["scaffold", "\(target.rawValue)", "--name", "\(moduleName)", "--layer", "\(layer.rawValue)"]
    )
}

func writeContentInFile(path: String, content: String) {
    let fileURL = URL(fileURLWithPath: path)
    let data = Data(content.utf8)
    try? data.write(to: fileURL)
}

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
    fileString.insert(contentsOf: insertString, at: fileString.range(of: findingString)?.upperBound ?? fileString.endIndex)

    guard let writeHandle = try? FileHandle(forWritingTo: fileURL) else {
        fatalError("❌ Failed to find \(filePath)")
    }
    writeHandle.seek(toFileOffset: 0)
    try? writeHandle.write(contentsOf: Data(fileString.utf8))
    try? writeHandle.close()
}

func makeModuleInfo() -> ModuleInfo {
    print("Enter module name", terminator: " : ")
    let moduleInput = readLine()
    guard let moduleNameUnwrapping = moduleInput, !moduleNameUnwrapping.isEmpty else {
        print("Module name is empty")
        exit(1)
    }
    let moduleName = moduleNameUnwrapping
    print("Module name: \(moduleName)\n")

    failIfModuleAlreadyExists(moduleName: moduleName)

    print("This module has a 'Interface' Target? (y\\n, default = n)", terminator: " : ")
    let hasInterface = readLine()?.lowercased() == "y"

    print("This module has a 'Testing' Target? (y\\n, default = n)", terminator: " : ")
    let hasTesting = readLine()?.lowercased() == "y"

    print("This module has a 'UnitTests' Target? (y\\n, default = n)", terminator: " : ")
    let hasUnitTests = readLine()?.lowercased() == "y"

    print("This module has a 'UITests' Target? (y\\n, default = n)", terminator: " : ")
    let hasUITests = readLine()?.lowercased() == "y"

    return ModuleInfo(
        moduleName: moduleName,
        hasInterface: hasInterface,
        hasTesting: hasTesting,
        hasUnitTests: hasUnitTests,
        hasUITests: hasUITests
    )
}

func checkModuleInfo() -> Bool {
    print("")
    print("------------------------------------------------------------------------------------------------------------------------")
    print("Is this the correct module information you are generating? (y\\n, default = y)")
    print("Layer: \(layer.rawValue)")
    print("Module name: \(moduleName)")
    print("interface: \(hasInterface), testing: \(hasTesting), unitTests: \(hasUnitTests), uiTests: \(hasUITests)")
    print("------------------------------------------------------------------------------------------------------------------------")
    
    guard var checkInput = readLine() else {
        exit(1)
    }
    
    if checkInput.isEmpty {
        checkInput = "y"
    }
    
    let isCorrect = checkInput.lowercased() == "y"
    return !isCorrect
}

// MARK: - Starting point

print("Enter layer name\n(Feature | Domain | Core | Shared | Common | NetworkService | Navigations | MainAssembly)", terminator: " : ")
let layerInput = readLine()
guard
    let layerInput,
    !layerInput.isEmpty,
    let layerUnwrapping = LayerType(rawValue: layerInput)
else {
    print("Layer is empty or invalid")
    exit(1)
}
let layer = layerUnwrapping
print("Layer: \(layer.rawValue)\n")

var moduleName: String = ""
var hasInterface: Bool = false
var hasTesting: Bool = false
var hasUnitTests: Bool = false
var hasUITests: Bool = false

repeat {
    let moduleInfo = makeModuleInfo()
    moduleName = moduleInfo.moduleName
    hasInterface = moduleInfo.hasInterface
    hasTesting = moduleInfo.hasTesting
    hasUnitTests = moduleInfo.hasUnitTests
    hasUITests = moduleInfo.hasUITests
}
while checkModuleInfo()

registerModuleDependency()

print("✅ Module is created successfully!")

// MARK: - Bash
protocol CommandExecuting {
    func run(commandName: String, arguments: [String]) throws -> String
}

enum BashError: Error {
    case commandNotFound(name: String)
}

struct Bash: CommandExecuting {
    func run(commandName: String, arguments: [String] = []) throws -> String {
        return try run(resolve(commandName), with: arguments)
    }

    private func resolve(_ command: String) throws -> String {
        guard var bashCommand = try? run("/bin/bash", with: ["-l", "-c", "which \(command)"]) else {
            throw BashError.commandNotFound(name: command)
        }
        bashCommand = bashCommand.trimmingCharacters(in: NSCharacterSet.whitespacesAndNewlines)
        return bashCommand
    }

    private func run(_ command: String, with arguments: [String] = []) throws -> String {
        let process = Process()
        process.launchPath = command
        process.arguments = arguments
        let outputPipe = Pipe()
        process.standardOutput = outputPipe
        process.launch()
        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        let output = String(decoding: outputData, as: UTF8.self)
        return output
    }
}
