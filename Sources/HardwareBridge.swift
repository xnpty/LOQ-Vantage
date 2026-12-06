import Foundation
import IOKit
import CoreGraphics
import Metal
import Darwin

// MARK: - Thermal Mode

enum ThermalMode: Int, CaseIterable, Identifiable, Sendable {
    case quiet = 1
    case balanced = 2
    case performance = 3
    case custom = 255

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .quiet: return "Quiet"
        case .balanced: return "Balanced"
        case .performance: return "Performance"
        case .custom: return "Custom"
        }
    }

    var subtitle: String {
        switch self {
        case .quiet: return "Silent"
        case .balanced: return "Adaptive"
        case .performance: return "Max Power"
        case .custom: return "User Profile"
        }
    }

    var sfSymbol: String {
        switch self {
        case .quiet: return "leaf.fill"
        case .balanced: return "dial.medium.fill"
        case .performance: return "flame.fill"
        case .custom: return "slider.horizontal.3"
        }
    }

    static var selectableModes: [ThermalMode] {
        [.quiet, .balanced, .performance]
    }

    static var allModes: [ThermalMode] {
        [.quiet, .balanced, .performance, .custom]
    }

    static func fromRaw(_ raw: Int?) -> ThermalMode {
        guard let raw else { return .custom }
        return ThermalMode(rawValue: raw) ?? .custom
    }
}

// MARK: - Telemetry Models

struct FeatureCapability: Identifiable, Sendable {
    let id: String
    let name: String
    let backend: String
    let available: Bool
    let reason: String
}

struct ControlWriteResult: Sendable {
    let success: Bool
    let property: String
    let statusHex: String
    let message: String
}

struct PowerLimitRange: Equatable, Sendable {
    let min: Int
    let max: Int
    let step: Int
}

struct TelemetrySnapshot: Sendable {
    let timestamp: Date
    let sampleLatencyMs: Double

    // CPU & SMC
    let cpuPackageTempC: Double?
    let cpuCoreTempsC: [Double]
    let cpuPackageWatts: Double?
    let cpuTotalLoadPct: Double
    let cpuCoreLoadsPct: [Double]
    let pThreadCount: Int
    let eThreadCount: Int

    // IntelSpeedShiftEPP
    let eppVersion: String?
    let eppTargetP: Int?
    let eppTargetE: Int?
    let eppPowerSource: String?
    let eppActiveThreads: Int?
    let eppDriftCorrections: Int?

    // GPU (NVAccel / NVRM / TGP)
    let gpuTempC: Double?
    let gpuCoreUtilPct: Int?
    let gpuDeviceUtilPct: Int?
    let gpuMemUtilPct: Int?
    let gpuVideoEnginePct: Int?
    let gpuVideoDecodePct: Int?
    let nvrmVersion: String?
    let nvrmDisplayInfo: String?
    let nvrmBarsInfo: String?
    let nvrmPMInfo: String?
    let tgpEnabled: Int?
    let tgpState: Int?
    let tgpAC: Int?
    let tgpApplies: Int?

    // Battery (AppleSmartBattery + IdeaVPC Battery 0)
    let batteryPercent: Int
    let batteryHealthPct: Double
    let batteryCurrentMah: Int
    let batteryMaxMah: Int
    let batteryDesignMah: Int
    let batteryCycleCount: Int
    let batteryVoltageV: Double
    let batteryAmperageA: Double
    let batteryPowerW: Double
    let batteryTempC: Double?
    let isExternalPower: Bool
    let isCharging: Bool
    let isFullyCharged: Bool
    let timeRemainingMin: Int?
    let adapterWatts: Int?
    let batteryManufactureDate: String?
    let batteryID: String?

    // IdeaVPC Controls (6 Verified Hardware Controls)
    let ideaVPCConnected: Bool
    let smartFanMode: ThermalMode
    let smartFanRaw: Int?
    let conservationMode: Bool
    let rapidChargeMode: Bool
    let fnlockMode: Bool
    let touchpadLock: Bool
    let winKeyLock: Bool
    let lastControlProperty: String?
    let lastControlStatus: Int?
    let lastControlReason: String?
    let features: [FeatureCapability]

    // WMI CPU Power Limits (ReYogaSMC / LOQVantageSMC with -reycpupower)
    let cpuPowerAccessEnabled: Bool
    let cpuPowerModified: Bool
    let cpuSustainedPowerW: Int?
    let cpuBoostPowerW: Int?
    let cpuSustainedRange: PowerLimitRange?
    let cpuBoostRange: PowerLimitRange?
    let ideaVPCDriverBundle: String?

    // Display
    let displayWidth: Int
    let displayHeight: Int
    let displayRefreshHz: Double
    let displayBrightness: Double?
    let canChangeBrightness: Bool

    // Host & Dynamically Detected Hardware Identity (Zero Hardcoding!)
    let modelIdentifier: String
    let machineDisplayName: String
    let cpuFullName: String
    let cpuShortName: String
    let cpuChipCode: String
    let logicalCPUCount: Int
    let hasHybridTopology: Bool
    let gpuFullName: String
    let gpuShortName: String
    let gpuVRAMGB: Int?
    let gpuAcceleratorClass: String
    let osVersionString: String
    let uptimeSeconds: TimeInterval

    var gpuDisplayLabel: String {
        if let gb = gpuVRAMGB, gb > 0 {
            return "\(gpuShortName) \(gb) GB"
        }
        return gpuShortName
    }

    var resolutionLabel: String {
        String(format: "%d×%d @ %d Hz", displayWidth, displayHeight, Int(displayRefreshHz.rounded()))
    }

    static let empty = TelemetrySnapshot(
        timestamp: Date(),
        sampleLatencyMs: 0,
        cpuPackageTempC: nil,
        cpuCoreTempsC: [],
        cpuPackageWatts: nil,
        cpuTotalLoadPct: 0,
        cpuCoreLoadsPct: Array(repeating: 0, count: 12),
        pThreadCount: 8,
        eThreadCount: 4,
        eppVersion: nil,
        eppTargetP: nil,
        eppTargetE: nil,
        eppPowerSource: nil,
        eppActiveThreads: nil,
        eppDriftCorrections: nil,
        gpuTempC: nil,
        gpuCoreUtilPct: nil,
        gpuDeviceUtilPct: nil,
        gpuMemUtilPct: nil,
        gpuVideoEnginePct: nil,
        gpuVideoDecodePct: nil,
        nvrmVersion: nil,
        nvrmDisplayInfo: nil,
        nvrmBarsInfo: nil,
        nvrmPMInfo: nil,
        tgpEnabled: nil,
        tgpState: nil,
        tgpAC: nil,
        tgpApplies: nil,
        batteryPercent: 0,
        batteryHealthPct: 0,
        batteryCurrentMah: 0,
        batteryMaxMah: 0,
        batteryDesignMah: 0,
        batteryCycleCount: 0,
        batteryVoltageV: 0,
        batteryAmperageA: 0,
        batteryPowerW: 0,
        batteryTempC: nil,
        isExternalPower: false,
        isCharging: false,
        isFullyCharged: false,
        timeRemainingMin: nil,
        adapterWatts: nil,
        batteryManufactureDate: nil,
        batteryID: nil,
        ideaVPCConnected: false,
        smartFanMode: .custom,
        smartFanRaw: nil,
        conservationMode: false,
        rapidChargeMode: false,
        fnlockMode: false,
        touchpadLock: false,
        winKeyLock: false,
        lastControlProperty: nil,
        lastControlStatus: nil,
        lastControlReason: nil,
        features: [],
        cpuPowerAccessEnabled: false,
        cpuPowerModified: false,
        cpuSustainedPowerW: nil,
        cpuBoostPowerW: nil,
        cpuSustainedRange: nil,
        cpuBoostRange: nil,
        ideaVPCDriverBundle: nil,
        displayWidth: 1920,
        displayHeight: 1080,
        displayRefreshHz: 144,
        displayBrightness: nil,
        canChangeBrightness: false,
        modelIdentifier: "Mac",
        machineDisplayName: "Lenovo",
        cpuFullName: "CPU",
        cpuShortName: "CPU",
        cpuChipCode: "CPU",
        logicalCPUCount: ProcessInfo.processInfo.processorCount,
        hasHybridTopology: false,
        gpuFullName: "GPU",
        gpuShortName: "GPU",
        gpuVRAMGB: nil,
        gpuAcceleratorClass: "IOAccelerator",
        osVersionString: ProcessInfo.processInfo.operatingSystemVersionString,
        uptimeSeconds: ProcessInfo.processInfo.systemUptime
    )
}

// MARK: - AppleSMC Direct IOKit Client (~0.05ms, Zero-Sudo, Exact 80-Byte ABI)

private struct SMCKeyInfo {
    let dataSize: UInt32
    let dataType: UInt32
}

final class AppleSMCClient {
    private var conn: io_connect_t = 0
    private var keyInfoCache: [UInt32: SMCKeyInfo] = [:]

    init() {
        open()
    }

    deinit {
        if conn != 0 {
            IOServiceClose(conn)
            conn = 0
        }
    }

    private func open() {
        guard conn == 0 else { return }
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        guard service != 0 else { return }
        defer { IOObjectRelease(service) }
        var c: io_connect_t = 0
        if IOServiceOpen(service, mach_task_self_, 0, &c) == kIOReturnSuccess {
            conn = c
        }
    }

    private func fourCC(_ s: String) -> UInt32 {
        var result: UInt32 = 0
        for b in s.utf8.prefix(4) {
            result = (result << 8) | UInt32(b)
        }
        return result
    }

    private func writeLE32(_ buf: inout [UInt8], offset: Int, value: UInt32) {
        buf[offset] = UInt8(value & 0xFF)
        buf[offset + 1] = UInt8((value >> 8) & 0xFF)
        buf[offset + 2] = UInt8((value >> 16) & 0xFF)
        buf[offset + 3] = UInt8((value >> 24) & 0xFF)
    }

    private func readLE32(_ buf: [UInt8], offset: Int) -> UInt32 {
        UInt32(buf[offset])
            | (UInt32(buf[offset + 1]) << 8)
            | (UInt32(buf[offset + 2]) << 16)
            | (UInt32(buf[offset + 3]) << 24)
    }

    private func callSMC(_ input: [UInt8]) -> [UInt8]? {
        if conn == 0 { open() }
        guard conn != 0 else { return nil }
        var output = [UInt8](repeating: 0, count: 80)
        var outSize = 80
        let kr = input.withUnsafeBytes { inPtr in
            output.withUnsafeMutableBytes { outPtr in
                IOConnectCallStructMethod(
                    conn,
                    2,
                    inPtr.baseAddress,
                    80,
                    outPtr.baseAddress,
                    &outSize
                )
            }
        }
        guard kr == kIOReturnSuccess, output[40] == 0 else { return nil }
        return output
    }

    private func getKeyInfo(_ keyCode: UInt32) -> SMCKeyInfo? {
        if let cached = keyInfoCache[keyCode] {
            return cached
        }
        var inp = [UInt8](repeating: 0, count: 80)
        writeLE32(&inp, offset: 0, value: keyCode)
        inp[42] = 9 // kSMCGetKeyInfo
        guard let out = callSMC(inp) else { return nil }
        let dsz = readLE32(out, offset: 28)
        let dt = readLE32(out, offset: 32)
        guard dsz > 0 else { return nil }
        let info = SMCKeyInfo(dataSize: dsz, dataType: dt)
        keyInfoCache[keyCode] = info
        return info
    }

    func readValue(_ key: String) -> Double? {
        let code = fourCC(key)
        guard let info = getKeyInfo(code) else { return nil }
        var inp = [UInt8](repeating: 0, count: 80)
        writeLE32(&inp, offset: 0, value: code)
        writeLE32(&inp, offset: 28, value: info.dataSize)
        inp[42] = 5 // kSMCReadKey
        guard let out = callSMC(inp) else { return nil }

        let b0 = out[48]
        let b1 = out[49]
        let b2 = out[50]
        let b3 = out[51]

        let dt = info.dataType
        // sp78: signed fixed-point 1.7.8
        if dt == fourCC("sp78") && info.dataSize >= 2 {
            let raw = Int16(bitPattern: (UInt16(b0) << 8) | UInt16(b1))
            return Double(raw) / 256.0
        }
        // sp96: signed fixed-point 1.9.6
        if dt == fourCC("sp96") && info.dataSize >= 2 {
            let raw = Int16(bitPattern: (UInt16(b0) << 8) | UInt16(b1))
            return Double(raw) / 64.0
        }
        // sp87: signed fixed-point 1.8.7
        if dt == fourCC("sp87") && info.dataSize >= 2 {
            let raw = Int16(bitPattern: (UInt16(b0) << 8) | UInt16(b1))
            return Double(raw) / 128.0
        }
        // fpe2: unsigned fixed-point 14.2
        if dt == fourCC("fpe2") && info.dataSize >= 2 {
            let raw = (UInt16(b0) << 8) | UInt16(b1)
            return Double(raw) / 4.0
        }
        // flt : IEEE 754 float32 (little-endian on x86_64)
        if dt == fourCC("flt ") && info.dataSize >= 4 {
            let bits = UInt32(b0) | (UInt32(b1) << 8) | (UInt32(b2) << 16) | (UInt32(b3) << 24)
            return Double(Float(bitPattern: bits))
        }
        if dt == fourCC("ui16") && info.dataSize >= 2 {
            return Double((UInt16(b0) << 8) | UInt16(b1))
        }
        if dt == fourCC("ui8 ") && info.dataSize >= 1 {
            return Double(b0)
        }
        return nil
    }
}

// MARK: - DisplayServices Dynamic Bridge (Brightness Control)

final class DisplayBridge {
    private typealias GetBrightnessFn = @convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32
    private typealias SetBrightnessFn = @convention(c) (UInt32, Float) -> Int32
    private typealias CanChangeFn = @convention(c) (UInt32) -> Bool

    private var handle: UnsafeMutableRawPointer?
    private var getFn: GetBrightnessFn?
    private var setFn: SetBrightnessFn?
    private var canFn: CanChangeFn?

    init() {
        let path = "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices"
        if let h = dlopen(path, RTLD_LAZY) {
            handle = h
            if let sym = dlsym(h, "DisplayServicesGetBrightness") {
                getFn = unsafeBitCast(sym, to: GetBrightnessFn.self)
            }
            if let sym = dlsym(h, "DisplayServicesSetBrightness") {
                setFn = unsafeBitCast(sym, to: SetBrightnessFn.self)
            }
            if let sym = dlsym(h, "DisplayServicesCanChangeBrightness") {
                canFn = unsafeBitCast(sym, to: CanChangeFn.self)
            }
        }
    }

    deinit {
        if let h = handle {
            dlclose(h)
        }
    }

    func mainDisplayInfo() -> (width: Int, height: Int, refreshHz: Double, brightness: Double?, canChange: Bool) {
        let did = CGMainDisplayID()
        var w = 1920
        var h = 1080
        var hz = 60.0
        if let mode = CGDisplayCopyDisplayMode(did) {
            w = mode.width
            h = mode.height
            hz = mode.refreshRate > 0 ? mode.refreshRate : 60.0
        }
        var brightness: Double?
        if let getFn {
            var val: Float = -1
            if getFn(did, &val) == 0, val >= 0, val <= 1 {
                brightness = Double(val)
            }
        }
        let canChange = canFn?(did) ?? (brightness != nil)
        return (w, h, hz, brightness, canChange)
    }

    @discardableResult
    func setBrightness(_ value: Double) -> Bool {
        guard let setFn else { return false }
        let clamped = Float(max(0.0, min(1.0, value)))
        return setFn(CGMainDisplayID(), clamped) == 0
    }
}

// MARK: - Mach Per-Core CPU Monitor (0.01ms, Zero Allocations Leak)

final class MachCPUMonitor {
    private var prevTicks: [(user: UInt32, sys: UInt32, idle: UInt32, nice: UInt32)] = []

    func sample() -> (totalPct: Double, perCorePct: [Double]) {
        var numCPUs: natural_t = 0
        var cpuInfo: processor_info_array_t?
        var numCPUInfo: mach_msg_type_number_t = 0

        let kr = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &numCPUs,
            &cpuInfo,
            &numCPUInfo
        )
        guard kr == KERN_SUCCESS, let info = cpuInfo else {
            return (0, [])
        }
        defer {
            let byteCount = vm_size_t(numCPUInfo) * vm_size_t(MemoryLayout<integer_t>.stride)
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info), byteCount)
        }

        let count = Int(numCPUs)
        var current: [(user: UInt32, sys: UInt32, idle: UInt32, nice: UInt32)] = []
        current.reserveCapacity(count)

        let stride = Int(CPU_STATE_MAX)
        for i in 0..<count {
            let base = i * stride
            let u = UInt32(bitPattern: info[base + Int(CPU_STATE_USER)])
            let s = UInt32(bitPattern: info[base + Int(CPU_STATE_SYSTEM)])
            let id = UInt32(bitPattern: info[base + Int(CPU_STATE_IDLE)])
            let n = UInt32(bitPattern: info[base + Int(CPU_STATE_NICE)])
            current.append((u, s, id, n))
        }

        defer { prevTicks = current }
        guard prevTicks.count == count else {
            return (0, Array(repeating: 0, count: count))
        }

        var perCore: [Double] = []
        perCore.reserveCapacity(count)
        var totalActive: Double = 0
        var totalAll: Double = 0

        for i in 0..<count {
            let du = Double(current[i].user &- prevTicks[i].user)
            let ds = Double(current[i].sys &- prevTicks[i].sys)
            let di = Double(current[i].idle &- prevTicks[i].idle)
            let dn = Double(current[i].nice &- prevTicks[i].nice)
            let active = du + ds + dn
            let total = active + di
            totalActive += active
            totalAll += total
            let pct = total > 0 ? (active / total) * 100.0 : 0.0
            perCore.append(min(100, max(0, pct)))
        }

        let overall = totalAll > 0 ? (totalActive / totalAll) * 100.0 : 0.0
        return (min(100, max(0, overall)), perCore)
    }
}

// MARK: - Unified Direct Hardware Bridge (Zero Subprocesses!)

final class HardwareBridge {
    private let smc = AppleSMCClient()
    private let display = DisplayBridge()
    private let cpuMonitor = MachCPUMonitor()
    private var requestCounter: UInt32 = 100

    private let modelID: String
    private let cpuFullName: String
    private let cpuShortName: String
    private let cpuChipCode: String
    private let logicalCPUCount: Int
    private let gpuFullName: String
    private let gpuShortName: String
    private let gpuVRAMGB: Int?
    private let gpuAcceleratorClass: String
    private let osVersion: String

    init() {
        self.modelID = HardwareBridge.sysctlString("hw.model") ?? "Mac"
        self.osVersion = ProcessInfo.processInfo.operatingSystemVersionString
        self.logicalCPUCount = HardwareBridge.sysctlInt("hw.logicalcpu") ?? ProcessInfo.processInfo.processorCount

        let rawCPU = HardwareBridge.sysctlString("machdep.cpu.brand_string") ?? "Processor"
        let (shortCPU, chipCode) = HardwareBridge.formatCPUName(rawCPU)
        self.cpuFullName = rawCPU
        self.cpuShortName = shortCPU
        self.cpuChipCode = chipCode

        let gpuInfo = HardwareBridge.detectPrimaryGPU()
        self.gpuFullName = gpuInfo.fullName
        self.gpuShortName = gpuInfo.shortName
        self.gpuVRAMGB = gpuInfo.vramGB
        self.gpuAcceleratorClass = gpuInfo.accelClass
    }

    private static func formatCPUName(_ raw: String) -> (short: String, chip: String) {
        var s = raw
            .replacingOccurrences(of: "(R)", with: "")
            .replacingOccurrences(of: "(TM)", with: "")
            .replacingOccurrences(of: "Core ", with: "")
        // Strip leading "12th Gen ", "13th Gen ", "14th Gen ", etc.
        if let range = s.range(of: #"^\d+(st|nd|rd|th)\s+Gen\s+"#, options: .regularExpression) {
            s.removeSubrange(range)
        }
        // Strip trailing " @ 2.40GHz" or " CPU @ ..." or " with Radeon Graphics"
        if let range = s.range(of: #"\s+(CPU\s+)?@.*$"#, options: .regularExpression) {
            s.removeSubrange(range)
        }
        if let range = s.range(of: #"\s+w/\s+.*$|\s+with\s+.*$"#, options: .regularExpression) {
            s.removeSubrange(range)
        }
        if let range = s.range(of: #"\s+\d+-Core\s+Processor$"#, options: .regularExpression) {
            s.removeSubrange(range)
        }
        s = s.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        if s.isEmpty { s = "Processor" }

        // Compact chip code for sidebar (e.g. "i5-12450HX", "i7-13650HX", "Ryzen 7 7840HS")
        var chip = s
            .replacingOccurrences(of: "Intel ", with: "")
            .replacingOccurrences(of: "AMD ", with: "")
            .trimmingCharacters(in: .whitespaces)
        if chip.isEmpty { chip = s }
        return (s, chip)
    }

    private static func formatGPUShortName(_ raw: String) -> String {
        var s = raw
            .replacingOccurrences(of: "NVIDIA GeForce ", with: "")
            .replacingOccurrences(of: "NVIDIA ", with: "")
            .replacingOccurrences(of: "AMD Radeon ", with: "Radeon ")
            .replacingOccurrences(of: " Laptop GPU", with: "")
            .replacingOccurrences(of: " Graphics", with: "")
            .trimmingCharacters(in: .whitespaces)
        if s.isEmpty { s = raw }
        return s
    }

    private static func detectPrimaryGPU() -> (fullName: String, shortName: String, vramGB: Int?, accelClass: String) {
        var bestModel: String?
        var bestVRAMMB: Int?
        var bestAccelClass = "IOAccelerator"

        // 1. Scan IOAccelerator services to get active accelerator class (NVAccel, AMDRadeon*, Intel*, etc.)
        var accIter: io_iterator_t = 0
        if IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &accIter) == kIOReturnSuccess {
            defer { IOObjectRelease(accIter) }
            while case let svc = IOIteratorNext(accIter), svc != 0 {
                defer { IOObjectRelease(svc) }
                var clsBuf = [CChar](repeating: 0, count: 128)
                if IOObjectGetClass(svc, &clsBuf) == kIOReturnSuccess {
                    let cls = String(cString: clsBuf)
                    if bestAccelClass == "IOAccelerator" || cls.contains("NV") || cls.contains("AMD") {
                        bestAccelClass = cls
                    }
                }
            }
        }

        // 2. Scan IOPCIDevice entries for discrete/integrated display adapters ("VRAM,totalMB" or "model")
        var pciIter: io_iterator_t = 0
        if IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOPCIDevice"), &pciIter) == kIOReturnSuccess {
            defer { IOObjectRelease(pciIter) }
            while case let dev = IOIteratorNext(pciIter), dev != 0 {
                defer { IOObjectRelease(dev) }
                let vramProp = IORegistryEntryCreateCFProperty(dev, "VRAM,totalMB" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
                let classProp = IORegistryEntryCreateCFProperty(dev, "class-code" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Data
                let isDisplayClass: Bool = {
                    guard let d = classProp, d.count >= 3 else { return false }
                    // PCI base class 0x03 = Display Controller (little-endian byte 2)
                    return d[2] == 0x03
                }()
                guard vramProp != nil || isDisplayClass else { continue }

                let modelProp = IORegistryEntryCreateCFProperty(dev, "model" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
                var modelStr: String?
                if let s = modelProp as? String {
                    modelStr = s.trimmingCharacters(in: .controlCharacters.union(.whitespaces))
                } else if let d = modelProp as? Data {
                    modelStr = String(bytes: d, encoding: .utf8)?.trimmingCharacters(in: CharacterSet(charactersIn: "\0").union(.whitespaces))
                }

                var vramMB: Int?
                if let n = vramProp as? NSNumber {
                    vramMB = n.intValue
                } else if let d = vramProp as? Data, d.count >= 4 {
                    vramMB = Int(d.withUnsafeBytes { $0.load(as: UInt32.self) })
                }

                if let m = modelStr, !m.isEmpty {
                    // Prefer discrete GPU (larger VRAM or NVIDIA/AMD) over iGPU when both exist
                    let curScore = (vramMB ?? 0) + (m.contains("NVIDIA") || m.contains("RTX") || m.contains("Radeon") ? 100000 : 0)
                    let prevScore = (bestVRAMMB ?? 0) + ((bestModel?.contains("NVIDIA") == true || bestModel?.contains("RTX") == true || bestModel?.contains("Radeon") == true) ? 100000 : 0)
                    if bestModel == nil || curScore > prevScore {
                        bestModel = m
                        bestVRAMMB = vramMB
                    }
                }
            }
        }

        // 3. Fallback to Metal default GPU name if PCI scan didn't find model string
        if bestModel == nil, let mtl = MTLCreateSystemDefaultDevice() {
            bestModel = mtl.name
        }

        let full = bestModel ?? "GPU"
        let short = formatGPUShortName(full)
        let gb: Int? = bestVRAMMB.flatMap { mb in
            guard mb >= 512 else { return nil }
            return max(1, Int((Double(mb) / 1024.0).rounded()))
        }
        return (full, short, gb, bestAccelClass)
    }

    // MARK: IORegistry Helpers

    private func readServiceProperties(_ className: String) -> [String: Any]? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(className))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        var propsRef: Unmanaged<CFMutableDictionary>?
        let kr = IORegistryEntryCreateCFProperties(service, &propsRef, kCFAllocatorDefault, 0)
        guard kr == kIOReturnSuccess, let dict = propsRef?.takeRetainedValue() as? [String: Any] else {
            return nil
        }
        return dict
    }

    private func readSingleProperty(_ className: String, key: String) -> Any? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(className))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        return IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    }

    private static func sysctlInt(_ name: String) -> Int? {
        var val: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname(name, &val, &size, nil, 0) == 0 else { return nil }
        return Int(val)
    }

    private static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buf = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buf, &size, nil, 0) == 0 else { return nil }
        return String(cString: buf)
    }

    // MARK: Full Telemetry Snapshot (<1 ms total!)

    func readSnapshot() -> TelemetrySnapshot {
        let t0 = CFAbsoluteTimeGetCurrent()

        // 1. CPU Load (Mach) + SMC Temps/Power
        let (cpuTotal, cpuPerCore) = cpuMonitor.sample()
        let cpuPkgTemp = smc.readValue("TC0P") ?? smc.readValue("TC0D")
        let coreKeys = ["TC1C", "TC2C", "TC3C", "TC4C", "TC5C", "TC6C"]
        let coreTemps = coreKeys.compactMap { smc.readValue($0) }.filter { $0 > 1.0 && $0 < 120.0 }
        let cpuWatts = smc.readValue("PC0R") ?? smc.readValue("PCPC")

        // 2. IntelSpeedShiftEPP (optional — fallback to sysctl hw.logicalcpu on non-EPP systems)
        let eppProps = readServiceProperties("IntelSpeedShiftEPP")
        let eppVersion = eppProps?["Version"] as? String
        let hasHybrid = (eppProps?["HybridCPU"] as? Bool) ?? false
        let pThreads = (eppProps?["PThreads"] as? NSNumber)?.intValue ?? logicalCPUCount
        let eThreads = (eppProps?["EThreads"] as? NSNumber)?.intValue ?? 0
        let eppTargetP = (eppProps?["TargetPEPP"] as? NSNumber)?.intValue
        let eppTargetE = (eppProps?["TargetEEPP"] as? NSNumber)?.intValue
        let eppPowerSource = eppProps?["PowerSource"] as? String
        let eppActiveThreads = (eppProps?["EPBActiveThreads"] as? NSNumber)?.intValue
        let eppDrift = (eppProps?["DriftCorrections"] as? NSNumber)?.intValue

        // 3. Multi-Vendor GPU Telemetry (NVAccel / AMDRadeon / Intel via IOAccelerator + optional NVRM / TGP)
        let perfStats = (readSingleProperty("NVAccel", key: "PerformanceStatistics") as? [String: Any])
            ?? (readSingleProperty("IOAccelerator", key: "PerformanceStatistics") as? [String: Any])
        let gpuTemp: Double? = {
            if let n = perfStats?["Temperature(C)"] as? NSNumber {
                let v = n.doubleValue
                return (v > 0 && v < 120) ? v : nil
            }
            return nil
        }()
        let gpuCorePct = (perfStats?["GPU Core Utilization %"] as? NSNumber)?.intValue
        let gpuDevicePct = (perfStats?["Device Utilization %"] as? NSNumber)?.intValue
        let gpuMemPct = (perfStats?["GPU Memory Utilization %"] as? NSNumber)?.intValue
        let gpuVideoPct = (perfStats?["GPU Video Engine Utilization %"] as? NSNumber)?.intValue
        let gpuDecodePct = (perfStats?["GPU Video Decode Utilization %"] as? NSNumber)?.intValue

        let nvrmProps = readServiceProperties("NVRM")
        let nvrmVersion = nvrmProps?["nvrm-kext-version"] as? String
        let nvrmDisplay = nvrmProps?["nvrm-display"] as? String
        let nvrmBars = nvrmProps?["nvrm-bars"] as? String
        let nvrmPM = nvrmProps?["nvrm-pm"] as? String

        let tgpEnabled = HardwareBridge.sysctlInt("debug.nvrm_tgp_enable")
        let tgpState = HardwareBridge.sysctlInt("debug.nvrm_tgp_state")
        let tgpAC = HardwareBridge.sysctlInt("debug.nvrm_tgp_ac")
        let tgpApplies = HardwareBridge.sysctlInt("debug.nvrm_tgp_applies")

        // 4. Battery (AppleSmartBattery)
        let batProps = readServiceProperties("AppleSmartBattery")
        let currentCap = (batProps?["AppleRawCurrentCapacity"] as? NSNumber)?.intValue
            ?? (batProps?["CurrentCapacity"] as? NSNumber)?.intValue ?? 0
        let maxCap = (batProps?["MaxCapacity"] as? NSNumber)?.intValue
            ?? (batProps?["AppleRawMaxCapacity"] as? NSNumber)?.intValue ?? 0
        let designCap = (batProps?["DesignCapacity"] as? NSNumber)?.intValue ?? 0
        let batPct = (batProps?["CurrentCapacity"] as? NSNumber)?.intValue
            ?? (maxCap > 0 ? Int((Double(currentCap) / Double(maxCap) * 100.0).rounded()) : 0)
        // Note: on AppleSmartBattery, CurrentCapacity is often percentage (0..100) while AppleRawMaxCapacity is mAh
        let rawMax = (batProps?["AppleRawMaxCapacity"] as? NSNumber)?.intValue ?? maxCap
        let effectiveMax = rawMax > 100 ? rawMax : maxCap
        let effectivePct: Int = {
            if let soc = (batProps?["CurrentCapacity"] as? NSNumber)?.intValue, soc >= 0 && soc <= 100 && effectiveMax > 100 {
                return soc
            }
            if effectiveMax > 0 {
                return min(100, max(0, Int((Double(currentCap) / Double(effectiveMax) * 100.0).rounded())))
            }
            return min(100, max(0, batPct))
        }()
        let healthPct = designCap > 0 ? (Double(effectiveMax) / Double(designCap)) * 100.0 : 0.0
        let cycles = (batProps?["CycleCount"] as? NSNumber)?.intValue ?? 0
        let voltageMv = (batProps?["Voltage"] as? NSNumber)?.doubleValue ?? 0
        let voltageV = voltageMv / 1000.0
        let rawAmp = (batProps?["InstantAmperage"] as? NSNumber)?.int64Value
            ?? (batProps?["Amperage"] as? NSNumber)?.int64Value ?? 0
        // Handle unsigned 64-bit two's complement representation if reported by VirtualSMC
        let signedAmpMa = Int64(bitPattern: UInt64(bitPattern: rawAmp))
        let ampA = Double(signedAmpMa) / 1000.0
        let batWatts = voltageV * ampA

        let batTempC: Double? = {
            if let rawT = (batProps?["Temperature"] as? NSNumber)?.doubleValue, rawT > 0 {
                if rawT > 20000 {
                    return (rawT - 27315.0) / 100.0
                }
                if rawT > 150 {
                    return rawT / 100.0
                }
                return rawT
            }
            return nil
        }()

        let extConnected = (batProps?["ExternalConnected"] as? Bool) ?? false
        let isCharging = (batProps?["IsCharging"] as? Bool) ?? false
        let isFullyCharged = (batProps?["FullyCharged"] as? Bool) ?? false
        let rawTimeRem = (batProps?["TimeRemaining"] as? NSNumber)?.intValue
        let timeRem: Int? = (rawTimeRem != nil && rawTimeRem! > 0 && rawTimeRem! < 65000) ? rawTimeRem : nil
        let adapterWatts: Int? = {
            if let details = batProps?["AppleRawAdapterDetails"] as? [[String: Any]],
               let first = details.first,
               let w = (first["Watts"] as? NSNumber)?.intValue {
                return w
            }
            if let details = batProps?["AdapterDetails"] as? [String: Any],
               let w = (details["Watts"] as? NSNumber)?.intValue {
                return w
            }
            return nil
        }()

        // 5. IdeaVPC (ReYogaSMC 2.2.1)
        let vpcProps = readServiceProperties("IdeaVPC")
        let vpcConnected = vpcProps != nil
        let smartFanRaw = (vpcProps?["SmartFanMode"] as? NSNumber)?.intValue
        let conservation = (vpcProps?["ConservationMode"] as? Bool) ?? false
        let rapidCharge = (vpcProps?["RapidChargeMode"] as? Bool) ?? false
        let fnlock = (vpcProps?["FnlockMode"] as? Bool) ?? false
        let touchpadLock = ((vpcProps?["TouchpadLock"] as? NSNumber)?.intValue ?? 0) != 0
        let winKeyLock = ((vpcProps?["WinKeyLock"] as? NSNumber)?.intValue ?? 0) != 0

        let bat0 = vpcProps?["Battery 0"] as? [String: Any]
        let batMfgDate = bat0?["Manufacture date"] as? String
        let batID = bat0?["ID"] as? String

        let lastRes = vpcProps?["LastControlResult"] as? [String: Any]
        let lastProp = lastRes?["Property"] as? String
        let lastStatus = (lastRes?["Status"] as? NSNumber)?.intValue
        let lastReason = lastRes?["Reason"] as? String

        // WMI CPU Power Limits (-reycpupower)
        let cpuPowerAccess = (vpcProps?["CPUPowerAccessEnabled"] as? Bool) ?? false
        let cpuPowerModified = (vpcProps?["CPUPowerModified"] as? Bool) ?? false
        let cpuSustainedW = (vpcProps?["CPUSustainedPower"] as? NSNumber)?.intValue
        let cpuBoostW = (vpcProps?["CPUBoostPower"] as? NSNumber)?.intValue
        let rangesDict = vpcProps?["PowerLimitRanges"] as? [String: [String: Any]]
        func parseRange(_ key: String) -> PowerLimitRange? {
            guard let d = rangesDict?[key],
                  let mn = (d["Min"] as? NSNumber)?.intValue,
                  let mx = (d["Max"] as? NSNumber)?.intValue,
                  mx > mn else { return nil }
            let st = max(1, (d["Step"] as? NSNumber)?.intValue ?? 1)
            return PowerLimitRange(min: mn, max: mx, step: st)
        }
        let sustainedRange = parseRange("CPUSustainedPower")
        let boostRange = parseRange("CPUBoostPower")
        let driverBundle = (vpcProps?["CFBundleIdentifierKernel"] as? String)
            ?? (vpcProps?["CFBundleIdentifier"] as? String)
        let fwMachine = (vpcProps?["FirmwareMachineType"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let fwFamily = (vpcProps?["FirmwareBIOSFamily"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let machineName: String = {
            if !fwFamily.isEmpty && !fwMachine.isEmpty {
                return "Lenovo \(fwFamily) (\(fwMachine))"
            }
            if !fwMachine.isEmpty {
                return "Lenovo (\(fwMachine))"
            }
            return vpcConnected ? "Lenovo (\(modelID))" : modelID
        }()

        var features: [FeatureCapability] = []
        if let fdict = vpcProps?["FeatureStatus"] as? [String: [String: Any]] {
            for (k, v) in fdict {
                let avail = (v["Available"] as? Bool) ?? false
                let backend = (v["Backend"] as? String) ?? "Unknown"
                let reason = (v["Reason"] as? String) ?? ""
                features.append(FeatureCapability(id: k, name: k, backend: backend, available: avail, reason: reason))
            }
            features.sort {
                if $0.available != $1.available { return $0.available && !$1.available }
                return $0.name < $1.name
            }
        }

        // 6. Display
        let disp = display.mainDisplayInfo()

        let elapsedMs = (CFAbsoluteTimeGetCurrent() - t0) * 1000.0

        return TelemetrySnapshot(
            timestamp: Date(),
            sampleLatencyMs: elapsedMs,
            cpuPackageTempC: cpuPkgTemp,
            cpuCoreTempsC: coreTemps,
            cpuPackageWatts: cpuWatts,
            cpuTotalLoadPct: cpuTotal,
            cpuCoreLoadsPct: cpuPerCore,
            pThreadCount: pThreads,
            eThreadCount: eThreads,
            eppVersion: eppVersion,
            eppTargetP: eppTargetP,
            eppTargetE: eppTargetE,
            eppPowerSource: eppPowerSource,
            eppActiveThreads: eppActiveThreads,
            eppDriftCorrections: eppDrift,
            gpuTempC: gpuTemp,
            gpuCoreUtilPct: gpuCorePct,
            gpuDeviceUtilPct: gpuDevicePct,
            gpuMemUtilPct: gpuMemPct,
            gpuVideoEnginePct: gpuVideoPct,
            gpuVideoDecodePct: gpuDecodePct,
            nvrmVersion: nvrmVersion,
            nvrmDisplayInfo: nvrmDisplay,
            nvrmBarsInfo: nvrmBars,
            nvrmPMInfo: nvrmPM,
            tgpEnabled: tgpEnabled,
            tgpState: tgpState,
            tgpAC: tgpAC,
            tgpApplies: tgpApplies,
            batteryPercent: effectivePct,
            batteryHealthPct: healthPct,
            batteryCurrentMah: currentCap,
            batteryMaxMah: effectiveMax,
            batteryDesignMah: designCap,
            batteryCycleCount: cycles,
            batteryVoltageV: voltageV,
            batteryAmperageA: ampA,
            batteryPowerW: batWatts,
            batteryTempC: batTempC,
            isExternalPower: extConnected,
            isCharging: isCharging,
            isFullyCharged: isFullyCharged,
            timeRemainingMin: timeRem,
            adapterWatts: adapterWatts,
            batteryManufactureDate: batMfgDate,
            batteryID: batID,
            ideaVPCConnected: vpcConnected,
            smartFanMode: ThermalMode.fromRaw(smartFanRaw),
            smartFanRaw: smartFanRaw,
            conservationMode: conservation,
            rapidChargeMode: rapidCharge,
            fnlockMode: fnlock,
            touchpadLock: touchpadLock,
            winKeyLock: winKeyLock,
            lastControlProperty: lastProp,
            lastControlStatus: lastStatus,
            lastControlReason: lastReason,
            features: features,
            cpuPowerAccessEnabled: cpuPowerAccess,
            cpuPowerModified: cpuPowerModified,
            cpuSustainedPowerW: cpuSustainedW,
            cpuBoostPowerW: cpuBoostW,
            cpuSustainedRange: sustainedRange,
            cpuBoostRange: boostRange,
            ideaVPCDriverBundle: driverBundle,
            displayWidth: disp.width,
            displayHeight: disp.height,
            displayRefreshHz: disp.refreshHz,
            displayBrightness: disp.brightness,
            canChangeBrightness: disp.canChange,
            modelIdentifier: modelID,
            machineDisplayName: machineName,
            cpuFullName: cpuFullName,
            cpuShortName: cpuShortName,
            cpuChipCode: cpuChipCode,
            logicalCPUCount: logicalCPUCount,
            hasHybridTopology: hasHybrid,
            gpuFullName: gpuFullName,
            gpuShortName: gpuShortName,
            gpuVRAMGB: gpuVRAMGB,
            gpuAcceleratorClass: gpuAcceleratorClass,
            osVersionString: osVersion,
            uptimeSeconds: ProcessInfo.processInfo.systemUptime
        )
    }

    // MARK: Zero-Sudo Verified IdeaVPC Hardware Writes

    /// Sends a strongly-typed direct property write to IdeaVPC and verifies firmware readback.
    /// Direct top-level dictionary is handled uniformly by IdeaVPC (which auto-populates
    /// LastControlResult with Actual/Requested/Code="confirmed") and ReYogaVPC (FnlockMode).
    /// ReYogaSMC strictly requires CFNumber for SmartFanMode/TouchpadLock/WinKeyLock
    /// and CFBoolean for ConservationMode/RapidChargeMode/FnlockMode.
    private func sendIdeaVPCProperty(property: String, cfValue: CFTypeRef) -> ControlWriteResult {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IdeaVPC"))
        guard service != 0 else {
            return ControlWriteResult(success: false, property: property, statusHex: "N/A", message: "IdeaVPC driver not found")
        }
        defer { IOObjectRelease(service) }

        let dict = NSMutableDictionary(capacity: 1)
        dict[property as NSString] = cfValue as AnyObject

        let kr = IORegistryEntrySetCFProperties(service, dict as CFDictionary)
        guard kr == kIOReturnSuccess else {
            let hex = String(format: "0x%08x", UInt32(bitPattern: kr))
            return ControlWriteResult(success: false, property: property, statusHex: hex, message: "IOKit write failed (\(hex))")
        }

        // Verify LastControlResult matches THIS exact property (never trust stale results!)
        if let lastRes = IORegistryEntryCreateCFProperty(service, "LastControlResult" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? [String: Any],
           let resProp = lastRes["Property"] as? String,
           resProp == property {
            let st = (lastRes["Status"] as? NSNumber)?.int32Value ?? -1
            let code = (lastRes["Code"] as? String) ?? ""
            let reason = (lastRes["Reason"] as? String) ?? ""
            let hex = String(format: "0x%x", UInt32(bitPattern: st))
            if st == 0 {
                let msg = reason.isEmpty ? (code.isEmpty ? "Confirmed" : code) : reason
                return ControlWriteResult(success: true, property: property, statusHex: hex, message: msg)
            } else {
                let detail = reason.isEmpty ? "Firmware returned \(hex)" : reason
                return ControlWriteResult(success: false, property: property, statusHex: hex, message: detail)
            }
        }

        return ControlWriteResult(success: false, property: property, statusHex: "0xe00002c2", message: "No firmware readback for \(property)")
    }

    func setSmartFanMode(_ mode: ThermalMode) -> ControlWriteResult {
        var v = Int32(mode.rawValue)
        let cfNum = CFNumberCreate(kCFAllocatorDefault, .sInt32Type, &v)!
        return sendIdeaVPCProperty(property: "SmartFanMode", cfValue: cfNum)
    }

    func setCPUSustainedPower(_ watts: Int) -> ControlWriteResult {
        var v = Int32(watts)
        let cfNum = CFNumberCreate(kCFAllocatorDefault, .sInt32Type, &v)!
        return sendIdeaVPCProperty(property: "CPUSustainedPower", cfValue: cfNum)
    }

    func setCPUBoostPower(_ watts: Int) -> ControlWriteResult {
        var v = Int32(watts)
        let cfNum = CFNumberCreate(kCFAllocatorDefault, .sInt32Type, &v)!
        return sendIdeaVPCProperty(property: "CPUBoostPower", cfValue: cfNum)
    }

    func resetCPUPowerLimits() -> ControlWriteResult {
        // ReYogaSMC / LOQVantageSMC strictly requires CFNumber(0) for CPUPowerReset
        var v: Int32 = 0
        let cfNum = CFNumberCreate(kCFAllocatorDefault, .sInt32Type, &v)!
        return sendIdeaVPCProperty(property: "CPUPowerReset", cfValue: cfNum)
    }

    func setConservationMode(_ enabled: Bool) -> ControlWriteResult {
        let cfBool: CFBoolean = enabled ? kCFBooleanTrue : kCFBooleanFalse
        return sendIdeaVPCProperty(property: "ConservationMode", cfValue: cfBool)
    }

    func setRapidChargeMode(_ enabled: Bool) -> ControlWriteResult {
        let cfBool: CFBoolean = enabled ? kCFBooleanTrue : kCFBooleanFalse
        return sendIdeaVPCProperty(property: "RapidChargeMode", cfValue: cfBool)
    }

    func setWinKeyLock(_ enabled: Bool) -> ControlWriteResult {
        var v: Int32 = enabled ? 1 : 0
        let cfNum = CFNumberCreate(kCFAllocatorDefault, .sInt32Type, &v)!
        return sendIdeaVPCProperty(property: "WinKeyLock", cfValue: cfNum)
    }

    func setTouchpadLock(_ enabled: Bool) -> ControlWriteResult {
        var v: Int32 = enabled ? 1 : 0
        let cfNum = CFNumberCreate(kCFAllocatorDefault, .sInt32Type, &v)!
        return sendIdeaVPCProperty(property: "TouchpadLock", cfValue: cfNum)
    }

    func setFnlockMode(_ enabled: Bool) -> ControlWriteResult {
        let cfBool: CFBoolean = enabled ? kCFBooleanTrue : kCFBooleanFalse
        return sendIdeaVPCProperty(property: "FnlockMode", cfValue: cfBool)
    }

    @discardableResult
    func setDisplayBrightness(_ value: Double) -> Bool {
        display.setBrightness(value)
    }
}
