import ConfigurationPlugin
import DependencyPlugin
import EnvironmentPlugin
import ProjectDescription

private extension Target {
    static func configuredTarget(
        from spec: TargetSpec,
        sources: SourceFilesList,
        name: String,
        product: Product
    ) -> Target {
        spec.with {
            $0.sources = sources
        }
        .toTarget(with: name, product: product)
    }

    static func configuredDemoSpec(from spec: TargetSpec) -> TargetSpec {
        spec.with {
            $0.sources = .demoSources
            $0.settings = .settings(
                base: spec.settings?.base ?? [:],
                configurations: .default,
                defaultSettings: spec.settings?.defaultSettings ?? .recommended
            )
            $0.dependencies = spec.dependencies
            $0.infoPlist = spec.infoPlist ?? .extendingDefault(with: [
                "UIMainStoryboardFile": "",
                "UILaunchStoryboardName": "LaunchScreen",
                "ENABLE_TESTS": .boolean(true),
            ])
        }
    }

    static func demoInfoPlist() -> InfoPlist {
        .extendingDefault(with: [
            "UIMainStoryboardFile": "",
            "UILaunchStoryboardName": "LaunchScreen",
            "ENABLE_TESTS": .boolean(true),
        ])
    }
}

// MARK: - Interface
public extension Target {
    static func interface(module: ModulePaths, spec: TargetSpec) -> Target {
        configuredTarget(
            from: spec,
            sources: .interface,
            name: module.targetName(type: .interface),
            product: .framework
        )
    }

    static func interface(module: ModulePaths, dependencies: [TargetDependency] = []) -> Target {
        TargetSpec(sources: .interface, dependencies: dependencies)
            .toTarget(with: module.targetName(type: .interface), product: .framework)
    }
}

// MARK: - Implements
public extension Target {
    static func implements(
        module: ModulePaths,
        product: Product = .staticLibrary,
        spec: TargetSpec
    ) -> Target {
        configuredTarget(
            from: spec,
            sources: .sources,
            name: module.targetName(type: .sources),
            product: product
        )
    }

    static func implements(
        module: ModulePaths,
        product: Product = .staticLibrary,
        dependencies: [TargetDependency] = []
    ) -> Target {
        TargetSpec(sources: .sources, dependencies: dependencies)
            .toTarget(with: module.targetName(type: .sources), product: product)
    }
}

// MARK: - Testing
public extension Target {
    static func testing(module: ModulePaths, spec: TargetSpec) -> Target {
        configuredTarget(
            from: spec,
            sources: .testing,
            name: module.targetName(type: .testing),
            product: .framework
        )
    }

    static func testing(module: ModulePaths, dependencies: [TargetDependency] = []) -> Target {
        TargetSpec(sources: .testing, dependencies: dependencies)
            .toTarget(with: module.targetName(type: .testing), product: .framework)
    }
}

// MARK: - Tests
public extension Target {
    static func tests(module: ModulePaths, spec: TargetSpec) -> Target {
        configuredTarget(
            from: spec,
            sources: .unitTests,
            name: module.targetName(type: .unitTest),
            product: .unitTests
        )
    }

    static func tests(module: ModulePaths, dependencies: [TargetDependency] = []) -> Target {
        TargetSpec(sources: .unitTests, dependencies: dependencies)
            .toTarget(with: module.targetName(type: .unitTest), product: .unitTests)
    }
}

// MARK: - UI Tests
public extension Target {
    static func uiTests(module: ModulePaths, spec: TargetSpec) -> Target {
        configuredTarget(
            from: spec,
            sources: .uiTests,
            name: module.targetName(type: .uiTest),
            product: .uiTests
        )
    }

    static func uiTests(module: ModulePaths, dependencies: [TargetDependency] = []) -> Target {
        TargetSpec(sources: .uiTests, dependencies: dependencies)
            .toTarget(with: module.targetName(type: .uiTest), product: .uiTests)
    }
}

// MARK: - Demo
public extension Target {
    static func demo(module: ModulePaths, spec: TargetSpec) -> Target {
        configuredDemoSpec(from: spec)
        .toTarget(with: module.targetName(type: .demo), product: .app)
    }

    static func demo(module: ModulePaths, dependencies: [TargetDependency] = []) -> Target {
        TargetSpec(
            infoPlist: demoInfoPlist(),
            sources: .demoSources,
            dependencies: dependencies
        )
        .toTarget(with: module.targetName(type: .demo), product: .app)
    }
}
