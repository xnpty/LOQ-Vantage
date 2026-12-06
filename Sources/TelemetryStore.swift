import Foundation
import Combine
import AppKit

struct HistoryPoint: Identifiable, Sendable {
    let id = UUID()
    let timestamp: Date
    let value: Double
}

enum ChargePolicy: String, CaseIterable, Codable, Identifiable, Sendable {
    case conservation = "80% Cap"
    case standard = "Standard"
    case rapid = "Rapid"
    var id: String { rawValue }
}

struct CustomProfile: Codable, Equatable, Sendable {
    /// 255 = Keep Firmware EC Custom (Fn+Q), 1 = Quiet, 2 = Balanced, 3 = Performance
    var baseThermalRaw: Int = 255
    var chargePolicy: ChargePolicy = .conservation
    var fnLock: Bool = false
    var touchpadLock: Bool = false
    var winKeyLock: Bool = false
    var applyBrightness: Bool = false
    var targetBrightness: Double = 0.80

    static let defaultsKey = "loqvantage.customProfile.v1"

    static func load() -> CustomProfile {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let decoded = try? JSONDecoder().decode(CustomProfile.self, from: data) else {
            return CustomProfile()
        }
        return decoded
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: CustomProfile.defaultsKey)
        }
    }
}

@MainActor
final class TelemetryStore: ObservableObject {
    @Published private(set) var snapshot: TelemetrySnapshot = .empty
    @Published private(set) var cpuTempHistory: [Double] = []
    @Published private(set) var gpuTempHistory: [Double] = []
    @Published private(set) var cpuPowerHistory: [Double] = []
    @Published private(set) var gpuLoadHistory: [Double] = []
    @Published private(set) var cpuLoadHistory: [Double] = []

    @Published var brightnessSlider: Double = 1.0
    @Published var language: AppLanguage = AppLanguage.load() {
        didSet { language.save() }
    }
    @Published var pl1SliderW: Double = 45.0
    @Published var pl2SliderW: Double = 80.0
    @Published var customProfile: CustomProfile = CustomProfile.load() {
        didSet { customProfile.save() }
    }
    @Published var isCustomSelected: Bool = false
    @Published private(set) var isPolling: Bool = false
    @Published private(set) var busyControls: Set<String> = []
    @Published var toastMessage: String?
    @Published var toastIsError: Bool = false

    private var hasInitializedMode = false
    private var isDraggingPower = false

    var l10n: L10n { L10n(lang: language) }

    private let bridge = HardwareBridge()
    private let workerQueue = DispatchQueue(label: "com.loqvantage.telemetry", qos: .utility)
    private var timer: DispatchSourceTimer?
    private var toastTask: Task<Void, Never>?
    private var isDraggingBrightness = false
    private let maxHistory = 60

    init() {
        NotificationCenter.default.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshOnce()
            }
        }
    }

    // MARK: Zero-Stutter Lifecycle (0% CPU & 0 IOKit calls when hidden!)

    func startPolling() {
        guard timer == nil else { return }
        isPolling = true
        refreshOnce()

        let t = DispatchSource.makeTimerSource(queue: workerQueue)
        t.schedule(deadline: .now() + 1.5, repeating: 1.5, leeway: .milliseconds(150))
        t.setEventHandler { [weak self] in
            guard let self else { return }
            let snap = self.bridge.readSnapshot()
            Task { @MainActor [weak self] in
                self?.ingest(snap)
            }
        }
        t.resume()
        timer = t
    }

    func stopPolling() {
        timer?.cancel()
        timer = nil
        isPolling = false
    }

    func refreshOnce() {
        workerQueue.async { [weak self] in
            guard let self else { return }
            let snap = self.bridge.readSnapshot()
            Task { @MainActor [weak self] in
                self?.ingest(snap)
            }
        }
    }

    private func ingest(_ snap: TelemetrySnapshot) {
        self.snapshot = snap
        if !hasInitializedMode && snap.ideaVPCConnected {
            hasInitializedMode = true
            if snap.smartFanMode == .custom {
                self.isCustomSelected = true
            }
        }
        if !isDraggingBrightness, let b = snap.displayBrightness {
            self.brightnessSlider = b
        }
        if !isDraggingPower {
            if let s = snap.cpuSustainedPowerW { self.pl1SliderW = Double(s) }
            if let b = snap.cpuBoostPowerW { self.pl2SliderW = Double(b) }
        }
        if let t = snap.cpuPackageTempC { appendHistory(&cpuTempHistory, value: t) }
        if let gt = snap.gpuTempC { appendHistory(&gpuTempHistory, value: gt) }
        if let w = snap.cpuPackageWatts { appendHistory(&cpuPowerHistory, value: w) }
        if let gl = snap.gpuCoreUtilPct { appendHistory(&gpuLoadHistory, value: Double(gl)) }
        appendHistory(&cpuLoadHistory, value: snap.cpuTotalLoadPct)
    }

    var displayedThermalMode: ThermalMode {
        if isCustomSelected || snapshot.smartFanMode == .custom {
            return .custom
        }
        return snapshot.smartFanMode
    }

    private func appendHistory(_ arr: inout [Double], value: Double) {
        arr.append(value)
        if arr.count > maxHistory {
            arr.removeFirst(arr.count - maxHistory)
        }
    }

    private func showToast(_ message: String, isError: Bool = false) {
        toastTask?.cancel()
        toastMessage = message
        toastIsError = isError
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                self?.toastMessage = nil
            }
        }
    }

    // MARK: Verified Hardware Actions

    func selectThermalMode(_ mode: ThermalMode) {
        if mode == .custom {
            isCustomSelected = true
            // Try switching EC directly to 255 (Purple LED Custom via LOQVantageSMC.kext)
            if snapshot.smartFanRaw != 255 {
                setThermalMode(.custom, silentUnsupported: true)
            }
            return
        }
        isCustomSelected = false
        setThermalMode(mode)
    }

    func setPowerSlidersDragging(_ dragging: Bool) {
        isDraggingPower = dragging
    }

    func applyCPUPowerLimits() {
        let key = "CPUPower"
        guard !busyControls.contains(key) else { return }
        busyControls.insert(key)

        let snapNow = snapshot
        let pl1Target: Int? = snapNow.cpuSustainedRange.map { r in
            let raw = Int(pl1SliderW.rounded())
            let clamped = max(r.min, min(r.max, raw))
            return r.min + ((clamped - r.min) / r.step) * r.step
        }
        let pl2Target: Int? = snapNow.cpuBoostRange.map { r in
            let raw = Int(pl2SliderW.rounded())
            let clamped = max(r.min, min(r.max, raw))
            return r.min + ((clamped - r.min) / r.step) * r.step
        }

        workerQueue.async { [weak self] in
            guard let self else { return }
            var errs: [String] = []
            if let pl1 = pl1Target {
                let r = self.bridge.setCPUSustainedPower(pl1)
                if !r.success { errs.append("PL1: \(r.message)") }
            }
            if let pl2 = pl2Target {
                let r = self.bridge.setCPUBoostPower(pl2)
                if !r.success { errs.append("PL2: \(r.message)") }
            }
            let snap = self.bridge.readSnapshot()
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.busyControls.remove(key)
                self.isDraggingPower = false
                self.ingest(snap)
                if errs.isEmpty {
                    let s1 = snap.cpuSustainedPowerW.map { "\($0)W" } ?? "--"
                    let s2 = snap.cpuBoostPowerW.map { "\($0)W" } ?? "--"
                    self.showToast(self.l10n.t("CPU Power → PL1 \(s1) / PL2 \(s2)", "Công suất CPU → PL1 \(s1) / PL2 \(s2)"))
                } else {
                    self.showToast(errs.first ?? "CPU Power error", isError: true)
                }
            }
        }
    }

    func resetCPUPowerLimits() {
        let key = "CPUPower"
        guard !busyControls.contains(key) else { return }
        busyControls.insert(key)
        workerQueue.async { [weak self] in
            guard let self else { return }
            let r = self.bridge.resetCPUPowerLimits()
            let snap = self.bridge.readSnapshot()
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.busyControls.remove(key)
                self.isDraggingPower = false
                self.ingest(snap)
                if r.success {
                    self.showToast(self.l10n.t("CPU power limits restored to defaults", "Đã khôi phục công suất CPU mặc định"))
                } else {
                    self.showToast("Reset: \(r.message)", isError: true)
                }
            }
        }
    }

    func captureCurrentIntoCustom() {
        let s = snapshot
        var p = customProfile
        p.baseThermalRaw = s.smartFanRaw ?? 255
        if s.conservationMode {
            p.chargePolicy = .conservation
        } else if s.rapidChargeMode {
            p.chargePolicy = .rapid
        } else {
            p.chargePolicy = .standard
        }
        p.fnLock = s.fnlockMode
        p.touchpadLock = s.touchpadLock
        p.winKeyLock = s.winKeyLock
        if let b = s.displayBrightness {
            p.targetBrightness = b
        }
        customProfile = p
        showToast(l10n.t("Captured current hardware state into Custom", "Đã lưu trạng thái phần cứng hiện tại vào Custom"))
    }

    func applyCustomProfile() {
        let key = "CustomProfile"
        guard !busyControls.contains(key) else { return }
        busyControls.insert(key)
        isCustomSelected = true
        let profile = customProfile

        workerQueue.async { [weak self] in
            guard let self else { return }
            var errors: [String] = []

            // 1. Base fan curve (supports 1/2/3 AND 255 with LOQVantageSMC.kext!)
            if let baseMode = ThermalMode(rawValue: profile.baseThermalRaw) {
                let r = self.bridge.setSmartFanMode(baseMode)
                if !r.success && baseMode != .custom {
                    errors.append("Fan: \(r.message)")
                } else if !r.success && baseMode == .custom && self.bridge.readSnapshot().smartFanRaw != 255 {
                    errors.append("EC 255: Reboot with LOQVantageSMC.kext or press Fn+Q")
                }
            }

            // 2. Battery charge policy (respects Lenovo EC mutual exclusion)
            let cur = self.bridge.readSnapshot()
            switch profile.chargePolicy {
            case .conservation:
                if cur.rapidChargeMode { _ = self.bridge.setRapidChargeMode(false) }
                let r = self.bridge.setConservationMode(true)
                if !r.success { errors.append("Conservation: \(r.message)") }
            case .rapid:
                if cur.conservationMode { _ = self.bridge.setConservationMode(false) }
                let r = self.bridge.setRapidChargeMode(true)
                if !r.success { errors.append("Rapid: \(r.message)") }
            case .standard:
                if cur.conservationMode { _ = self.bridge.setConservationMode(false) }
                if cur.rapidChargeMode { _ = self.bridge.setRapidChargeMode(false) }
            }

            // 3. Input locks
            let fnR = self.bridge.setFnlockMode(profile.fnLock)
            if !fnR.success { errors.append("FnLock: \(fnR.message)") }

            let tpR = self.bridge.setTouchpadLock(profile.touchpadLock)
            if !tpR.success { errors.append("Touchpad: \(tpR.message)") }

            let wkR = self.bridge.setWinKeyLock(profile.winKeyLock)
            if !wkR.success { errors.append("WinKey: \(wkR.message)") }

            // 4. Optional target brightness
            if profile.applyBrightness {
                self.bridge.setDisplayBrightness(profile.targetBrightness)
            }

            let snap = self.bridge.readSnapshot()
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.busyControls.remove(key)
                self.ingest(snap)
                if errors.isEmpty {
                    self.showToast(self.l10n.t("Custom Profile applied", "Đã áp dụng cấu hình Tùy chỉnh"))
                } else {
                    self.showToast(errors.first ?? "Partial apply", isError: true)
                }
            }
        }
    }

    func setThermalMode(_ mode: ThermalMode, silentUnsupported: Bool = false) {
        let key = "SmartFanMode"
        guard !busyControls.contains(key) else { return }
        busyControls.insert(key)
        workerQueue.async { [weak self] in
            guard let self else { return }
            let res = self.bridge.setSmartFanMode(mode)
            let snap = self.bridge.readSnapshot()
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.busyControls.remove(key)
                self.ingest(snap)
                if res.success {
                    self.showToast("\(self.l10n.t("Thermal Mode", "Chế độ nhiệt")) → \(self.l10n.modeTitle(mode))")
                } else if silentUnsupported && mode == .custom {
                    self.showToast(
                        self.l10n.t("EC 255 requires LOQVantageSMC.kext (reboot) or Fn+Q",
                                    "Đèn tím EC 255 cần khởi động lại với LOQVantageSMC.kext (hoặc bấm Fn+Q)"),
                        isError: true
                    )
                } else {
                    self.showToast("SmartFanMode: \(res.message)", isError: true)
                }
            }
        }
    }

    func setConservationMode(_ enabled: Bool) {
        let key = "ConservationMode"
        guard !busyControls.contains(key) else { return }
        busyControls.insert(key)
        workerQueue.async { [weak self] in
            guard let self else { return }
            // Lenovo EC makes Conservation Mode & Rapid Charge mutually exclusive
            if enabled && self.bridge.readSnapshot().rapidChargeMode {
                _ = self.bridge.setRapidChargeMode(false)
            }
            let res = self.bridge.setConservationMode(enabled)
            let snap = self.bridge.readSnapshot()
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.busyControls.remove(key)
                self.ingest(snap)
                if res.success {
                    self.showToast("Conservation 80% Cap → \(snap.conservationMode ? "ON" : "OFF")")
                } else {
                    self.showToast("Conservation Mode: \(res.message)", isError: true)
                }
            }
        }
    }

    func setRapidChargeMode(_ enabled: Bool) {
        let key = "RapidChargeMode"
        guard !busyControls.contains(key) else { return }
        busyControls.insert(key)
        workerQueue.async { [weak self] in
            guard let self else { return }
            if enabled && self.bridge.readSnapshot().conservationMode {
                _ = self.bridge.setConservationMode(false)
            }
            let res = self.bridge.setRapidChargeMode(enabled)
            let snap = self.bridge.readSnapshot()
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.busyControls.remove(key)
                self.ingest(snap)
                if res.success {
                    self.showToast("Rapid Charge → \(snap.rapidChargeMode ? "ON" : "OFF")")
                } else {
                    self.showToast("Rapid Charge: \(res.message)", isError: true)
                }
            }
        }
    }

    func setFnlockMode(_ enabled: Bool) {
        let key = "FnlockMode"
        guard !busyControls.contains(key) else { return }
        busyControls.insert(key)
        workerQueue.async { [weak self] in
            guard let self else { return }
            let res = self.bridge.setFnlockMode(enabled)
            let snap = self.bridge.readSnapshot()
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.busyControls.remove(key)
                self.ingest(snap)
                if res.success {
                    self.showToast("Fn-Lock → \(snap.fnlockMode ? "ON" : "OFF")")
                } else {
                    self.showToast("Fn-Lock: \(res.message)", isError: true)
                }
            }
        }
    }

    func setTouchpadLock(_ enabled: Bool) {
        let key = "TouchpadLock"
        guard !busyControls.contains(key) else { return }
        busyControls.insert(key)
        workerQueue.async { [weak self] in
            guard let self else { return }
            let res = self.bridge.setTouchpadLock(enabled)
            let snap = self.bridge.readSnapshot()
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.busyControls.remove(key)
                self.ingest(snap)
                if res.success {
                    self.showToast("Touchpad Lock → \(snap.touchpadLock ? "LOCKED" : "UNLOCKED")")
                } else {
                    self.showToast("Touchpad Lock: \(res.message)", isError: true)
                }
            }
        }
    }

    func setWinKeyLock(_ enabled: Bool) {
        let key = "WinKeyLock"
        guard !busyControls.contains(key) else { return }
        busyControls.insert(key)
        workerQueue.async { [weak self] in
            guard let self else { return }
            let res = self.bridge.setWinKeyLock(enabled)
            let snap = self.bridge.readSnapshot()
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.busyControls.remove(key)
                self.ingest(snap)
                if res.success {
                    self.showToast("Gaming Win-Key Lock → \(snap.winKeyLock ? "LOCKED" : "UNLOCKED")")
                } else {
                    self.showToast("Win-Key Lock: \(res.message)", isError: true)
                }
            }
        }
    }

    func updateBrightness(_ value: Double, editing: Bool) {
        isDraggingBrightness = editing
        brightnessSlider = value
        workerQueue.async { [weak self] in
            self?.bridge.setDisplayBrightness(value)
        }
    }
}
