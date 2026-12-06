# LOQ Vantage for macOS

A minimalist, Apple-native hardware control center and live telemetry dashboard for **Lenovo LOQ / Legion laptops running macOS** (built and verified on **Lenovo LOQ 15IAX9 `83GS`**, Intel Core i5-12450HX, NVIDIA RTX 4050 Laptop GPU, macOS Tahoe).

Designed to feel like a built-in macOS utility — zero Electron, zero root/sudo prompts, zero background polling stutter on 144 Hz displays.

---

## Features

### Zero-Sudo Hardware Controls (Direct `IdeaVPC` / `LOQVantageSMC` IOKit)
All writes use strongly typed CoreFoundation properties (`CFNumber` / `CFBoolean`) directly against `IdeaVPC` and verify firmware readback via `LastControlResult`:
- **Thermal & Fan Modes (`WMI GameZone 0x2C`):**
  - **Quiet** (`1`), **Balanced** (`2`), **Performance** (`3`), and **Custom** (`255` / `0xFF`, purple LED) directly from the app or Menu Bar when using `LOQVantageSMC.kext`.
  - **Real CPU Power Limits (PL1 Sustained / PL2 Boost Watts + Reset):** Unlocks native Watt sliders inside **Custom Mode** when booted with `-reycpupower`.
- **Battery Conservation Mode (80% Charge Limit)** & **Rapid Charge** with automatic mutual-exclusion handling matching Lenovo EC behavior.
- **Fn-Lock** (`ACPI VPC`), **Hardware Touchpad Lock** (`WMI 0x19`), and **Gaming Win / Command Key Lock** (`WMI 0x16`).
- **Native Panel Brightness Slider** via `DisplayServices` (`nvrmacpibl=1`).
- **Live Bilingual UI (`English` / `Tiếng Việt`):** Instant 1-click language switch in the sidebar.

### Zero-Stutter Telemetry Engine (~1.4 ms / sample, 0 subprocesses)
Never spawns `ioreg` or `pmset` (which hold IORegistry locks and cause micro-stutter on high-refresh 144 Hz panels):
- **CPU (`AppleSMC` 80-byte ABI + Mach `host_processor_info`):** Package temperature (`TC0P`), package power (`PC0R`), total & per-thread P-core / E-core load bars, and live **`IntelSpeedShiftEPP`** telemetry (`TargetPEPP`, `TargetEEPP`, `EPBActiveThreads`, `DriftCorrections`).
- **GPU (`NVAccel` + `NVRM` + `sysctl`):** Live RTX temperature, Core / Device / Memory / Video / NVDEC utilization, `NVRM` version, and Notebook TGP Manager status (`debug.nvrm_tgp_*`).
- **Battery (`AppleSmartBattery` + `IdeaVPC`):** Charge %, battery health %, cycle count, manufacture date, voltage/amperage/watts, temperature, and AC adapter wattage.
- **Auto-Pause Lifecycle:** Sensor polling runs only while the dashboard window is visible. Closing or minimizing pauses polling immediately (**0% idle CPU**); the minimalist **V** menu bar popover performs a single on-demand read when opened.

---

## Requirements

- **macOS 15.0+** (tested on **macOS Tahoe 26.7.1**)
- **`LOQVantageSMC.kext`** (included in `Kext/` & Releases — patched fork of [ReYogaSMC](https://github.com/zhen-zen/YogaSMC) adding `SmartFanMode = 0xFF` Custom Purple LED support) or stock `ReYogaSMC.kext`
- Add **`-reycpupower`** to OpenCore `boot-args` to unlock **CPU PL1 / PL2 Watt** sliders in Custom Mode
- **VirtualSMC** (`AppleSMC` + `SMCBatteryManager` + `SMCProcessor`) for CPU/battery sensors
- Optional: **HighDelay NVRM / NVAccel** for NVIDIA GPU telemetry and **IntelSpeedShiftEPP** for hybrid P/E EPP telemetry

---

## Install

### One-Line Full Install (App + `LOQVantageSMC.kext` + `-reycpupower`)
Downloads the latest app & kext, backs up your OpenCore `config.plist`, installs `LOQVantageSMC.kext` into `EFI/OC/Kexts`, enables `-reycpupower`, validates with `plutil -lint`, and installs **LOQ Vantage.app** into `/Applications`:
```zsh
curl -fsSL https://raw.githubusercontent.com/xnpty/LOQ-Vantage/main/install.sh | zsh -s -- --with-kext
```

### One-Line App-Only Install (Does Not Touch EFI)
```zsh
curl -fsSL https://raw.githubusercontent.com/xnpty/LOQ-Vantage/main/install.sh | zsh
```

Uninstall app in one line:
```zsh
curl -fsSL https://raw.githubusercontent.com/xnpty/LOQ-Vantage/main/install.sh | zsh -s -- --uninstall
```

### Manual Download
Download `LOQ-Vantage-v1.0.0-macOS.zip` from the [Releases](../../releases) page, unzip, and drag **LOQ Vantage.app** into `/Applications`.

### Build from Source (Zero Dependencies — Swift & macOS SDK Only)
```zsh
git clone https://github.com/xnpty/LOQ-Vantage.git
cd LOQ-Vantage
chmod +x build.sh
./build.sh --install
```

### Hardware Self-Test CLI
Run a live non-destructive diagnostic (reads all sensors, reports latency in ms, and verifies idempotent zero-sudo writes without altering your settings):
```zsh
"/Applications/LOQ Vantage.app/Contents/MacOS/LOQVantage" --self-test
```

---

## Project Structure

- `Sources/HardwareBridge.swift` — Direct IOKit (`IdeaVPC`, `AppleSMC`, `NVAccel`, `NVRM`, `AppleSmartBattery`, `IntelSpeedShiftEPP`), Mach per-core CPU monitor, `sysctlbyname`, and `DisplayServices` bridge
- `Sources/TelemetryStore.swift` — `@MainActor` reactive store, 60-second history ring buffers, Custom Profile persistence, and auto-pause lifecycle
- `Sources/LOQVantageUI.swift` — Minimalist native macOS sidebar, grouped controls, sparklines, and menu bar popover
- `Sources/LOQVantageApp.swift` — AppKit delegate, window lifecycle hooks, menu bar **V** template icon, and `--self-test` CLI runner
- `Resources/make_icon.swift` — Pure CoreGraphics generator for the monochrome **V** `AppIcon.icns`
- `build.sh` — Single-command release compiler, icon builder, ad-hoc codesigner, and installer

---

## License

MIT License — see [LICENSE](LICENSE).
