import SwiftUI
import AppKit

// MARK: - Navigation Tabs

enum VantageTab: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case controls = "Controls"
    case telemetry = "Telemetry"
    case system = "System"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .overview: return "square.grid.2x2"
        case .controls: return "slider.horizontal.3"
        case .telemetry: return "chart.xyaxis.line"
        case .system: return "info.circle"
        }
    }
}

// MARK: - Restrained Thermal Mode Indicators (Apple-Style Subtle Dots Only)

extension ThermalMode {
    var dotColor: Color {
        switch self {
        case .quiet: return Color(nsColor: .systemBlue)
        case .balanced: return Color.primary.opacity(0.75)
        case .performance: return Color(nsColor: .systemRed)
        case .custom: return Color(nsColor: .systemPurple)
        }
    }
}

// MARK: - Native AppKit Vibrancy Surfaces

struct NativeVibrancy: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = material
        v.blendingMode = blendingMode
        v.state = .followsWindowActiveState
        return v
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

// MARK: - Lenovo Vantage Split-Wing V Mark (Matches App & Menu Bar Icon)

struct VantageMarkView: View {
    var size: CGFloat = 16

    var body: some View {
        Canvas { ctx, sz in
            let w = sz.width
            let h = sz.height

            var left = Path()
            left.move(to: CGPoint(x: w * 0.12, y: h * 0.16))
            left.addLine(to: CGPoint(x: w * 0.31, y: h * 0.16))
            left.addLine(to: CGPoint(x: w * 0.56, y: h * 0.85))
            left.addLine(to: CGPoint(x: w * 0.40, y: h * 0.85))
            left.closeSubpath()

            var right = Path()
            right.move(to: CGPoint(x: w * 0.69, y: h * 0.16))
            right.addLine(to: CGPoint(x: w * 0.88, y: h * 0.16))
            right.addLine(to: CGPoint(x: w * 0.67, y: h * 0.68))
            right.addLine(to: CGPoint(x: w * 0.58, y: h * 0.46))
            right.closeSubpath()

            ctx.fill(left, with: .style(.primary))
            ctx.fill(right, with: .style(.primary.opacity(0.62)))
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Clean Apple-Style Card Container

struct SurfaceCard<Content: View>: View {
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 14
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor).opacity(0.55))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.09), lineWidth: 0.75)
            )
    }
}

// MARK: - Minimal Linear Progress Bar

struct ThinMeterBar: View {
    let progress: Double
    var tint: Color = Color.primary.opacity(0.75)

    var body: some View {
        let clamped = min(1.0, max(0.0, progress))
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.08))
                Capsule()
                    .fill(tint)
                    .frame(width: max(4, geo.size.width * CGFloat(clamped)))
                    .animation(.easeOut(duration: 0.35), value: clamped)
            }
        }
        .frame(height: 4.5)
    }
}

// MARK: - Minimal Apple-Style Sparkline Chart

struct MinimalSparklineCard: View {
    let title: String
    let subtitle: String
    let unit: String
    let values: [Double]
    let minBound: Double
    let maxBound: Double
    var lineTint: Color = Color(nsColor: .controlAccentColor)

    var body: some View {
        let current = values.last ?? 0
        let peak = values.max() ?? current
        let low = values.min() ?? current

        SurfaceCard(padding: 14, cornerRadius: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.primary)
                        Text(subtitle)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(String(format: "%.1f%@", current, unit))
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                }

                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    let span = max(1.0, maxBound - minBound)

                    ZStack {
                        Path { p in
                            for step in [0.25, 0.5, 0.75] {
                                let y = h * step
                                p.move(to: CGPoint(x: 0, y: y))
                                p.addLine(to: CGPoint(x: w, y: y))
                            }
                        }
                        .stroke(Color.primary.opacity(0.06), lineWidth: 0.6)

                        if values.count >= 2 {
                            let pts: [CGPoint] = values.enumerated().map { idx, val in
                                let x = w * CGFloat(idx) / CGFloat(max(1, values.count - 1))
                                let norm = min(1.0, max(0.0, (val - minBound) / span))
                                let y = h * (1.0 - CGFloat(norm))
                                return CGPoint(x: x, y: y)
                            }

                            Path { p in
                                p.move(to: CGPoint(x: pts.first!.x, y: h))
                                for pt in pts { p.addLine(to: pt) }
                                p.addLine(to: CGPoint(x: pts.last!.x, y: h))
                                p.closeSubpath()
                            }
                            .fill(
                                LinearGradient(
                                    colors: [lineTint.opacity(0.18), lineTint.opacity(0.01)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                            Path { p in
                                p.move(to: pts[0])
                                for pt in pts.dropFirst() { p.addLine(to: pt) }
                            }
                            .stroke(lineTint, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                        } else {
                            Text("Sampling...")
                                .font(.system(size: 11))
                                .foregroundStyle(.tertiary)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                }
                .frame(height: 68)

                HStack {
                    Text(String(format: "Min %.1f%@", low, unit))
                    Spacer()
                    Text(String(format: "Max %.1f%@", peak, unit))
                }
                .font(.system(size: 10.5))
                .monospacedDigit()
                .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Main Native macOS Tahoe Dashboard (Sidebar + Clean Detail Pane)

struct LOQVantageMainView: View {
    @ObservedObject var store: TelemetryStore
    @State private var selectedTab: VantageTab = .overview

    private var snap: TelemetrySnapshot { store.snapshot }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
                .frame(width: 204)

            Divider().opacity(0.35)

            ZStack(alignment: .bottom) {
                NativeVibrancy(material: .underWindowBackground)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    detailHeader
                        .padding(.horizontal, 24)
                        .padding(.top, 22)
                        .padding(.bottom, 14)

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 18) {
                            switch selectedTab {
                            case .overview:
                                overviewContent
                            case .controls:
                                controlsContent
                            case .telemetry:
                                telemetryContent
                            case .system:
                                systemContent
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 26)
                    }
                }

                // Subtle Apple-style floating status pill
                if let toast = store.toastMessage {
                    HStack(spacing: 7) {
                        Image(systemName: store.toastIsError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(store.toastIsError ? Color.orange : Color.secondary)
                        Text(toast)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.primary)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.regularMaterial, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75))
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.2), value: store.toastMessage)
        }
        .frame(minWidth: 860, minHeight: 600)
    }

    // MARK: Native Translucent Sidebar

    private var sidebar: some View {
        ZStack {
            NativeVibrancy(material: .sidebar)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                // Space for window traffic lights
                Spacer().frame(height: 38)

                // Minimal Hardware Header
                HStack(spacing: 10) {
                    VantageMarkView(size: 16)
                        .frame(width: 30, height: 30)
                        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.6)
                        )

                    VStack(alignment: .leading, spacing: 1) {
                        Text("LOQ Vantage")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(.primary)
                        Text("15IAX9 · RTX 4050")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 18)

                // Navigation List
                VStack(spacing: 3) {
                    ForEach(VantageTab.allCases) { tab in
                        let selected = selectedTab == tab
                        Button {
                            selectedTab = tab
                        } label: {
                            HStack(spacing: 9) {
                                Image(systemName: tab.symbol)
                                    .font(.system(size: 13, weight: .medium))
                                    .frame(width: 18)
                                    .foregroundStyle(selected ? Color.primary : Color.secondary)
                                Text(tab.rawValue)
                                    .font(.system(size: 13, weight: selected ? .semibold : .regular))
                                    .foregroundStyle(selected ? Color.primary : Color.secondary)
                                Spacer()
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(selected ? Color.primary.opacity(0.10) : Color.clear)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)

                Spacer()

                // Quiet Hardware Status Footer inside Sidebar
                VStack(alignment: .leading, spacing: 8) {
                    Divider().opacity(0.3)

                    HStack(spacing: 6) {
                        Circle()
                            .fill(store.displayedThermalMode.dotColor)
                            .frame(width: 6.5, height: 6.5)
                        Text(store.displayedThermalMode.title)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(snap.isExternalPower ? "AC" : "\(snap.batteryPercent)%")
                            .font(.system(size: 11, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 5) {
                        Circle()
                            .fill(store.isPolling ? Color(nsColor: .systemGreen).opacity(0.85) : Color.secondary.opacity(0.4))
                            .frame(width: 5.5, height: 5.5)
                        Text(String(format: "IOKit · %.1f ms", snap.sampleLatencyMs))
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 14)
            }
        }
    }

    // MARK: Clean Detail Header

    private var detailHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                Text(selectedTab.rawValue)
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(.primary)
                Text("Intel i5-12450HX · RTX 4050 6 GB · \(snap.displayWidth)×\(snap.displayHeight) @ \(Int(snap.displayRefreshHz.rounded())) Hz")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                store.refreshOnce()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            .buttonStyle(.plain)
            .help("Refresh sensors")
        }
    }

    // MARK: TAB 1 — Overview

    private var overviewContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            thermalModePicker
            metricsSummaryGrid
            quickSwitchesGroup
            if snap.canChangeBrightness {
                brightnessCard
            }
        }
    }

    private var thermalModePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionTitle("Thermal Mode")
                Spacer()
                Text(ecModeCaption)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 5) {
                ForEach(ThermalMode.allModes) { mode in
                    let active = store.displayedThermalMode == mode
                    let busy = store.busyControls.contains("SmartFanMode") || store.busyControls.contains("CustomProfile")
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            store.selectThermalMode(mode)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(active ? mode.dotColor : Color.primary.opacity(0.20))
                                .frame(width: 7.5, height: 7.5)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(mode.title)
                                    .font(.system(size: 12.5, weight: active ? .semibold : .medium))
                                    .foregroundStyle(active ? .primary : .secondary)
                                Text(mode.subtitle)
                                    .font(.system(size: 10))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(active ? Color(nsColor: .controlBackgroundColor).opacity(0.95) : Color.clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .strokeBorder(active ? Color.primary.opacity(0.14) : Color.clear, lineWidth: 0.75)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(busy || !snap.ideaVPCConnected)
                }
            }
            .padding(4)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.primary.opacity(0.055))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
            )

            if store.displayedThermalMode == .custom {
                customProfileEditor
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var ecModeCaption: String {
        if snap.smartFanRaw == 255 {
            return "EC: Firmware Custom (255)"
        }
        return "EC: \(snap.smartFanMode.title) (\(snap.smartFanRaw.map(String.init) ?? "--"))"
    }

    private var customProfileEditor: some View {
        SurfaceCard(padding: 0, cornerRadius: 14) {
            VStack(alignment: .leading, spacing: 0) {
                // Header Row
                HStack {
                    HStack(spacing: 7) {
                        Circle()
                            .fill(ThermalMode.custom.dotColor)
                            .frame(width: 7, height: 7)
                        Text("Custom Profile")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    Spacer()
                    Button("Use Current") {
                        store.captureCurrentIntoCustom()
                    }
                    .controlSize(.small)
                    .help("Save your current hardware toggles into Custom")

                    Button("Apply Custom") {
                        store.applyCustomProfile()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .disabled(store.busyControls.contains("CustomProfile") || !snap.ideaVPCConnected)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)

                hairline

                // Base Fan Curve Selector
                HStack {
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text("Fan Curve Base")
                            .font(.system(size: 12.5, weight: .medium))
                        Text(store.customProfile.baseThermalRaw == 255
                             ? "Preserves hardware EC Custom (use Fn+Q to toggle EC 255)"
                             : "Applies selected WMI fan table with your custom rules")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Picker("", selection: $store.customProfile.baseThermalRaw) {
                        Text("EC 255").tag(255)
                        Text("Quiet").tag(1)
                        Text("Balanced").tag(2)
                        Text("Perf").tag(3)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 244)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

                hairline

                // Battery Policy
                HStack {
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text("Battery Charging")
                            .font(.system(size: 12.5, weight: .medium))
                        Text("Charge mode applied with Custom")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Picker("", selection: $store.customProfile.chargePolicy) {
                        ForEach(ChargePolicy.allCases) { p in
                            Text(p.rawValue).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 210)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

                hairline

                // Input Locks Row
                HStack(spacing: 16) {
                    Text("Input Locks")
                        .font(.system(size: 12.5, weight: .medium))
                    Spacer()
                    Toggle("Fn-Lock", isOn: $store.customProfile.fnLock)
                        .toggleStyle(.checkbox)
                        .controlSize(.small)
                    Toggle("Touchpad", isOn: $store.customProfile.touchpadLock)
                        .toggleStyle(.checkbox)
                        .controlSize(.small)
                    Toggle("Win-Key", isOn: $store.customProfile.winKeyLock)
                        .toggleStyle(.checkbox)
                        .controlSize(.small)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

                if snap.canChangeBrightness {
                    hairline

                    HStack(spacing: 10) {
                        Toggle("Set Brightness", isOn: $store.customProfile.applyBrightness)
                            .toggleStyle(.checkbox)
                            .controlSize(.small)
                            .frame(width: 118, alignment: .leading)
                        Slider(value: $store.customProfile.targetBrightness, in: 0.10...1.0)
                            .disabled(!store.customProfile.applyBrightness)
                            .opacity(store.customProfile.applyBrightness ? 1.0 : 0.45)
                        Text("\(Int((store.customProfile.targetBrightness * 100).rounded()))%")
                            .font(.system(size: 11.5, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 34, alignment: .trailing)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                }
            }
        }
    }

    private var metricsSummaryGrid: some View {
        HStack(spacing: 12) {
            // CPU Card
            SurfaceCard(padding: 15, cornerRadius: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Processor")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(snap.cpuPackageWatts.map { String(format: "%.1f W", $0) } ?? "--")
                            .font(.system(size: 11, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(snap.cpuPackageTempC.map { String(format: "%.0f°", $0) } ?? "--")
                            .font(.system(size: 30, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                        Text("C")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(String(format: "%.0f%%", snap.cpuTotalLoadPct))
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }

                    ThinMeterBar(
                        progress: (snap.cpuPackageTempC ?? 0) / 100.0,
                        tint: thermalBarTint(snap.cpuPackageTempC ?? 40)
                    )

                    HStack {
                        Text("Load \(snap.pThreadCount)P+\(snap.eThreadCount)E")
                        Spacer()
                        if let p = snap.eppTargetP, let e = snap.eppTargetE {
                            Text("EPP \(p)/\(e)")
                        }
                    }
                    .font(.system(size: 10.5))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                }
            }

            // GPU Card
            SurfaceCard(padding: 15, cornerRadius: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("RTX 4050")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(snap.tgpEnabled == 1 ? "TGP Active" : "dGPU")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(snap.gpuTempC.map { String(format: "%.0f°", $0) } ?? "--")
                            .font(.system(size: 30, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                        Text("C")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(snap.gpuCoreUtilPct.map { "\($0)%" } ?? "--")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }

                    ThinMeterBar(
                        progress: (snap.gpuTempC ?? 0) / 95.0,
                        tint: thermalBarTint(snap.gpuTempC ?? 40)
                    )

                    HStack {
                        Text("VRAM \(snap.gpuMemUtilPct.map { "\($0)%" } ?? "--")")
                        Spacer()
                        Text("NVDEC \(snap.gpuVideoDecodePct.map { "\($0)%" } ?? "--")")
                    }
                    .font(.system(size: 10.5))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                }
            }

            // Battery Card
            SurfaceCard(padding: 15, cornerRadius: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Battery")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(snap.conservationMode ? "80% Cap" : (snap.rapidChargeMode ? "Rapid" : (snap.isExternalPower ? "AC" : "Battery")))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("\(snap.batteryPercent)")
                            .font(.system(size: 30, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                        Text("%")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(String(format: "%.1f%%", snap.batteryHealthPct))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }

                    ThinMeterBar(
                        progress: Double(snap.batteryPercent) / 100.0,
                        tint: snap.batteryPercent <= 20 ? Color(nsColor: .systemRed) : Color.primary.opacity(0.68)
                    )

                    HStack {
                        Text("\(snap.batteryCycleCount) cycles")
                        Spacer()
                        Text(snap.batteryTempC.map { String(format: "%.1f°C", $0) } ?? "--")
                    }
                    .font(.system(size: 10.5))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var quickSwitchesGroup: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Hardware Switches")

            SurfaceCard(padding: 0, cornerRadius: 14) {
                VStack(spacing: 0) {
                    groupedSwitchRow(
                        icon: "battery.75percent",
                        title: "Conservation Mode",
                        subtitle: "Limit charge around 80% on AC power",
                        isOn: Binding(get: { snap.conservationMode }, set: { store.setConservationMode($0) }),
                        busy: store.busyControls.contains("ConservationMode")
                    )
                    hairline
                    groupedSwitchRow(
                        icon: "bolt",
                        title: "Rapid Charge",
                        subtitle: "Fast charging curve (disables Conservation Mode)",
                        isOn: Binding(get: { snap.rapidChargeMode }, set: { store.setRapidChargeMode($0) }),
                        busy: store.busyControls.contains("RapidChargeMode")
                    )
                    hairline
                    groupedSwitchRow(
                        icon: "fn",
                        title: "Fn-Lock",
                        subtitle: "Use top-row keys as standard function keys",
                        isOn: Binding(get: { snap.fnlockMode }, set: { store.setFnlockMode($0) }),
                        busy: store.busyControls.contains("FnlockMode")
                    )
                    hairline
                    groupedSwitchRow(
                        icon: "hand.tap",
                        title: "Touchpad Lock",
                        subtitle: "Disable built-in touchpad via WMI firmware",
                        isOn: Binding(get: { snap.touchpadLock }, set: { store.setTouchpadLock($0) }),
                        busy: store.busyControls.contains("TouchpadLock")
                    )
                    hairline
                    groupedSwitchRow(
                        icon: "command",
                        title: "Win-Key Lock",
                        subtitle: "Disable Command / Windows key at EC level",
                        isOn: Binding(get: { snap.winKeyLock }, set: { store.setWinKeyLock($0) }),
                        busy: store.busyControls.contains("WinKeyLock")
                    )
                }
            }
        }
    }

    private var brightnessCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Display")
            SurfaceCard(padding: 14, cornerRadius: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "sun.min")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                    Slider(
                        value: Binding(
                            get: { store.brightnessSlider },
                            set: { store.updateBrightness($0, editing: true) }
                        ),
                        in: 0.05...1.0,
                        onEditingChanged: { editing in
                            store.updateBrightness(store.brightnessSlider, editing: editing)
                        }
                    )
                    Image(systemName: "sun.max")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                    Text("\(Int((store.brightnessSlider * 100).rounded()))%")
                        .font(.system(size: 12, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(width: 36, alignment: .trailing)
                }
            }
        }
    }

    // MARK: TAB 2 — Controls & Firmware Audit

    private var controlsContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            thermalModePicker
            quickSwitchesGroup

            VStack(alignment: .leading, spacing: 8) {
                sectionTitle("Firmware Readback")
                SurfaceCard(padding: 14, cornerRadius: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("IdeaVPC LastControlResult")
                                .font(.system(size: 12.5, weight: .medium))
                            if let prop = snap.lastControlProperty {
                                let hex = snap.lastControlStatus.map { String(format: "0x%x", UInt32(bitPattern: Int32($0))) } ?? "--"
                                Text("\(prop) · Status \(hex)" + ((snap.lastControlReason?.isEmpty == false) ? " · \(snap.lastControlReason!)" : ""))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("Waiting for next hardware command — zero-sudo verified via ReYogaSMC")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Button("Activity Monitor") {
                            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
                        }
                        .controlSize(.small)
                    }
                }
            }
        }
    }

    // MARK: TAB 3 — Telemetry & Core Utilization

    private var telemetryContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                MinimalSparklineCard(
                    title: "CPU Temperature",
                    subtitle: "AppleSMC TC0P",
                    unit: "°C",
                    values: store.cpuTempHistory,
                    minBound: 25,
                    maxBound: 100,
                    lineTint: Color.primary.opacity(0.82)
                )
                MinimalSparklineCard(
                    title: "GPU Temperature",
                    subtitle: "RTX 4050 · NVAccel",
                    unit: "°C",
                    values: store.gpuTempHistory,
                    minBound: 25,
                    maxBound: 90,
                    lineTint: Color.primary.opacity(0.82)
                )
            }

            HStack(spacing: 12) {
                MinimalSparklineCard(
                    title: "CPU Package Power",
                    subtitle: "AppleSMC PC0R",
                    unit: " W",
                    values: store.cpuPowerHistory,
                    minBound: 0,
                    maxBound: 95,
                    lineTint: Color(nsColor: .controlAccentColor)
                )
                MinimalSparklineCard(
                    title: "GPU Core Load",
                    subtitle: "Ada Lovelace AD107",
                    unit: "%",
                    values: store.gpuLoadHistory,
                    minBound: 0,
                    maxBound: 100,
                    lineTint: Color(nsColor: .controlAccentColor)
                )
            }

            // 12-Thread P/E Hybrid Bars
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    sectionTitle("CPU Threads (\(snap.pThreadCount) P-Core · \(snap.eThreadCount) E-Core)")
                    Spacer()
                    if let v = snap.eppVersion {
                        Text("SpeedShift EPP \(v) · P:\(snap.eppTargetP ?? 0) E:\(snap.eppTargetE ?? 0)")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }

                SurfaceCard(padding: 15, cornerRadius: 14) {
                    VStack(spacing: 12) {
                        HStack(alignment: .bottom, spacing: 7) {
                            ForEach(Array(snap.cpuCoreLoadsPct.enumerated()), id: \.offset) { idx, load in
                                let isP = idx < snap.pThreadCount
                                VStack(spacing: 4) {
                                    ZStack(alignment: .bottom) {
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .fill(Color.primary.opacity(0.06))
                                            .frame(height: 60)
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .fill(isP ? Color.primary.opacity(0.75) : Color.primary.opacity(0.38))
                                            .frame(height: max(3, CGFloat(load / 100.0) * 60))
                                            .animation(.easeOut(duration: 0.3), value: load)
                                    }
                                    Text(isP ? "P\(idx)" : "E\(idx - snap.pThreadCount)")
                                        .font(.system(size: 9.5, design: .monospaced))
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }

                        Divider().opacity(0.25)

                        HStack(spacing: 16) {
                            compactStat("Total Load", String(format: "%.1f%%", snap.cpuTotalLoadPct))
                            compactStat("EPB Threads", snap.eppActiveThreads.map(String.init) ?? "--")
                            compactStat("Power Source", snap.eppPowerSource ?? "--")
                            compactStat("Drift Fixes", snap.eppDriftCorrections.map(String.init) ?? "--")
                        }
                    }
                }
            }

            // RTX 4050 Breakdown
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle("GPU Engines & TGP")
                SurfaceCard(padding: 15, cornerRadius: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 16) {
                            compactStat("Device", snap.gpuDeviceUtilPct.map { "\($0)%" } ?? "--")
                            compactStat("Core", snap.gpuCoreUtilPct.map { "\($0)%" } ?? "--")
                            compactStat("Memory", snap.gpuMemUtilPct.map { "\($0)%" } ?? "--")
                            compactStat("Video", snap.gpuVideoEnginePct.map { "\($0)%" } ?? "--")
                            compactStat("NVDEC", snap.gpuVideoDecodePct.map { "\($0)%" } ?? "--")
                            compactStat("TGP Applies", snap.tgpApplies.map(String.init) ?? "--")
                        }
                        if let disp = snap.nvrmDisplayInfo {
                            Text("NVRM: \(disp)")
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    // MARK: TAB 4 — System & Battery Health

    private var systemContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 12) {
                SurfaceCard(padding: 0, cornerRadius: 14) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Battery Diagnostics")
                            .font(.system(size: 12.5, weight: .semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                        hairline
                        kvListRow("Charge", "\(snap.batteryPercent)% (\(snap.batteryCurrentMah) mAh)")
                        hairline
                        kvListRow("Full / Design", "\(snap.batteryMaxMah) / \(snap.batteryDesignMah) mAh")
                        hairline
                        kvListRow("Health", String(format: "%.1f%%", snap.batteryHealthPct))
                        hairline
                        kvListRow("Cycle Count", "\(snap.batteryCycleCount)")
                        hairline
                        kvListRow("Manufactured", snap.batteryManufactureDate ?? "--")
                        hairline
                        kvListRow("Voltage / Power", String(format: "%.2f V · %+.1f W", snap.batteryVoltageV, snap.batteryPowerW))
                        hairline
                        kvListRow("Temperature", snap.batteryTempC.map { String(format: "%.1f °C", $0) } ?? "--")
                        hairline
                        kvListRow("Adapter", snap.adapterWatts.map { "\($0) W" } ?? (snap.isExternalPower ? "AC Connected" : "Battery"))
                    }
                }

                SurfaceCard(padding: 0, cornerRadius: 14) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Platform & Drivers")
                            .font(.system(size: 12.5, weight: .semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                        hairline
                        kvListRow("Model", "Lenovo LOQ 15IAX9 (83GS)")
                        hairline
                        kvListRow("SMBIOS", snap.modelIdentifier)
                        hairline
                        kvListRow("Display", "\(snap.displayWidth)×\(snap.displayHeight) @ \(Int(snap.displayRefreshHz.rounded())) Hz")
                        hairline
                        kvListRow("IdeaVPC", snap.ideaVPCConnected ? "Connected" : "Offline")
                        hairline
                        kvListRow("AppleSMC", snap.cpuPackageTempC != nil ? "Active" : "Unavailable")
                        hairline
                        kvListRow("NVRM", snap.nvrmVersion.map { "HighDelay v\($0)" } ?? "Offline")
                        hairline
                        kvListRow("SpeedShiftEPP", snap.eppVersion.map { "v\($0)" } ?? "Offline")
                        hairline
                        kvListRow("Uptime", formatUptime(snap.uptimeSeconds))
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                let avail = snap.features.filter(\.available).count
                sectionTitle("Firmware Capabilities (\(avail) Supported · \(snap.features.count - avail) Unavailable)")

                SurfaceCard(padding: 12, cornerRadius: 14) {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(snap.features) { feat in
                            HStack(spacing: 7) {
                                Circle()
                                    .fill(feat.available ? Color(nsColor: .systemGreen).opacity(0.85) : Color.primary.opacity(0.16))
                                    .frame(width: 6, height: 6)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(feat.name)
                                        .font(.system(size: 11.5, weight: feat.available ? .medium : .regular))
                                        .foregroundStyle(feat.available ? .primary : .secondary)
                                        .lineLimit(1)
                                    Text(feat.backend)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(.tertiary)
                                        .lineLimit(1)
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                        }
                    }
                }
            }
        }
    }

    // MARK: Shared Minimal Components

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.leading, 2)
    }

    private var hairline: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.08))
            .frame(height: 0.6)
            .padding(.leading, 14)
    }

    private func groupedSwitchRow(
        icon: String,
        title: String,
        subtitle: String,
        isOn: Binding<Bool>,
        busy: Bool
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.primary)
                .frame(width: 28, height: 28)
                .background(Color.primary.opacity(0.065), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

            VStack(alignment: .leading, spacing: 1.5) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if busy {
                ProgressView().controlSize(.small).frame(width: 38)
            } else {
                Toggle("", isOn: isOn)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
                    .disabled(!snap.ideaVPCConnected)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func kvListRow(_ key: String, _ value: String) -> some View {
        HStack {
            Text(key)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7.5)
    }

    private func compactStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func thermalBarTint(_ c: Double) -> Color {
        if c >= 85 { return Color(nsColor: .systemRed) }
        if c >= 72 { return Color(nsColor: .systemOrange) }
        return Color.primary.opacity(0.68)
    }

    private func formatUptime(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        let d = total / 86400
        let h = (total % 86400) / 3600
        let m = (total % 3600) / 60
        if d > 0 { return "\(d)d \(h)h \(m)m" }
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }
}

// MARK: - Minimal Apple Control-Center Menu Bar Popover

struct MenuBarPopoverView: View {
    @ObservedObject var store: TelemetryStore
    var openMainWindow: () -> Void
    var quitApp: () -> Void

    private var snap: TelemetrySnapshot { store.snapshot }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("LOQ Vantage")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                HStack(spacing: 5) {
                    Circle().fill(store.displayedThermalMode.dotColor).frame(width: 6.5, height: 6.5)
                    Text(store.displayedThermalMode.title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }

            // Quiet 3-metric strip
            HStack(spacing: 0) {
                popoverMetric("CPU", snap.cpuPackageTempC.map { String(format: "%.0f°C", $0) } ?? "--")
                Divider().frame(height: 22).opacity(0.25)
                popoverMetric("GPU", snap.gpuTempC.map { String(format: "%.0f°C", $0) } ?? "--")
                Divider().frame(height: 22).opacity(0.25)
                popoverMetric("BAT", "\(snap.batteryPercent)%")
            }
            .padding(.vertical, 7)
            .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            // Segmented Thermal Mode Selector (4 Modes including Custom)
            HStack(spacing: 3) {
                ForEach(ThermalMode.allModes) { mode in
                    let active = store.displayedThermalMode == mode
                    Button {
                        if mode == .custom {
                            store.applyCustomProfile()
                        } else {
                            store.selectThermalMode(mode)
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(active ? mode.dotColor : Color.primary.opacity(0.22))
                                .frame(width: 5.5, height: 5.5)
                            Text(mode == .performance ? "Perf" : mode.title)
                                .font(.system(size: 10.5, weight: active ? .semibold : .regular))
                                .foregroundStyle(active ? .primary : .secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(active ? Color(nsColor: .controlBackgroundColor) : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            Divider().opacity(0.25)

            VStack(spacing: 6) {
                popoverSwitch("Conservation 80%", isOn: Binding(get: { snap.conservationMode }, set: { store.setConservationMode($0) }))
                popoverSwitch("Rapid Charge", isOn: Binding(get: { snap.rapidChargeMode }, set: { store.setRapidChargeMode($0) }))
                popoverSwitch("Fn-Lock", isOn: Binding(get: { snap.fnlockMode }, set: { store.setFnlockMode($0) }))
                popoverSwitch("Touchpad Lock", isOn: Binding(get: { snap.touchpadLock }, set: { store.setTouchpadLock($0) }))
                popoverSwitch("Win-Key Lock", isOn: Binding(get: { snap.winKeyLock }, set: { store.setWinKeyLock($0) }))
            }

            Divider().opacity(0.25)

            HStack {
                Button("Open Dashboard") {
                    openMainWindow()
                }
                .controlSize(.small)

                Spacer()

                Button("Quit") {
                    quitApp()
                }
                .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 276)
    }

    private func popoverMetric(_ label: String, _ val: String) -> some View {
        VStack(spacing: 1) {
            Text(label)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(.secondary)
            Text(val)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity)
    }

    private func popoverSwitch(_ title: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
            Spacer()
            Toggle("", isOn: isOn)
                .toggleStyle(.switch)
                .controlSize(.mini)
                .labelsHidden()
        }
    }
}
