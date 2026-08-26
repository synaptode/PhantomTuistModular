import ProjectDescription

public extension ConfigurationName {
    static var dev: ConfigurationName { configuration("DEV") }
    static var stage: ConfigurationName { configuration("STAGE") }
    static var prod: ConfigurationName { configuration("PROD") }
}

public extension Array where Element == Configuration {
    static let `default`: [Configuration] = [
        .debug(name: .dev, xcconfig: .shared),
        .debug(name: .stage, xcconfig: .shared),
        .release(name: .prod, xcconfig: .shared),
    ]
}
