import Foundation

// swiftlint: disable all
public enum ModulePaths {
    case feature(Feature)
    case domain(Domain)
    case core(Core)
    case shared(Shared)
    case common(Common)
    case networkService(NetworkService)
    case navigations(Navigations)
    case mainAssembly(MainAssembly)
}

extension ModulePaths: MicroTargetPathConvertable {
    public func targetName(type: MicroTargetType) -> String {
        switch self {
        case let .feature(module as any MicroTargetPathConvertable),
            let .domain(module as any MicroTargetPathConvertable),
            let .core(module as any MicroTargetPathConvertable),
            let .shared(module as any MicroTargetPathConvertable),
            let .common(module as any MicroTargetPathConvertable),
            let .networkService(module as any MicroTargetPathConvertable),
            let .navigations(module as any MicroTargetPathConvertable),
            let .mainAssembly(module as any MicroTargetPathConvertable):
            return module.targetName(type: type)
        }
    }
}

public extension ModulePaths {
    enum Feature: String, MicroTargetPathConvertable {
        case BaseFeature
    }
}

public extension ModulePaths {
    enum Domain: String, MicroTargetPathConvertable {
        case BaseDomain
    }
}

public extension ModulePaths {
    enum Core: String, MicroTargetPathConvertable {
        case CoreKit
    }
}

public extension ModulePaths {
    enum Shared: String, MicroTargetPathConvertable {
        case GlobalThirdPartyLibrary
    }
}

public extension ModulePaths {
    enum Common: String, MicroTargetPathConvertable {
        case DesignSystem
    }
}

public extension ModulePaths {
    enum NetworkService: String, MicroTargetPathConvertable {
        case NetworkService
    }
}

public extension ModulePaths {
    enum Navigations: String, MicroTargetPathConvertable {
        case BaseNavigations
    }
}

public extension ModulePaths {
    enum MainAssembly: String, MicroTargetPathConvertable {
        case BaseMainAssembly
    }
}

public enum MicroTargetType: String {
    case interface = "Interface"
    case sources = ""
    case testing = "Testing"
    case unitTest = "Tests"
    case uiTest = "UITests"
    case demo = "Demo"
}

public protocol MicroTargetPathConvertable {
    func targetName(type: MicroTargetType) -> String
}

public extension MicroTargetPathConvertable where Self: RawRepresentable {
    func targetName(type: MicroTargetType) -> String {
        "\(self.rawValue)\(type.rawValue)"
    }
}
