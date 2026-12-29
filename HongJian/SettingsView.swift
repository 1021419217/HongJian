import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var browser: BrowserController
    @Environment(\.dismiss) private var dismiss

    @State private var confirmClearLogin = false

    private static let eyeColors = ["#FFD08A", "#FFB74D", "#FFE082", "#C8E6C9", "#B3E5FC", "#F8BBD0"]

    var body: some View {
        NavigationStack {
            Form {
                appearanceSection
                eyeCareSection
                filterSection
                focusSection
                dataSection
                aboutSection
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
            .alert("清除登录状态？", isPresented: $confirmClearLogin) {
                Button("取消", role: .cancel) {}
                Button("清除", role: .destructive) {
                    browser.clearLogin()
                }
            } message: {
                Text("会清除本机保存的小红书 Cookie 与网页数据，需要重新登录。")
            }
        }
    }

    private var appearanceSection: some View {
        Section("外观") {
            Picker("深浅色", selection: $settings.appearance) {
                ForEach(AppearanceMode.allCases) { mode in
                    Text(mode.label).tag(mode)
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("主题色")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8),
                    spacing: 10
                ) {
                    ForEach(AppSettings.presetThemes) { item in
                        Button {
                            settings.themeHex = item.hex
                        } label: {
                            Circle()
                                .fill(Color(hex: item.hex) ?? .accentColor)
                                .frame(width: 26, height: 26)
                                .overlay {
                                    if settings.themeHex.lowercased() == item.hex.lowercased() {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(item.name)
                    }
                }
                ColorPicker(
                    "自定义颜色",
                    selection: Binding(
                        get: { Color(hex: settings.themeHex) ?? .red },
                        set: { settings.themeHex = $0.hexString }
                    )
                )
            }
            .padding(.vertical, 4)
        }
    }

    private var eyeCareSection: some View {
        Section("护眼模式") {
            Toggle("开启护眼模式", isOn: $settings.eyeCareEnabled)
            if settings.eyeCareEnabled {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("强度")
                        Spacer()
                        Text("\(Int(round(settings.eyeCareStrength * 100)))%")
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $settings.eyeCareStrength, in: 0.05...0.60, step: 0.01)
                }
                HStack(spacing: 12) {
                    ForEach(Self.eyeColors, id: \.self) { hex in
                        Button {
                            settings.eyeCareHex = hex
                        } label: {
                            Circle()
                                .fill(Color(hex: hex) ?? .orange)
                                .frame(width: 26, height: 26)
                                .overlay {
                                    if settings.eyeCareHex.lowercased() == hex.lowercased() {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
            }
        }
    }

    private var filterSection: some View {
        Section {
            Toggle("屏蔽推广 / 广告卡片", isOn: $settings.hidePromo)
            NavigationLink {
                KeywordFilterView()
            } label: {
                HStack {
                    Text("屏蔽关键词")
                    Spacer()
                    Text(settings.keywords.isEmpty ? "未设置" : "\(settings.keywords.count) 个")
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("内容过滤")
        } footer: {
            Text("作用于首页、发现与搜索结果里的笔记卡片，命中关键词的卡片会自动隐藏。")
        }
    }

    private var focusSection: some View {
        Section {
            Toggle("专注模式（启动即搜索）", isOn: $settings.focusMode)
        } header: {
            Text("专注模式")
        } footer: {
            Text("开启后打开 App 直接进入搜索首页，不加载推荐流；点「首页」标签回到搜索首页。")
        }
    }

    private var dataSection: some View {
        Section("账号与数据") {
            Button("打开小红书登录页") {
                browser.loadLogin()
                dismiss()
            }
            Button("清除登录状态", role: .destructive) {
                confirmClearLogin = true
            }
            Button("清除网页缓存") {
                browser.clearCache()
            }
        }
    }

    private var aboutSection: some View {
        Section {
            HStack {
                Text("版本")
                Spacer()
                Text(appVersion)
                    .foregroundStyle(.secondary)
            }
            NavigationLink {
                AboutView()
            } label: {
                Text("关于红笺")
            }
        } header: {
            Text("关于")
        }
    }

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }
}

struct KeywordFilterView: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var draft = ""

    var body: some View {
        List {
            Section {
                HStack {
                    TextField("添加要屏蔽的关键词", text: $draft)
                        .submitLabel(.done)
                        .onSubmit { add() }
                    Button("添加") {
                        add()
                    }
                    .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            } footer: {
                Text("标题或正文里出现这些词的笔记卡片会被隐藏。")
            }

            if settings.keywords.isEmpty {
                Section {
                    Text("还没有屏蔽关键词")
                        .foregroundStyle(.secondary)
                }
            } else {
                Section {
                    ForEach(settings.keywords, id: \.self) { keyword in
                        Text(keyword)
                    }
                    .onDelete { offsets in
                        settings.keywords.remove(atOffsets: offsets)
                    }
                } header: {
                    Text("已屏蔽 \(settings.keywords.count) 个关键词")
                }
            }
        }
        .navigationTitle("屏蔽关键词")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func add() {
        let keyword = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return }
        if !settings.keywords.contains(keyword) {
            settings.keywords.append(keyword)
        }
        draft = ""
    }
}

struct AboutView: View {
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("红笺")
                        .font(.title2.bold())
                    Text("第三方小红书浏览客户端 · iOS 原生界面 + 网页内容层")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            Section("说明") {
                Text("红笺是非官方客户端，与小红书官方无任何关联。登录、浏览、搜索、点赞、收藏、评论、发布等功能均由小红书网页及平台服务提供，受其服务条款、账号规则与地区限制约束。本应用不绕过官方登录、付费、权限或地区限制，也不收集、不上传账号密码。")
                    .font(.footnote)
            }
            Section("致谢") {
                Text("界面与功能设计参考了开源项目 Batared（Apache-2.0）的 Android 版思路；本项目为独立的 iOS 原生实现。")
                    .font(.footnote)
            }
        }
        .navigationTitle("关于红笺")
        .navigationBarTitleDisplayMode(.inline)
    }
}
