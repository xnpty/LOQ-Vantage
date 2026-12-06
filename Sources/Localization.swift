import Foundation

enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case en = "EN"
    case vi = "VI"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .en: return "English"
        case .vi: return "Tiếng Việt"
        }
    }

    static let defaultsKey = "loqvantage.language.v1"

    static func load() -> AppLanguage {
        if let raw = UserDefaults.standard.string(forKey: defaultsKey),
           let lang = AppLanguage(rawValue: raw) {
            return lang
        }
        let preferred = Locale.preferredLanguages.first ?? "en"
        return preferred.hasPrefix("vi") ? .vi : .en
    }

    func save() {
        UserDefaults.standard.set(rawValue, forKey: AppLanguage.defaultsKey)
    }
}

struct L10n {
    let lang: AppLanguage
    var isVI: Bool { lang == .vi }

    func t(_ en: String, _ vi: String) -> String {
        isVI ? vi : en
    }

    // Tabs
    func tabTitle(_ tab: VantageTab) -> String {
        switch tab {
        case .overview: return t("Overview", "Tổng quan")
        case .controls: return t("Controls", "Điều khiển")
        case .telemetry: return t("Telemetry", "Cảm biến")
        case .system: return t("System", "Hệ thống")
        }
    }

    // Thermal Modes
    func modeTitle(_ mode: ThermalMode) -> String {
        switch mode {
        case .quiet: return t("Quiet", "Yên tĩnh")
        case .balanced: return t("Balanced", "Cân bằng")
        case .performance: return t("Performance", "Hiệu năng")
        case .custom: return t("Custom", "Tùy chỉnh")
        }
    }

    func modeShortTitle(_ mode: ThermalMode) -> String {
        switch mode {
        case .quiet: return t("Quiet", "Êm")
        case .balanced: return t("Balanced", "Cân bằng")
        case .performance: return t("Perf", "Mạnh")
        case .custom: return t("Custom", "Custom")
        }
    }

    func modeSubtitle(_ mode: ThermalMode) -> String {
        switch mode {
        case .quiet: return t("Silent", "Mát & êm")
        case .balanced: return t("Adaptive", "Tự động")
        case .performance: return t("Max Power", "Tối đa")
        case .custom: return t("EC 255 / PL", "Đèn tím / Watt")
        }
    }

    func chargePolicyTitle(_ policy: ChargePolicy) -> String {
        switch policy {
        case .conservation: return t("80% Cap", "Giới hạn 80%")
        case .standard: return t("Standard", "Chuẩn")
        case .rapid: return t("Rapid", "Sạc nhanh")
        }
    }
}
