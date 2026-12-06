import SwiftUI
import AppKit
import Foundation

// MARK: - Self-Test CLI Mode (Zero-Stutter Latency & Safe Hardware Verification)

enum SelfTestRunner {
    static func run() -> Int32 {
        let bridge = HardwareBridge()
        // Prime Mach CPU delta (two samples 150ms apart)
        _ = bridge.readSnapshot()
        Thread.sleep(forTimeInterval: 0.15)
        let snap = bridge.readSnapshot()

        print("=== LOQ Vantage Hardware Self-Test ===")
        print(String(format: "Sample Latency    : %.2f ms (direct IOKit + Mach + sysctl, 0 subprocesses)", snap.sampleLatencyMs))
        print("Machine / SMBIOS  : Lenovo LOQ 15IAX9 (83GS) / \(snap.modelIdentifier)")
        print("Display           : \(snap.displayWidth)x\(snap.displayHeight) @ \(Int(snap.displayRefreshHz.rounded())) Hz | Brightness: \(snap.displayBrightness.map { String(format: "%.0f%%", $0 * 100) } ?? "N/A") (writable=\(snap.canChangeBrightness))")
        print("CPU (i5-12450HX)  : Temp=\(snap.cpuPackageTempC.map { String(format: "%.1f°C", $0) } ?? "N/A") | Power=\(snap.cpuPackageWatts.map { String(format: "%.2fW", $0) } ?? "N/A") | Load=\(String(format: "%.1f%%", snap.cpuTotalLoadPct)) (\(snap.pThreadCount)P+\(snap.eThreadCount)E)")
        print("SpeedShift EPP    : v\(snap.eppVersion ?? "N/A") | P-EPP=\(snap.eppTargetP.map(String.init) ?? "-") | E-EPP=\(snap.eppTargetE.map(String.init) ?? "-") | Source=\(snap.eppPowerSource ?? "-")")
        print("GPU (RTX 4050)    : Temp=\(snap.gpuTempC.map { String(format: "%.1f°C", $0) } ?? "N/A") | Core=\(snap.gpuCoreUtilPct.map { "\($0)%" } ?? "-") | Mem=\(snap.gpuMemUtilPct.map { "\($0)%" } ?? "-") | NVDEC=\(snap.gpuVideoDecodePct.map { "\($0)%" } ?? "-") | NVRM=\(snap.nvrmVersion ?? "-") | TGP=\(snap.tgpEnabled.map(String.init) ?? "-")")
        print(String(format: "Battery           : %d%% | Health=%.1f%% (%d/%d mAh) | Cycles=%d | %.2fV %+.1fW | Temp=%@ | AC=%@",
                     snap.batteryPercent,
                     snap.batteryHealthPct,
                     snap.batteryMaxMah,
                     snap.batteryDesignMah,
                     snap.batteryCycleCount,
                     snap.batteryVoltageV,
                     snap.batteryPowerW,
                     snap.batteryTempC.map { String(format: "%.1f°C", $0) } ?? "N/A",
                     snap.isExternalPower ? "YES" : "NO"))
        print("IdeaVPC Connected : \(snap.ideaVPCConnected) | SmartFan=\(snap.smartFanMode.title) (raw=\(snap.smartFanRaw.map(String.init) ?? "-")) | Conservation=\(snap.conservationMode) | RapidCharge=\(snap.rapidChargeMode) | FnLock=\(snap.fnlockMode) | TouchpadLock=\(snap.touchpadLock) | WinKeyLock=\(snap.winKeyLock)")
        print("Verified Features : \(snap.features.filter(\.available).map(\.name).joined(separator: ", "))")

        // Safe idempotent hardware write tests (verify exact firmware readback for EVERY property!)
        print("--- Safe Idempotent Zero-Sudo Firmware Write Tests ---")
        let fanTarget: ThermalMode = (snap.smartFanMode == .quiet || snap.smartFanMode == .balanced || snap.smartFanMode == .performance) ? snap.smartFanMode : .balanced
        let sfRes = bridge.setSmartFanMode(fanTarget)
        print("SmartFanMode(\(fanTarget.title))     -> ok=\(sfRes.success) status=\(sfRes.statusHex) msg=\(sfRes.message)")

        let cRes = bridge.setConservationMode(snap.conservationMode)
        print("ConservationMode(\(snap.conservationMode)) -> ok=\(cRes.success) status=\(cRes.statusHex) msg=\(cRes.message)")

        let fRes = bridge.setFnlockMode(snap.fnlockMode)
        print("FnlockMode(\(snap.fnlockMode))       -> ok=\(fRes.success) status=\(fRes.statusHex) msg=\(fRes.message)")

        let wRes = bridge.setWinKeyLock(snap.winKeyLock)
        print("WinKeyLock(\(snap.winKeyLock))       -> ok=\(wRes.success) status=\(wRes.statusHex) msg=\(wRes.message)")

        let tRes = bridge.setTouchpadLock(snap.touchpadLock)
        print("TouchpadLock(\(snap.touchpadLock))   -> ok=\(tRes.success) status=\(tRes.statusHex) msg=\(tRes.message)")

        let allOk = snap.ideaVPCConnected && sfRes.success && cRes.success && fRes.success && wRes.success && tRes.success && snap.sampleLatencyMs < 25.0
        print("=== RESULT: \(allOk ? "PASS" : "FAIL") ===")
        return allOk ? 0 : 1
    }
}

// MARK: - Native AppKit Application Delegate (Main Window + Menu Bar + Zero-Stutter Pause)

@MainActor
final class LOQVantageAppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSPopoverDelegate {
    private let store = TelemetryStore()
    private var mainWindow: NSWindow?
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        setupMainMenu()
        setupStatusItem()
        createAndShowMainWindow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showMainWindow()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.stopPolling()
    }

    // MARK: Standard macOS Menu Bar (Cmd+W / Cmd+Q / Cmd+R)

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About LOQ Vantage", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Refresh Telemetry", action: #selector(handleManualRefresh), keyEquivalent: "r")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Hide LOQ Vantage", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Quit LOQ Vantage", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu

        let winMenuItem = NSMenuItem()
        mainMenu.addItem(winMenuItem)
        let winMenu = NSMenu(title: "Window")
        winMenu.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        winMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        winMenuItem.submenu = winMenu

        NSApp.mainMenu = mainMenu
    }

    @objc private func handleManualRefresh() {
        store.refreshOnce()
    }

    // MARK: Main Tahoe Liquid Glass Window

    private func createAndShowMainWindow() {
        let hosting = NSHostingController(rootView: LOQVantageMainView(store: store))
        let win = NSWindow(contentViewController: hosting)
        win.title = "LOQ Vantage"
        win.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.isOpaque = false
        win.backgroundColor = .clear
        win.isMovableByWindowBackground = true
        win.setContentSize(NSSize(width: 900, height: 640))
        win.minSize = NSSize(width: 860, height: 600)
        win.center()
        win.isReleasedWhenClosed = false
        win.delegate = self

        self.mainWindow = win
        showMainWindow()
    }

    func showMainWindow() {
        popover?.performClose(nil)
        if mainWindow == nil {
            createAndShowMainWindow()
            return
        }
        mainWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        store.startPolling()
    }

    // MARK: NSWindowDelegate (Zero-Stutter Auto-Pause When Hidden/Minimized/Closed)

    func windowDidMiniaturize(_ notification: Notification) {
        store.stopPolling()
    }

    func windowDidDeminiaturize(_ notification: Notification) {
        store.startPolling()
    }

    func windowWillClose(_ notification: Notification) {
        store.stopPolling()
    }

    // MARK: Lightweight Menu Bar Status Item (0% CPU while closed!)

    private func makeMenuBarVIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let img = NSImage(size: size, flipped: false) { rect in
            let s = rect.width
            // Lenovo Vantage split-wing V silhouette
            let left = NSBezierPath()
            left.move(to: NSPoint(x: s * 0.11, y: s * 0.84))
            left.line(to: NSPoint(x: s * 0.30, y: s * 0.84))
            left.line(to: NSPoint(x: s * 0.56, y: s * 0.15))
            left.line(to: NSPoint(x: s * 0.40, y: s * 0.15))
            left.close()

            let right = NSBezierPath()
            right.move(to: NSPoint(x: s * 0.70, y: s * 0.84))
            right.line(to: NSPoint(x: s * 0.89, y: s * 0.84))
            right.line(to: NSPoint(x: s * 0.67, y: s * 0.31))
            right.line(to: NSPoint(x: s * 0.58, y: s * 0.53))
            right.close()

            NSColor.labelColor.setFill()
            left.fill()
            right.fill()
            return true
        }
        img.isTemplate = true
        return img
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let btn = item.button {
            btn.image = makeMenuBarVIcon()
            btn.toolTip = "LOQ Vantage — Lenovo LOQ Control Center"
            btn.target = self
            btn.action = #selector(togglePopover(_:))
        }
        statusItem = item

        let pop = NSPopover()
        pop.behavior = .transient
        pop.animates = true
        pop.delegate = self
        pop.contentViewController = NSHostingController(
            rootView: MenuBarPopoverView(
                store: store,
                openMainWindow: { [weak self] in self?.showMainWindow() },
                quitApp: { NSApp.terminate(nil) }
            )
        )
        popover = pop
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let pop = popover, let btn = statusItem?.button else { return }
        if pop.isShown {
            pop.performClose(sender)
        } else {
            store.refreshOnce() // Single 0.3ms direct IOKit read on open!
            pop.show(relativeTo: btn.bounds, of: btn, preferredEdge: .minY)
            pop.contentViewController?.view.window?.makeKey()
        }
    }
}

// MARK: - Entry Point

@main
enum LOQVantageEntry {
    static func main() {
        let args = CommandLine.arguments
        if args.contains("--self-test") {
            exit(SelfTestRunner.run())
        } else {
            let app = NSApplication.shared
            let delegate = MainActor.assumeIsolated { LOQVantageAppDelegate() }
            app.delegate = delegate
            app.run()
        }
    }
}
