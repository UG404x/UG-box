import Foundation
import Library
import SwiftUI

public enum NavigationPage: Int, CaseIterable, Identifiable {
    public var id: Self {
        self
    }

    case dashboard
    #if os(iOS)
        case profiles
    #endif
    #if !os(tvOS)
        case groups
        case connections
    #endif
    case logs
    case tools
    case settings
}

public extension NavigationPage {
    init?(snapshotValue: String) {
        switch snapshotValue.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "dashboard":
            self = .dashboard
        #if os(iOS)
            case "profiles":
                self = .profiles
        #endif
        case "logs":
            self = .logs
        case "tools":
            self = .tools
        case "settings":
            self = .settings
        #if !os(tvOS)
            case "groups":
                self = .groups
            case "connections":
                self = .connections
        #endif
        default:
            return nil
        }
    }

    #if !os(tvOS)
        static var sidebarDefaultPages: [NavigationPage] {
            #if os(iOS)
                [.profiles, .logs, .tools, .settings]
            #else
                [.logs, .tools, .settings]
            #endif
        }
    #endif

    #if os(iOS)
        static var tabPages: [NavigationPage] {
            [.dashboard, .profiles, .settings]
        }
    #endif

    var label: some View {
        Label(title, systemImage: iconImage)
            .tint(.textColor)
    }

    var title: String {
        switch self {
        case .dashboard:
            return String(localized: "Home")
        #if os(iOS)
            case .profiles:
                return String(localized: "Profiles")
        #endif
        #if !os(tvOS)
            case .groups:
                return String(localized: "Groups")
            case .connections:
                return String(localized: "Connections")
        #endif
        case .logs:
            return String(localized: "Logs")
        case .tools:
            return String(localized: "Tools")
        case .settings:
            return String(localized: "Settings")
        }
    }

    private var iconImage: String {
        switch self {
        case .dashboard:
            return "house.fill"
        #if os(iOS)
            case .profiles:
                return "person.2.fill"
        #endif
        #if !os(tvOS)
            case .groups:
                return "rectangle.3.group.fill"
            case .connections:
                return "list.bullet.rectangle.portrait.fill"
        #endif
        case .logs:
            return "list.bullet.rectangle"
        case .tools:
            return "terminal.fill"
        case .settings:
            return "gear.circle.fill"
        }
    }

    @MainActor
    var contentView: some View {
        Group {
            switch self {
            case .dashboard:
                #if os(iOS)
                    UGHomeView()
                #else
                    DashboardView()
                #endif
            #if os(iOS)
                case .profiles:
                    UGProfilesView()
            #endif
            #if !os(tvOS)
                case .groups:
                    GroupListView()
                case .connections:
                    ConnectionListView()
            #endif
            case .logs:
                LogView()
            case .tools:
                ToolsView()
            case .settings:
                #if os(iOS)
                    UGSettingsView()
                #else
                    SettingView()
                #endif
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        #if os(iOS)
            .background(UGTheme.background)
        #endif
    }

    #if !os(tvOS)
        @MainActor
        func visible(_ profile: ExtensionProfile?) -> Bool {
            switch self {
            case .groups, .connections:
                return profile?.status.isConnectedStrict == true
            default:
                return true
            }
        }
    #endif
}
