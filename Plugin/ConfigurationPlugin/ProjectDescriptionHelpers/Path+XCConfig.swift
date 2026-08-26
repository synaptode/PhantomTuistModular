import ProjectDescription

public extension ProjectDescription.Path {
    static var shared: Self {
        return .relativeToRoot("XCConfig/Shared.xcconfig")
    }
}
