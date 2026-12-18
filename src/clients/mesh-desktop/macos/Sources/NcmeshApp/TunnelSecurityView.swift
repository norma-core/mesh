import NcmeshCore
import SwiftUI

struct TunnelSecurityView: View {
    @Bindable var store: VpnStore

    var body: some View {
        VStack(alignment: .leading, spacing: DS.space32) {
            headerSection
            specColumnsSection
            diagnosticsSection
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .firstTextBaseline, spacing: DS.space16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Tunnel & Security")
                    .font(DS.Typography.sectionTitle)
                    .tracking(-0.45)
                    .foregroundStyle(DS.Colors.primaryText)

                if store.engineMode == .liveLocal {
                    (
                        Text("In-process ")
                            .font(DS.Typography.uiBody)
                        + Text("ncmesh \(store.settings.bundle.versionString)")
                            .font(DS.Typography.uiMono)
                        + Text(" MeshService + ")
                            .font(DS.Typography.uiBody)
                        + Text("vpn-core/settings.rs")
                            .font(DS.Typography.uiMono)
                    )
                    .foregroundStyle(DS.Colors.secondaryText)
                } else {
                    (
                        Text("NEPacketTunnelNetworkSettings")
                            .font(DS.Typography.uiMono)
                        + Text(" + centralized ")
                            .font(DS.Typography.uiBody)
                        + Text("vpn-core/settings.rs")
                            .font(DS.Typography.uiMono)
                    )
                    .foregroundStyle(DS.Colors.secondaryText)
                }
            }

            Spacer(minLength: DS.space12)

            Button("Extension Setup…") {
                store.presentOnboarding(true)
            }
            .buttonStyle(SecondaryActionButtonStyle())
        }
    }

    // MARK: - Two-Column Spec Lists

    private var specColumnsSection: some View {
        HStack(alignment: .top, spacing: DS.space32) {
            // Left: L3 Overlay Tunnel
            VStack(alignment: .leading, spacing: 0) {
                EyebrowLabel("L3 Overlay Tunnel")
                    .padding(.bottom, 10)
                HairlineDivider(subtle: true)

                specRow(label: "Interface", value: store.posture.interfaceModeLabel, isMonospaced: true)
                HairlineDivider(subtle: true)

                if store.engineMode == .liveLocal {
                    specRow(
                        label: "UDP Socket",
                        value: store.localListenAddress.isEmpty ? "Unbound" : store.localListenAddress,
                        isMonospaced: true
                    )
                    HairlineDivider(subtle: true)
                }

                VStack(alignment: .leading, spacing: DS.space8) {
                    HStack(spacing: DS.space16) {
                        Text("Overlay Subnet")
                            .font(DS.Typography.uiBody)
                            .foregroundStyle(DS.Colors.secondaryText)

                        Spacer(minLength: DS.space8)

                        Text(store.posture.overlaySubnet)
                            .font(DS.Typography.uiMonoMedium)
                            .monospacedDigit()
                            .foregroundStyle(DS.Colors.primaryText)
                            .multilineTextAlignment(.trailing)
                    }

                    if let reason = store.posture.overlayIpv6ShiftReason, !reason.isEmpty {
                        autoShiftNotice(reason: reason, tone: .warn)
                    }
                }
                .padding(.vertical, DS.space12)
                HairlineDivider(subtle: true)

                specRow(label: "Tunnel MTU", value: "\(store.posture.mtuBytes) B (1–2 chunks)", isMonospaced: true)
                HairlineDivider(subtle: true)

                specRow(label: "Transport", value: store.posture.transportSummary, isMonospaced: true)
                HairlineDivider(subtle: true)

                HStack(spacing: DS.space12) {
                    HStack(spacing: 0) {
                        Text("Split DNS (")
                            .font(DS.Typography.uiBody)
                            .foregroundStyle(DS.Colors.primaryText)
                        Text("*.mesh")
                            .font(DS.Typography.uiMono)
                            .foregroundStyle(DS.Colors.primaryText)
                        Text(")")
                            .font(DS.Typography.uiBody)
                            .foregroundStyle(DS.Colors.primaryText)
                    }
                    Spacer(minLength: DS.space8)
                    Text(store.splitDnsEnabled ? store.posture.dnsServersSummary : "Disabled")
                        .font(DS.Typography.metaMono)
                        .monospacedDigit()
                        .foregroundStyle(DS.Colors.secondaryText)
                        .lineLimit(1)
                    Toggle("Split DNS", isOn: splitDnsBinding)
                        .toggleStyle(.checkbox)
                        .labelsHidden()
                }
                .padding(.vertical, DS.space12)

                HairlineDivider(subtle: true)

                let cgnatLower = store.posture.cgnatSubnet.lowercased()
                let ipv4Unavailable = cgnatLower == "unavailable"
                let ipv4Disabled = cgnatLower == "disabled"
                VStack(alignment: .leading, spacing: DS.space8) {
                    HStack(spacing: DS.space12) {
                        HStack(spacing: 0) {
                            Text("IPv4 Overlay (")
                                .font(DS.Typography.uiBody)
                                .foregroundStyle(DS.Colors.primaryText)
                            Text(store.posture.cgnatSubnet)
                                .font(DS.Typography.uiMono)
                                .foregroundStyle(
                                    ipv4Unavailable
                                        ? DS.Colors.warn
                                        : (ipv4Disabled ? DS.Colors.secondaryText : DS.Colors.primaryText)
                                )
                            Text(")")
                                .font(DS.Typography.uiBody)
                                .foregroundStyle(DS.Colors.primaryText)
                        }
                        Spacer()
                        Toggle("IPv4 Overlay", isOn: cgnatBinding)
                            .toggleStyle(.checkbox)
                            .labelsHidden()
                            .disabled(ipv4Unavailable)
                    }

                    if let reason = store.posture.cgnatIpv4ShiftReason, !reason.isEmpty {
                        autoShiftNotice(reason: reason, tone: .warn)
                    }
                }
                .padding(.vertical, DS.space12)

                HairlineDivider(subtle: true)

                addressSpaceObservabilityBlock
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Right: Security Posture
            VStack(alignment: .leading, spacing: 0) {
                EyebrowLabel("Security Posture")
                    .padding(.bottom, 10)
                HairlineDivider(subtle: true)

                specRow(label: "Identity Seed", value: store.posture.identitySeedPosture, isMonospaced: true)
                HairlineDivider(subtle: true)

                specRow(
                    label: "L3 Anti-Spoof",
                    value: store.posture.antiSpoofPosture,
                    isMonospaced: false,
                    valueColor: DS.Colors.ok
                )
                HairlineDivider(subtle: true)

                specRow(label: "Loop Guard", value: store.posture.loopGuardPosture, isMonospaced: true)
                HairlineDivider(subtle: true)

                specRow(label: "Peer Timeout", value: store.posture.peerTimeoutPosture, isMonospaced: true)
                HairlineDivider(subtle: true)

                specRow(label: "FFI Guard", value: store.posture.ffiGuardPosture, isMonospaced: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var addressSpaceObservabilityBlock: some View {
        VStack(alignment: .leading, spacing: 0) {
            EyebrowLabel("Address-Space Auto-Selection")
                .padding(.top, DS.space16)
                .padding(.bottom, 10)
            HairlineDivider(subtle: true)

            specRow(
                label: "Route Probe",
                value: store.posture.addressSpaceProbeSource.isEmpty
                    ? "Host route probe pending"
                    : store.posture.addressSpaceProbeSource,
                isMonospaced: true
            )
            HairlineDivider(subtle: true)

            VStack(alignment: .leading, spacing: DS.space8) {
                HStack(spacing: DS.space16) {
                    Text("Skipped Conflicts")
                        .font(DS.Typography.uiBody)
                        .foregroundStyle(DS.Colors.secondaryText)

                    Spacer(minLength: DS.space8)

                    if store.posture.addressSpaceConflicts.isEmpty {
                        Text("None — canonical ranges free")
                            .font(DS.Typography.uiBodyMedium)
                            .foregroundStyle(DS.Colors.ok)
                            .multilineTextAlignment(.trailing)
                    } else {
                        SemanticPill(
                            text: "\(store.posture.addressSpaceConflicts.count) skipped",
                            tone: .warn,
                            showDot: true,
                            horizontalPadding: 8,
                            verticalPadding: 2
                        )
                    }
                }

                if !store.posture.addressSpaceConflicts.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(store.posture.addressSpaceConflicts.enumerated()), id: \.offset) { _, conflict in
                            HStack(alignment: .firstTextBaseline, spacing: DS.space8) {
                                StatusDotView(tone: .warn, size: 6)
                                Text(conflict)
                                    .font(DS.Typography.metaMono)
                                    .foregroundStyle(DS.Colors.secondaryText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(.top, 2)
                }
            }
            .padding(.vertical, DS.space12)
        }
    }

    private func specRow(
        label: String,
        value: String,
        isMonospaced: Bool,
        valueColor: Color = DS.Colors.primaryText
    ) -> some View {
        HStack(spacing: DS.space16) {
            Text(label)
                .font(DS.Typography.uiBody)
                .foregroundStyle(DS.Colors.secondaryText)

            Spacer(minLength: DS.space8)

            Text(value)
                .font(isMonospaced ? DS.Typography.uiMonoMedium : DS.Typography.uiBodyMedium)
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, DS.space12)
    }

    private func autoShiftNotice(reason: String, tone: SemanticTone) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: DS.space8) {
            SemanticPill(
                text: "Auto-shifted",
                tone: tone,
                showDot: true,
                horizontalPadding: 8,
                verticalPadding: 2
            )

            Text(reason)
                .font(DS.Typography.meta)
                .foregroundStyle(DS.Colors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Redacted Diagnostics Bundle

    private var diagnosticsSection: some View {
        VStack(alignment: .leading, spacing: DS.space12) {
            HairlineDivider(subtle: true)
                .padding(.bottom, DS.space4)

            HStack {
                EyebrowLabel("Redacted Diagnostics Bundle")
                Spacer()
                CopyButton(
                    label: "Copy Redacted",
                    textToCopy: store.diagnosticsBundle,
                    compact: true
                )
            }

            ScrollView(.horizontal, showsIndicators: true) {
                Text(store.diagnosticsBundle)
                    .font(DS.Typography.metaMono)
                    .monospacedDigit()
                    .foregroundStyle(DS.Colors.secondaryText)
                    .lineSpacing(4)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(DS.space20)
            .background(
                RoundedRectangle(cornerRadius: DS.radiusTable, style: .continuous)
                    .fill(DS.Colors.inputBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DS.radiusTable, style: .continuous)
                    .strokeBorder(DS.Colors.border, lineWidth: 1)
            )
        }
    }

    // MARK: - Bindings

    private var splitDnsBinding: Binding<Bool> {
        Binding(
            get: { store.splitDnsEnabled },
            set: { store.setSplitDnsEnabled($0) }
        )
    }

    private var cgnatBinding: Binding<Bool> {
        Binding(
            get: { store.ipv4CgnatEnabled },
            set: { store.setIpv4CgnatEnabled($0) }
        )
    }
}
