import DependencyPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.module(
    name: ModulePaths.Core.NetworkService.rawValue,
    targets: [
        .implements(module: .core(.NetworkService))
    ]
)
