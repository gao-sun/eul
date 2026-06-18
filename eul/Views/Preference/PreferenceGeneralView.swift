//
//  PreferenceGeneralView.swift
//  eul
//
//  Created by Gao Sun on 2020/9/12.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import ServiceManagement
import SharedLibrary
import SwiftUI

final class LaunchAtLoginStore: ObservableObject {
    enum Availability {
        case unsupported
        case available(isEnabled: Bool, requiresApproval: Bool)
    }

    @Published private(set) var availability: Availability = .unsupported

    var isEnabled: Bool {
        if case let .available(isEnabled, _) = availability {
            return isEnabled
        }
        return false
    }

    var requiresApproval: Bool {
        if case let .available(_, requiresApproval) = availability {
            return requiresApproval
        }
        return false
    }

    var isSupported: Bool {
        if case .available = availability {
            return true
        }
        return false
    }

    init() {
        refresh()
    }

    func refresh() {
        guard #available(macOS 13, *) else {
            availability = .unsupported
            return
        }

        switch SMAppService.mainApp.status {
        case .enabled:
            availability = .available(isEnabled: true, requiresApproval: false)
        case .requiresApproval:
            availability = .available(isEnabled: true, requiresApproval: true)
        case .notRegistered, .notFound:
            availability = .available(isEnabled: false, requiresApproval: false)
        @unknown default:
            availability = .available(isEnabled: false, requiresApproval: false)
        }
    }

    func setEnabled(_ enabled: Bool) {
        guard #available(macOS 13, *) else {
            return
        }

        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            print("Unable to update launch at login status", error.localizedDescription)
        }

        refresh()
    }
}

extension Preference {
    struct GeneralView: View {
        @StateObject private var launchAtLogin = LaunchAtLoginStore()
        @EnvironmentObject var preference: PreferenceStore

        var body: some View {
            VStack(alignment: .leading) {
                HStack(spacing: 12) {
                    if let version = preference.version {
                        Text("eul \("ui.version".localized()) \(version)")
                            .inlineSection()
                            .fixedSize()
                    }
                    if let url = preference.repoURL {
                        Button(action: {
                            NSWorkspace.shared.open(url)
                        }) {
                            Text("GitHub")
                        }
                        .focusable(false)
                    }
                    HStack(spacing: 6) {
                        if preference.isUpdateAvailable == nil {
                            ActivityIndicatorView {
                                $0.style = .spinning
                                $0.controlSize = .small
                                $0.startAnimation(nil)
                            }
                            Text("ui.checking_update".localized())
                                .inlineSection()
                                .foregroundColor(.info)
                        } else if preference.checkUpdateFailed {
                        } else if preference.isUpdateAvailable == true {
                            preference.latestReleaseURL.map { url in
                                Button(action: {
                                    NSWorkspace.shared.open(url)
                                }) {
                                    Text("ui.download".localized())
                                }
                                .focusable(false)
                            }
                            Text("ui.new_version".localized())
                                .inlineSection()
                                .foregroundColor(.info)
                        } else {
                            Text("ui.up_to_date".localized())
                                .inlineSection()
                                .foregroundColor(.info)
                        }
                    }
                    .fixedSize()
                }
                Picker("ui.upgrade_method".localized(), selection: $preference.upgradeMethod) {
                    ForEach(PreferenceStore.UpgradeMethod.allCases, id: \.self) {
                        Text("ui.upgrade_method.\($0)".localized())
                            .tag($0)
                    }
                }
                .fixedSize()
                Text("ui.upgrade_method.\(preference.upgradeMethod.rawValue).description".localized())
                    .secondaryDisplayText()
                    .padding(.bottom, 8)
                Toggle(isOn: Binding(
                    get: { launchAtLogin.isEnabled },
                    set: { launchAtLogin.setEnabled($0) }
                )) {
                    Text("ui.launch_at_login".localized())
                        .inlineSection()
                }
                .disabled(!launchAtLogin.isSupported)
                Toggle(isOn: $preference.checkStatusItemVisibility) {
                    Text("ui.check_status_item_visibility".localized())
                        .inlineSection()
                }
            }
            .padding(.vertical, 8)
            .onAppear {
                launchAtLogin.refresh()
            }
        }
    }
}
