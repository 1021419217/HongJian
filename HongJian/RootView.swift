import SwiftUI

enum MainTab: String, CaseIterable, Identifiable {
    case home
    case search
    case messages
    case me

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "首页"
        case .search: return "搜索"
        case .messages: return "消息"
        case .me: return "我"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .search: return "magnifyingglass"
        case .messages: return "bell"
        case .me: return "person"
        }
    }

    var activeIcon: String {
        switch self {
        case .home: return "house.fill"
        case .search: return "magnifyingglass"
        case .messages: return "bell.fill"
        case .me: return "person.fill"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var browser: BrowserController

    @State private var tab: MainTab = .home
    @State private var showSearchResults = false
    @State private var showSettings = false
    @State private var didInitialLoad = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            HJTabBar(tab: $tab, onSelect: select)
        }
        .tint(settings.themeColor)
        .preferredColorScheme(settings.appearance.colorScheme)
        .overlay { eyeCareOverlay }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(settings)
                .environmentObject(browser)
        }
        .onAppear {
            guard !didInitialLoad else { return }
            didInitialLoad = true
            if !settings.focusMode {
                browser.loadHome()
            }
        }
        .onChange(of: settings.keywords) { _ in
            browser.pushFilterConfig()
        }
        .onChange(of: settings.hidePromo) { _ in
            browser.pushFilterConfig()
        }
        .onChange(of: settings.focusMode) { enabled in
            if !enabled && browser.section == .none {
                browser.loadHome()
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch tab {
        case .home:
            homeContent
        case .search:
            searchContent
        case .messages:
            WebContainer(webView: browser.webView)
        case .me:
            MeView(
                onOpenSettings: { showSettings = true },
                onOpenWeb: openWeb,
                onOpenLogin: openLogin
            )
        }
    }

    @ViewBuilder private var homeContent: some View {
        if settings.focusMode && browser.section == .none {
            FocusLandingView(
                title: "专注搜索",
                subtitle: "不加载推荐流，只搜你想找的",
                onSubmit: { term in
                    browser.search(term)
                    tab = .search
                    showSearchResults = true
                }
            )
        } else {
            WebContainer(webView: browser.webView)
        }
    }

    @ViewBuilder private var searchContent: some View {
        if showSearchResults && browser.section == .search {
            WebContainer(webView: browser.webView)
        } else {
            FocusLandingView(
                title: "搜索",
                subtitle: "搜笔记、用户、话题",
                onSubmit: { term in
                    browser.search(term)
                    showSearchResults = true
                }
            )
        }
    }

    @ViewBuilder private var eyeCareOverlay: some View {
        if settings.eyeCareEnabled {
            (Color(hex: settings.eyeCareHex) ?? Color.orange)
                .opacity(settings.eyeCareStrength)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
    }

    private func select(_ newTab: MainTab) {
        if newTab == tab {
            if newTab == .search {
                showSearchResults = false
            } else {
                browser.scrollToTop()
            }
            return
        }
        tab = newTab
        switch newTab {
        case .home:
            if settings.focusMode {
                if browser.section == .search || browser.section == .messages {
                    browser.clearToFocusLanding()
                }
            } else {
                browser.loadHomeIfNeeded()
            }
        case .messages:
            browser.loadMessagesIfNeeded()
        case .search, .me:
            break
        }
    }

    private func openLogin() {
        browser.loadLogin()
        tab = .home
    }

    private func openWeb() {
        browser.loadHome()
        tab = .home
    }
}

struct HJTabBar: View {
    @EnvironmentObject private var settings: AppSettings
    @Binding var tab: MainTab
    let onSelect: (MainTab) -> Void

    var body: some View {
        HStack(spacing: 2) {
            ForEach(MainTab.allCases) { item in
                Button {
                    onSelect(item)
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab == item ? item.activeIcon : item.icon)
                            .font(.system(size: 19, weight: .medium))
                            .frame(height: 24)
                        Text(item.title)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundStyle(tab == item ? settings.themeColor : Color.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule().strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
        )
        .shadow(color: Color.black.opacity(0.14), radius: 14, x: 0, y: 6)
        .padding(.horizontal, 28)
        .padding(.bottom, 2)
    }
}
