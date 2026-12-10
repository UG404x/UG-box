#if os(iOS)
    import Library
    import Perception
    import SwiftUI

    /// UG Box settings — red toggles, about card.
    @MainActor
    public struct UGSettingsView: View {
        @EnvironmentModel private var environments: ExtensionEnvironments
        @State private var isLoading = true
        @State private var alert: AlertState?
        @State private var autoConnect = false
        @State private var killSwitch = false
        @State private var allowLAN = false
        @State private var showLogs = true

        public init() {}

        public var body: some View {
            WithPerceptionTracking {
                Group {
                    if isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .task {
                                await loadSettings()
                            }
                    } else {
                        settingsContent
                    }
                }
                .background(UGTheme.background)
                .navigationBarTitleDisplayMode(.inline)
                .alert($alert)
            }
        }

        private func loadSettings() async {
            autoConnect = await SharedPreferences.onDemandEnabled.get()
            killSwitch = await SharedPreferences.alwaysOn.get()
            allowLAN = !(await SharedPreferences.excludeLocalNetworks.get())
            showLogs = (await SharedPreferences.maxLogLines.get()) > 0
            isLoading = false
        }

        private var settingsContent: some View {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 0) {
                        settingToggleRow(icon: "bolt.fill", title: "Auto-connect", subtitle: "Connect automatically", value: $autoConnect) { newValue in
                            Task { await applyAutoConnect(newValue) }
                        }
                        Divider().background(UGTheme.border)
                        settingToggleRow(icon: "shield.fill", title: "Kill switch", subtitle: "Always keep VPN on", value: $killSwitch) { newValue in
                            Task { await applyKillSwitch(newValue) }
                        }
                        Divider().background(UGTheme.border)
                        settingToggleRow(icon: "wifi", title: "Allow LAN", subtitle: "Let local devices bypass VPN", value: $allowLAN) { newValue in
                            Task { await applyAllowLAN(newValue) }
                        }
                        Divider().background(UGTheme.border)
                        settingToggleRow(icon: "list.bullet.rectangle", title: "Show logs", subtitle: "Keep and show connection logs", value: $showLogs) { newValue in
                            Task { await applyShowLogs(newValue) }
                        }
                    }
                    .ugCard()

                    VStack(alignment: .leading, spacing: 12) {
                        Text("ABOUT")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(UGTheme.muted)
                        aboutRow(label: "Version", value: "UG Box 1.0")
                        aboutRow(label: "Core", value: "sing-box")
                        aboutRow(label: "By", value: "UG 404")
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .ugCard()

                    VStack(spacing: 0) {
                        if showLogs {
                            NavigationLink {
                                LogView()
                            } label: {
                                moreRow(icon: "list.bullet.rectangle", title: "Logs")
                            }
                            .buttonStyle(.plain)
                            Divider().background(UGTheme.border)
                        }
                        NavigationLink {
                            ToolsView()
                        } label: {
                            moreRow(icon: "terminal.fill", title: "Tools")
                        }
                        .buttonStyle(.plain)
                    }
                    .ugCard()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        }

        private func settingToggleRow(icon: String, title: String, subtitle: String, value: Binding<Bool>, onChange: @escaping (Bool) -> Void) -> some View {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(UGTheme.accent)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(UGTheme.text)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(UGTheme.muted)
                }
                Spacer()
                Toggle("", isOn: value)
                    .labelsHidden()
                    .tint(UGTheme.accent)
                    .onChangeCompat(of: value.wrappedValue) { newValue in
                        onChange(newValue)
                    }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }

        private func aboutRow(label: String, value: String) -> some View {
            HStack {
                Text(label)
                    .font(.system(size: 15))
                    .foregroundStyle(UGTheme.muted)
                Spacer()
                Text(value)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(UGTheme.text)
            }
        }

        private func moreRow(icon: String, title: String) -> some View {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(UGTheme.accent)
                    .frame(width: 28)
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(UGTheme.text)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(UGTheme.muted)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }

        private func applyAutoConnect(_ enabled: Bool) async {
            await SharedPreferences.onDemandEnabled.set(enabled)
            await applyOnDemand()
        }

        private func applyKillSwitch(_ enabled: Bool) async {
            await SharedPreferences.alwaysOn.set(enabled)
            await applyOnDemand()
        }

        private func applyOnDemand() async {
            guard let profile = environments.extensionProfile else { return }
            do {
                let autoConnect = await SharedPreferences.onDemandEnabled.get()
                let killSwitch = await SharedPreferences.alwaysOn.get()
                try await profile.updateOnDemand(enabled: autoConnect || killSwitch, useDefaultRules: killSwitch)
            } catch {
                alert = AlertState(action: "update on-demand", error: error)
            }
        }

        private func applyAllowLAN(_ allowed: Bool) async {
            await SharedPreferences.excludeLocalNetworks.set(!allowed)
            guard let profile = environments.extensionProfile else { return }
            do {
                try await profile.updateProtocolConfiguration()
            } catch {
                alert = AlertState(action: "update protocol", error: error)
            }
        }

        private func applyShowLogs(_ shown: Bool) async {
            await SharedPreferences.maxLogLines.set(shown ? 300 : 0)
        }
    }
#endif
