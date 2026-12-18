import AppKit
import NcmeshCore
import SwiftUI

@main
struct NcmeshApp: App {
    @State private var store = VpnStore()

    var body: some Scene {
        WindowGroup("ncmesh", id: "dashboard") {
            MainWindowView(store: store)
                .frame(
                    minWidth: DS.windowMinWidth,
                    minHeight: DS.windowMinHeight
                )
        }
        .defaultSize(width: DS.windowDefaultWidth, height: DS.windowDefaultHeight)
        .windowToolbarStyle(.unified(showsTitle: true))

        MenuBarExtra {
            MenuBarPopoverView(store: store)
        } label: {
            MenuBarStatusIcon(
                tone: store.connectionStatusTone,
                status: store.connectionStatus
            )
        }
        .menuBarExtraStyle(.window)
    }
}

// MARK: - Menu Bar Icon

private struct MenuBarStatusIcon: View {
    let tone: SemanticTone
    let status: ConnectionStatus

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: symbolName)
                .symbolRenderingMode(.hierarchical)
            Circle()
                .fill(tone.color)
                .frame(width: 6, height: 6)
        }
        .accessibilityLabel(accessibilityStatusLabel)
    }

    private var accessibilityStatusLabel: String {
        switch status {
        case .connected:
            return "ncmesh Connected"
        case .reconnecting:
            return "ncmesh Reconnecting"
        case .offline:
            return "ncmesh Offline"
        }
    }

    private var symbolName: String {
        switch tone {
        case .ok, .primary:
            return "point.3.connected.trianglepath.dotted"
        case .warn:
            return "exclamationmark.triangle"
        case .error:
            return "xmark.circle"
        case .neutral:
            return "network.slash"
        }
    }
}
