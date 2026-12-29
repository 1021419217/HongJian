import SwiftUI

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

struct ThemePreset: Identifiable {
    let name: String
    let hex: String
    var id: String { hex }
}

final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    /// iOS 系统色风格的主题色预设。
    static let presetThemes: [ThemePreset] = [
        ThemePreset(name: "红", hex: "#FF3B30"),
        ThemePreset(name: "橙", hex: "#FF9500"),
        ThemePreset(name: "琥珀", hex: "#F59E0B"),
        ThemePreset(name: "黄", hex: "#FFCC00"),
        ThemePreset(name: "黄绿", hex: "#A3E635"),
        ThemePreset(name: "绿", hex: "#34C759"),
        ThemePreset(name: "薄荷", hex: "#10B981"),
        ThemePreset(name: "青", hex: "#14B8A6"),
        ThemePreset(name: "天蓝", hex: "#06B6D4"),
        ThemePreset(name: "蓝", hex: "#007AFF"),
        ThemePreset(name: "靛蓝", hex: "#5856D6"),
        ThemePreset(name: "紫", hex: "#AF52DE"),
        ThemePreset(name: "品红", hex: "#D946EF"),
        ThemePreset(name: "粉", hex: "#FF2D55"),
        ThemePreset(name: "棕", hex: "#A2845E"),
        ThemePreset(name: "石墨", hex: "#64748B"),
    ]

    private let defaults = UserDefaults.standard

    @Published var themeHex: String {
        didSet { defaults.set(themeHex, forKey: "hj.themeHex") }
    }
    @Published var appearance: AppearanceMode {
        didSet { defaults.set(appearance.rawValue, forKey: "hj.appearance") }
    }
    @Published var eyeCareEnabled: Bool {
        didSet { defaults.set(eyeCareEnabled, forKey: "hj.eyeCareEnabled") }
    }
    @Published var eyeCareStrength: Double {
        didSet { defaults.set(eyeCareStrength, forKey: "hj.eyeCareStrength") }
    }
    @Published var eyeCareHex: String {
        didSet { defaults.set(eyeCareHex, forKey: "hj.eyeCareHex") }
    }
    @Published var focusMode: Bool {
        didSet { defaults.set(focusMode, forKey: "hj.focusMode") }
    }
    @Published var keywords: [String] {
        didSet { defaults.set(keywords, forKey: "hj.keywords") }
    }
    @Published var hidePromo: Bool {
        didSet { defaults.set(hidePromo, forKey: "hj.hidePromo") }
    }
    @Published var recentSearches: [String] {
        didSet { defaults.set(recentSearches, forKey: "hj.recentSearches") }
    }

    private init() {
        themeHex = defaults.string(forKey: "hj.themeHex") ?? "#FF3B30"
        appearance = AppearanceMode(rawValue: defaults.string(forKey: "hj.appearance") ?? "system") ?? .system
        eyeCareEnabled = defaults.bool(forKey: "hj.eyeCareEnabled")
        eyeCareStrength = defaults.object(forKey: "hj.eyeCareStrength") as? Double ?? 0.20
        eyeCareHex = defaults.string(forKey: "hj.eyeCareHex") ?? "#FFD08A"
        focusMode = defaults.bool(forKey: "hj.focusMode")
        keywords = defaults.stringArray(forKey: "hj.keywords") ?? []
        hidePromo = defaults.bool(forKey: "hj.hidePromo")
        recentSearches = defaults.stringArray(forKey: "hj.recentSearches") ?? []
    }

    var themeColor: Color {
        Color(hex: themeHex) ?? .accentColor
    }

    func addRecent(_ term: String) {
        let t = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        var list = recentSearches.filter { $0 != t }
        list.insert(t, at: 0)
        if list.count > 16 { list = Array(list.prefix(16)) }
        recentSearches = list
    }

    func clearRecent() {
        recentSearches = []
    }
}
