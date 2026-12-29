import SwiftUI

struct MeView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var browser: BrowserController

    let onOpenSettings: () -> Void
    let onOpenWeb: () -> Void
    let onOpenLogin: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(settings.themeColor.opacity(0.15))
                                .frame(width: 52, height: 52)
                            Image(systemName: "person.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(settings.themeColor)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(browser.loggedIn ? "已登录小红书" : "未登录小红书")
                                .font(.headline)
                            Text(browser.loggedIn ? "登录状态保存在本机网页数据中" : "在网页中登录后即可浏览和互动")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    if browser.loggedIn {
                        Button {
                            onOpenWeb()
                        } label: {
                            Label("打开小红书首页", systemImage: "house")
                        }
                    } else {
                        Button {
                            onOpenLogin()
                        } label: {
                            Label("登录小红书", systemImage: "person.crop.circle.badge.plus")
                        }
                    }
                }

                Section {
                    Button {
                        onOpenSettings()
                    } label: {
                        Label("设置", systemImage: "gear")
                    }
                } footer: {
                    Text("红笺是非官方第三方客户端，内容与账号均由小红书网页提供。")
                }
            }
            .navigationTitle("我")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}
