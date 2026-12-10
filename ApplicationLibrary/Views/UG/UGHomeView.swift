#if os(iOS)
    import Libbox
    import Library
    import Perception
    import SwiftUI

    /// UG Box home screen — big power button, live stats, current profile.
    @MainActor
    public struct UGHomeView: View {
        @EnvironmentModel private var environments: ExtensionEnvironments
        @EnvironmentModel private var commandClient: CommandClient
        @State private var coordinator = DashboardViewModel()
        @State private var alert: AlertState?
        @State private var isSwitching = false
        @State private var now = Date()

        private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

        public init() {}

        public var body: some View {
            WithPerceptionTracking {
                Group {
                    if environments.extensionProfileLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if environments.extensionProfile == nil {
                        installView
                    } else {
                        homeContent
                    }
                }
                .background(UGTheme.background)
                .navigationBarTitleDisplayMode(.inline)
                .onAppear {
                    coordinator.setEnvironments(environments)
                    Task { await coordinator.reload() }
                    environments.connect()
                }
                .onReceive(timer) { _ in
                    now = Date()
                }
                .alert($alert)
            }
        }

        // MARK: - Install VPN profile

        private var installView: some View {
            VStack(spacing: 16) {
                HStack(spacing: 0) {
                    Text("UG")
                        .font(.system(size: 28, weight: .black))
                        .foregroundStyle(UGTheme.text)
                    Text(" BOX")
                        .font(.system(size: 28, weight: .black))
                        .foregroundStyle(UGTheme.accent)
                }
                Text("Install the VPN profile to get started.")
                    .font(.system(size: 15))
                    .foregroundStyle(UGTheme.muted)
                    .multilineTextAlignment(.center)
                InstallProfileButton {
                    await environments.reload()
                }
                .tint(UGTheme.accent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(20)
        }

        // MARK: - Home content

        private var homeContent: some View {
            ScrollView {
                VStack(spacing: 20) {
                    headerView
                    powerButtonView
                    uptimeView
                    statsRow
                    profileCardView
                    footerView
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        }

        private var headerView: some View {
            HStack(alignment: .center) {
                HStack(spacing: 0) {
                    Text("UG")
                        .font(.system(size: 28, weight: .black))
                        .foregroundStyle(UGTheme.text)
                    Text(" BOX")
                        .font(.system(size: 28, weight: .black))
                        .foregroundStyle(UGTheme.accent)
                }
                Spacer()
                statusPill
            }
        }

        private var statusPill: some View {
            let connected = isConnected
            let connecting = environments.extensionProfile?.status == .connecting
                || environments.extensionProfile?.status == .reasserting
            return HStack(spacing: 6) {
                Circle()
                    .fill(connected ? UGTheme.accent : UGTheme.muted)
                    .frame(width: 8, height: 8)
                Text(connected ? "CONNECTED" : (connecting ? "CONNECTING" : "OFFLINE"))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(connected ? UGTheme.accent : UGTheme.muted)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(UGTheme.card))
            .overlay(Capsule().stroke(UGTheme.border, lineWidth: 1))
        }

        private var isConnected: Bool {
            environments.extensionProfile?.status.isConnectedStrict ?? false
        }

        private var powerButtonView: some View {
            VStack(spacing: 14) {
                Button {
                    toggleConnection()
                } label: {
                    ZStack {
                        Circle()
                            .fill(isConnected ? UGTheme.accent : Color.clear)
                            .frame(width: 176, height: 176)
                            .shadow(color: isConnected ? UGTheme.accent.opacity(0.55) : Color.clear, radius: 28, x: 0, y: 0)
                        Circle()
                            .strokeBorder(isConnected ? UGTheme.accent : UGTheme.accent.opacity(0.65), lineWidth: 3)
                            .frame(width: 176, height: 176)
                        Image(systemName: "power")
                            .font(.system(size: 64, weight: .bold))
                            .foregroundStyle(isConnected ? Color.white : UGTheme.accent)
                    }
                }
                .disabled(isSwitching)
                .buttonStyle(.plain)

                Text(isConnected ? "TAP TO STOP" : "TAP TO CONNECT")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(UGTheme.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 12)
        }

        private func toggleConnection() {
            guard let profile = environments.extensionProfile else { return }
            Task {
                do {
                    if profile.status.isConnected {
                        try await profile.stop()
                    } else {
                        isSwitching = true
                        try await profile.start()
                        isSwitching = false
                        environments.connect()
                    }
                } catch {
                    isSwitching = false
                    alert = AlertState(action: "switch connection", error: error)
                }
            }
        }

        private var uptimeView: some View {
            VStack(spacing: 4) {
                Text("UPTIME")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(UGTheme.muted)
                Text(uptimeString)
                    .font(.system(size: 30, weight: .bold).monospacedDigit())
                    .foregroundStyle(UGTheme.text)
            }
        }

        private var uptimeString: String {
            guard isConnected, let connectedDate = environments.extensionProfile?.connectedDate else {
                return "00:00"
            }
            let interval = now.timeIntervalSince(connectedDate)
            guard interval >= 0 else { return "00:00" }
            let hours = Int(interval) / 3600
            let minutes = Int(interval) / 60 % 60
            let seconds = Int(interval) % 60
            if hours > 0 {
                return String(format: "%d:%02d:%02d", hours, minutes, seconds)
            }
            return String(format: "%d:%02d", minutes, seconds)
        }

        private var statsRow: some View {
            HStack(spacing: 12) {
                statCard(title: "DOWN", value: downText, icon: "arrow.down")
                statCard(title: "UP", value: upText, icon: "arrow.up")
                statCard(title: "PING", value: pingText, icon: "bolt.fill")
            }
        }

        private func statCard(title: String, value: String, icon: String) -> some View {
            VStack(spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: icon)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(UGTheme.accent)
                    Text(title)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(UGTheme.muted)
                }
                Text(value)
                    .font(.system(size: 17, weight: .bold).monospacedDigit())
                    .foregroundStyle(UGTheme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .ugCard()
        }

        private var downText: String {
            if let status = commandClient.status, status.trafficAvailable {
                return "\(LibboxFormatBytes(status.downlink))/s"
            }
            return "--"
        }

        private var upText: String {
            if let status = commandClient.status, status.trafficAvailable {
                return "\(LibboxFormatBytes(status.uplink))/s"
            }
            return "--"
        }

        private var pingText: String {
            guard let groups = commandClient.groups else { return "--" }
            for group in groups {
                if let item = group.items.first(where: { $0.tag == group.selected }), item.urlTestDelay > 0 {
                    return "\(item.urlTestDelay)ms"
                }
            }
            return "--"
        }

        private var selectedProfile: ProfilePreview? {
            coordinator.profileList.first { $0.id == coordinator.selectedProfileID }
        }

        private var profileCardView: some View {
            Group {
                if let profile = selectedProfile {
                    NavigationLink {
                        UGProfilesView()
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(profile.name)
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(UGTheme.text)
                                    .lineLimit(1)
                                HStack(spacing: 8) {
                                    typeBadge(profile.type)
                                    Text(pingText)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(UGTheme.muted)
                                }
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(UGTheme.muted)
                        }
                        .padding(16)
                    }
                    .buttonStyle(.plain)
                    .ugActiveCard()
                } else {
                    NavigationLink {
                        UGProfilesView()
                    } label: {
                        HStack {
                            Text("No profile yet — tap to import one")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(UGTheme.muted)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(UGTheme.muted)
                        }
                        .padding(16)
                    }
                    .buttonStyle(.plain)
                    .ugCard()
                }
            }
        }

        private func typeBadge(_ type: ProfileType) -> some View {
            let label: String
            switch type {
            case .local: label = "LOCAL"
            case .remote: label = "REMOTE"
            case .icloud: label = "ICLOUD"
            }
            return Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(UGTheme.accent)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(UGTheme.accent.opacity(0.15)))
                .overlay(Capsule().stroke(UGTheme.accent.opacity(0.5), lineWidth: 1))
        }

        private var footerView: some View {
            Text("Firewall rules on · No logs kept")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(UGTheme.muted)
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
        }
    }
#endif
