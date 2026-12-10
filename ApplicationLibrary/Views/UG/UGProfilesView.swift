#if os(iOS)
    import Libbox
    import Library
    import Perception
    import SwiftUI

    /// UG Box profiles screen — list, select, import.
    @MainActor
    public struct UGProfilesView: View {
        @EnvironmentModel private var environments: ExtensionEnvironments
        @EnvironmentModel private var commandClient: CommandClient
        @State private var coordinator = DashboardViewModel()
        @State private var showImport = false
        @State private var alert: AlertState?
        @State private var isSwitching = false

        public init() {}

        public var body: some View {
            WithPerceptionTracking {
                VStack(spacing: 0) {
                    headerView
                    if coordinator.profileList.isEmpty {
                        emptyView
                    } else {
                        profileListView
                    }
                }
                .background(UGTheme.background)
                .navigationBarTitleDisplayMode(.inline)
                .onAppear {
                    coordinator.setEnvironments(environments)
                    Task { await coordinator.reload() }
                }
                .sheet(isPresented: $showImport, onDismiss: {
                    Task { await coordinator.reload() }
                }) {
                    UGImportSheet()
                        .environmentModel(environments)
                }
                .alert($alert)
            }
        }

        private var headerView: some View {
            HStack {
                Text("Profiles")
                    .font(.system(size: 28, weight: .black))
                    .foregroundStyle(UGTheme.text)
                Spacer()
                Button {
                    showImport = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color.white)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(UGTheme.accent))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }

        private var emptyView: some View {
            VStack(spacing: 12) {
                Text("No profiles yet")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(UGTheme.text)
                Text("Import a profile to get started.")
                    .font(.system(size: 14))
                    .foregroundStyle(UGTheme.muted)
                Button("Import Profile") {
                    showImport = true
                }
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Color.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Capsule().fill(UGTheme.accent))
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }

        private var profileListView: some View {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(coordinator.profileList, id: \.id) { profile in
                        profileRow(profile)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }

        private func profileRow(_ profile: ProfilePreview) -> some View {
            let isSelected = profile.id == coordinator.selectedProfileID
            return Button {
                selectProfile(profile)
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            Text(profile.name)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(UGTheme.text)
                                .lineLimit(1)
                            if isSelected {
                                Text("ACTIVE")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(UGTheme.accent)
                            }
                        }
                        HStack(spacing: 8) {
                            typeBadge(profile.type)
                            Text(isSelected ? pingText : "--")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(UGTheme.muted)
                        }
                    }
                    Spacer()
                    radioCircle(selected: isSelected)
                }
                .padding(16)
            }
            .buttonStyle(.plain)
            .modifier(UGProfileCardModifier(isSelected: isSelected))
            .disabled(isSwitching)
        }

        private func radioCircle(selected: Bool) -> some View {
            ZStack {
                Circle()
                    .strokeBorder(selected ? UGTheme.accent : UGTheme.muted, lineWidth: 2)
                    .frame(width: 24, height: 24)
                if selected {
                    Circle()
                        .fill(UGTheme.accent)
                        .frame(width: 12, height: 12)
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

        private var pingText: String {
            guard let groups = commandClient.groups else { return "--" }
            for group in groups {
                if let item = group.items.first(where: { $0.tag == group.selected }), item.urlTestDelay > 0 {
                    return "\(item.urlTestDelay)ms"
                }
            }
            return "--"
        }

        private func selectProfile(_ profile: ProfilePreview) {
            guard profile.id != coordinator.selectedProfileID else { return }
            Task {
                isSwitching = true
                await SharedPreferences.selectedProfileID.set(profile.id)
                coordinator.selectedProfileID = profile.id
                environments.profileUpdate.send()
                if let ext = environments.extensionProfile, ext.status.isConnectedStrict {
                    do {
                        try await ext.restart()
                    } catch {
                        alert = AlertState(action: "restart service", error: error)
                    }
                }
                isSwitching = false
            }
        }
    }

    private struct UGProfileCardModifier: ViewModifier {
        let isSelected: Bool

        @ViewBuilder
        func body(content: Content) -> some View {
            if isSelected {
                content.ugActiveCard()
            } else {
                content.ugCard()
            }
        }
    }
#endif
