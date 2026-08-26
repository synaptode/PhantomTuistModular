import ConfigurationPlugin
import EnvironmentPlugin
import ProjectDescription

public extension Project {
    static func module(
        name: String,
        settings: Settings = .settings(configurations: .default),
        targets: [Target]
    ) -> Project {
        let hasTests = targets.contains { $0.name == "\(name)Tests" }
        let hasDemo = targets.contains { $0.product == .app }
        let schemes: [Scheme]
        if hasDemo {
            schemes = hasTests ?
                [.makeScheme(target: .dev, name: name), .makeDemoScheme(target: .dev, name: name)] :
                [.makeSchemeWithoutTests(target: .dev, name: name), .makeDemoSchemeWithoutTests(target: .dev, name: name)]
        } else {
            schemes = hasTests ?
                [.makeScheme(target: .dev, name: name)] :
                [.makeSchemeWithoutTests(target: .dev, name: name)]
        }

        return Project(
            name: name,
            organizationName: env.organizationName,
            settings: settings,
            targets: targets,
            schemes: schemes
        )
    }
}
