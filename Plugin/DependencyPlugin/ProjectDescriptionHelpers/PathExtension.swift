import ProjectDescription

public extension ProjectDescription.Path {
    static func relativeToFeature(_ path: String) -> Self {
        return .relativeToRoot("Projects/Feature/\(path)")
    }
    static func relativeToDomain(_ path: String) -> Self {
        return .relativeToRoot("Projects/Domain/\(path)")
    }
    static func relativeToCore(_ path: String) -> Self {
        return .relativeToRoot("Projects/Core/\(path)")
    }
    static func relativeToShared(_ path: String) -> Self {
        return .relativeToRoot("Projects/Shared/\(path)")
    }
    static func relativeToCommon(_ path: String) -> Self {
        return .relativeToRoot("Projects/Common/\(path)")
    }
    static func relativeToNetworkService(_ path: String) -> Self {
        return .relativeToRoot("Projects/NetworkService/\(path)")
    }
    static func relativeToNavigations(_ path: String) -> Self {
        return .relativeToRoot("Projects/Navigations/\(path)")
    }
    static func relativeToMainAssembly(_ path: String) -> Self {
        return .relativeToRoot("Projects/MainAssembly/\(path)")
    }
}

public extension TargetDependency {
}
