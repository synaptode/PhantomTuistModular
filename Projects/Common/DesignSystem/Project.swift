import DependencyPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.module(
    name: ModulePaths.Common.DesignSystem.rawValue,
    targets: [
        .implements(module: .common(.DesignSystem), product: .framework),
        .demo(module: .common(.DesignSystem), dependencies: [
            .common(target: .DesignSystem)
        ])
    ]
)
