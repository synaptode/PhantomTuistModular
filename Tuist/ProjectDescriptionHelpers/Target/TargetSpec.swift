import ConfigurationPlugin
import EnvironmentPlugin
import ProjectDescription

public struct TargetSpec: Configurable {
    public var destinations: Destinations
    public var product: Product
    public var bundleId: String?
    public var deploymentTargets: DeploymentTargets?
    public var infoPlist: InfoPlist?
    public var sources: SourceFilesList?
    public var resources: ResourceFileElements?
    public var scripts: [TargetScript]
    public var dependencies: [TargetDependency]
    public var settings: Settings?

    public init(
        destinations: Destinations = env.destinations,
        product: Product = .staticLibrary,
        bundleId: String? = nil,
        deploymentTargets: DeploymentTargets? = .iOS(normalizedDeploymentTarget(env.minimumDeploymentTarget)),
        infoPlist: InfoPlist = .default,
        sources: SourceFilesList? = .sources,
        resources: ResourceFileElements? = nil,
        scripts: [TargetScript] = generateEnvironmentScripts,
        dependencies: [TargetDependency] = [],
        settings: Settings? = nil
    ) {
        self.destinations = destinations
        self.product = product
        self.bundleId = bundleId
        self.deploymentTargets = deploymentTargets
        self.infoPlist = infoPlist
        self.sources = sources
        self.resources = resources
        self.scripts = scripts
        self.dependencies = dependencies
        self.settings = settings
    }

    func toTarget(with name: String, product: Product? = nil) -> Target {
        Target.target(
            name: name,
            destinations: destinations,
            product: product ?? self.product,
            bundleId: bundleId ?? "\(env.organizationName).\(name)",
            deploymentTargets: deploymentTargets,
            infoPlist: infoPlist,
            sources: sources,
            resources: resources,
            scripts: scripts,
            dependencies: dependencies,
            settings: settings ?? .settings(
                base: env.baseSetting
                    .merging((product ?? self.product) == .framework ? .allLoadLDFlags : .ldFlags)
                    .merging([
                        // Tuist 4.118 emits cross-project static-library paths as framework paths.
                        // Swift also needs those directories as import search paths on Xcode 26.
                        "SWIFT_INCLUDE_PATHS": "$(inherited) $(FRAMEWORK_SEARCH_PATHS)"
                    ]),
                configurations: .default,
                defaultSettings: .recommended
            ),
        )
    }
}

public func normalizedDeploymentTarget(_ value: String) -> String {
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    let components = trimmed.split(separator: ".", omittingEmptySubsequences: false)

    if components.count == 1, Int(components[0]) != nil {
        return "\(trimmed).0"
    }

    return trimmed
}