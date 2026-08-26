import EnvironmentPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
    name: "PhantomTuistModular",
    organizationName: env.organizationName.isEmpty ? "Synaptode" : env.organizationName,
    settings: .settings(configurations: .default),
    targets: [
        .target(
            name: "PhantomTuistModular",
            destinations: env.destinations,
            product: .app,
            bundleId: "Synaptode.PhantomTuistModular",
            infoPlist: .file(path: "Support/Info.plist"),
            sources: ["Sources/**"],
            resources: ["Resources/**"],
            scripts: generateEnvironmentScripts,
            dependencies: [],
            settings: .settings(configurations: .default, defaultSettings: .recommended)
        ),
        .target(
            name: "PhantomTuistModularTests",
            destinations: env.destinations,
            product: .unitTests,
            bundleId: "Synaptode.PhantomTuistModularTests",
            infoPlist: .default,
            sources: ["Tests/**"],
            dependencies: [
                .target(name: "PhantomTuistModular")
            ]
        )
    ]
)