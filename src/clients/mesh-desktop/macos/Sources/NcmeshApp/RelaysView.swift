import NcmeshCore
import SwiftUI

struct RelaysView: View {
    @Bindable var store: VpnStore

    var body: some View {
        VStack(alignment: .leading, spacing: DS.space28) {
            headerSection
            capacityStrip
            addRelayBar
            relaysTable
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .center, spacing: DS.space16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Relays")
                    .font(DS.Typography.sectionTitle)
                    .tracking(-0.45)
                    .foregroundStyle(DS.Colors.primaryText)

                Text("DNS pools refresh every \(store.settings.telemetry.dnsRefreshIntervalSeconds) s. Peer-scoped relays never learn unrelated peers.")
                    .font(DS.Typography.uiBody)
                    .foregroundStyle(DS.Colors.secondaryText)
            }

            Spacer(minLength: DS.space12)

            HStack(spacing: DS.space12) {
                HStack(spacing: 4) {
                    Text("Next DNS refresh in")
                        .font(DS.Typography.metaMono)
                        .foregroundStyle(DS.Colors.secondaryText)
                    Text("\(store.dnsRefreshSecondsRemaining)s")
                        .font(DS.Typography.metaMonoSemibold)
                        .monospacedDigit()
                        .foregroundStyle(DS.Colors.primaryText)
                }

                Button("Restore Defaults") {
                    store.restoreDefaultRelays()
                }
                .buttonStyle(SecondaryActionButtonStyle(compact: true))
                .help("Restore default mesh.normacore.dev:443 UDP and TCP relays")
            }
        }
    }

    // MARK: - 3-Column Hairline Capacity / Pool Strip

    private var capacityStrip: some View {
        HStack(spacing: 0) {
            if store.engineMode == .preview {
                let tcpUsed = store.dynamicTcpTrunksUsed
                let tcpMax = max(1, store.capacity.dynamicTcpTrunksMax)
                let tcpFraction = min(1.0, Double(tcpUsed) / Double(tcpMax))

                meterCell(
                    title: "Dynamic TCP Trunks",
                    valueText: "\(tcpUsed) / \(store.capacity.dynamicTcpTrunksMax)",
                    fraction: tcpFraction,
                    barColor: DS.Colors.relayed
                )

                HairlineDivider(axis: .vertical, subtle: true)

                meterCell(
                    title: "In-Flight Queries",
                    valueText: "\(store.capacity.inFlightQueriesUsed) / \(store.capacity.inFlightQueriesMax)",
                    fraction: store.capacity.inFlightUsageFraction,
                    barColor: DS.Colors.ok
                )

                HairlineDivider(axis: .vertical, subtle: true)

                summaryCell(
                    title: "Per-Peer Learned Cap",
                    primary: "\(store.capacity.perPeerUdpCap) UDP · \(store.capacity.perPeerTcpCap) TCP",
                    subline: nil
                )
            } else {
                summaryCell(
                    title: "Configured Pool",
                    primary: "\(store.configuredUdpRelays) UDP · \(store.configuredTcpRelays) TCP",
                    subline: "\(store.relaysTotal) \(store.relaysTotal == 1 ? "endpoint" : "endpoints")"
                )

                HairlineDivider(axis: .vertical, subtle: true)

                meterCell(
                    title: "Healthy Relays",
                    valueText: "\(store.healthyRelaysCount) / \(store.relaysTotal) reachable",
                    fraction: store.healthyRelaysFraction,
                    barColor: store.healthyRelaysCount > 0 ? DS.Colors.ok : DS.Colors.neutral
                )

                HairlineDivider(axis: .vertical, subtle: true)

                summaryCell(
                    title: "Split DNS & Caps",
                    primary: "\(store.dnsQueriesAnswered) *.mesh answered",
                    subline: "\(store.capacity.perPeerUdpCap) UDP · \(store.capacity.perPeerTcpCap) TCP cap"
                )
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(DS.Colors.background.opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: DS.radiusTable, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.radiusTable, style: .continuous)
                .strokeBorder(DS.Colors.border, lineWidth: 1)
        )
    }

    private func summaryCell(
        title: String,
        primary: String,
        subline: String?
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(DS.Typography.uiBody)
                .foregroundStyle(DS.Colors.secondaryText)

            Text(primary)
                .font(DS.Typography.bodyRowMonoSemibold)
                .monospacedDigit()
                .foregroundStyle(DS.Colors.primaryText)
                .lineLimit(1)

            if let subline {
                Text(subline)
                    .font(DS.Typography.metaMono)
                    .monospacedDigit()
                    .foregroundStyle(DS.Colors.secondaryText)
                    .lineLimit(1)
            }
        }
        .padding(DS.space20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func meterCell(
        title: String,
        valueText: String,
        fraction: Double,
        barColor: Color
    ) -> some View {
        let clamped = min(max(fraction, 0.0), 1.0)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(DS.Typography.uiBody)
                    .foregroundStyle(DS.Colors.secondaryText)
                Spacer()
                Text(valueText)
                    .font(DS.Typography.uiMonoSemibold)
                    .monospacedDigit()
                    .foregroundStyle(DS.Colors.primaryText)
            }

            GeometryReader { geo in
                let fillWidth = clamped > 0 ? max(4, geo.size.width * CGFloat(clamped)) : 0
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(DS.Colors.border.opacity(0.45))
                    if fillWidth > 0 {
                        Capsule()
                            .fill(barColor)
                            .frame(width: fillWidth)
                            .animation(.easeOut(duration: 0.32), value: clamped)
                    }
                }
            }
            .frame(height: 6)
        }
        .padding(DS.space20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Add Relay Bar

    private let relayPlaceholder = "mesh.normacore.dev:443"

    private var addRelayBar: some View {
        HStack(spacing: DS.space12) {
            TextField(relayPlaceholder, text: $store.newRelayAddress)
                .textFieldStyle(.plain)
                .font(DS.Typography.uiMono)
                .padding(.horizontal, DS.space16)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: DS.radiusControl, style: .continuous)
                        .fill(DS.Colors.inputBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DS.radiusControl, style: .continuous)
                        .strokeBorder(DS.Colors.border, lineWidth: 1)
                )
                .onSubmit {
                    store.addRelay()
                }

            Picker("Protocol", selection: $store.newRelayProtocol) {
                ForEach(RelayProtocol.allCases) { proto in
                    Text(proto.pickerLabel).tag(proto)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(width: 112)

            Button("Add Relay") {
                store.addRelay()
            }
            .buttonStyle(PrimaryActionButtonStyle())
            .disabled(store.newRelayAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    // MARK: - Hairline Relays Table

    private var relaysTable: some View {
        VStack(spacing: 0) {
            HStack(spacing: DS.space12) {
                EyebrowLabel("Endpoint")
                    .frame(maxWidth: .infinity, alignment: .leading)
                EyebrowLabel("Scope")
                    .frame(width: 210, alignment: .leading)
                EyebrowLabel("RTT / Loss")
                    .frame(width: 100, alignment: .trailing)
                EyebrowLabel("Action")
                    .frame(width: 96, alignment: .trailing)
            }
            .padding(.horizontal, DS.space16)
            .padding(.vertical, DS.space12)
            .background(DS.Colors.sidebar.opacity(0.6))

            HairlineDivider()

            if store.relays.isEmpty {
                Text("No relays configured.")
                    .font(DS.Typography.uiBody)
                    .foregroundStyle(DS.Colors.secondaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DS.space24)
            } else {
                ForEach(Array(store.relays.enumerated()), id: \.element.id) { index, relay in
                    if index > 0 {
                        HairlineDivider(subtle: true)
                    }
                    relayRow(relay)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: DS.radiusTable, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.radiusTable, style: .continuous)
                .strokeBorder(DS.Colors.border, lineWidth: 1)
        )
    }

    private func relayRow(_ relay: RelayItem) -> some View {
        HStack(spacing: DS.space12) {
            HStack(spacing: DS.space12) {
                StatusDotView(tone: tone(for: relay.health), size: 8)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: DS.space8) {
                        Text(relay.address)
                            .font(DS.Typography.uiMonoMedium)
                            .foregroundStyle(DS.Colors.primaryText)
                            .lineLimit(1)
                            .truncationMode(.middle)

                        SemanticPill(
                            text: relay.proto.rawValue,
                            tone: relay.proto == .udp ? .primary : .warn,
                            isMonospaced: true,
                            horizontalPadding: 8,
                            verticalPadding: 2
                        )
                    }

                    Text(relay.resolvedIps)
                        .font(DS.Typography.metaMono)
                        .monospacedDigit()
                        .foregroundStyle(DS.Colors.secondaryText)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(relay.scope)
                .font(DS.Typography.uiBody)
                .foregroundStyle(DS.Colors.secondaryText)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(width: 210, alignment: .leading)

            VStack(alignment: .trailing, spacing: 2) {
                Text(relay.health == .degraded ? "Degraded" : relay.rttText)
                    .font(DS.Typography.uiMonoMedium)
                    .monospacedDigit()
                    .foregroundStyle(relay.health == .degraded ? DS.Colors.error : DS.Colors.primaryText)
                Text(relay.lossText)
                    .font(DS.Typography.metaMono)
                    .monospacedDigit()
                    .foregroundStyle(DS.Colors.secondaryText)
            }
            .frame(width: 100, alignment: .trailing)

            HStack {
                Spacer()
                Button("Remove") {
                    store.removeRelay(id: relay.id)
                }
                .buttonStyle(SecondaryActionButtonStyle(compact: true))
            }
            .frame(width: 96)
        }
        .padding(.horizontal, DS.space16)
        .padding(.vertical, 13)
        .hairlineRowHighlight(isSelected: false)
    }

    private func tone(for health: RelayHealth) -> SemanticTone {
        switch health {
        case .healthy: return .ok
        case .probing: return .warn
        case .degraded: return .error
        }
    }
}
