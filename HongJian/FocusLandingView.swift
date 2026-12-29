import SwiftUI

struct FocusLandingView: View {
    @EnvironmentObject private var settings: AppSettings

    let title: String
    let subtitle: String
    let onSubmit: (String) -> Void

    @State private var term = ""
    @FocusState private var focused: Bool

    private let hotTerms = ["美食", "旅行", "穿搭", "数码", "家居", "摄影", "健身", "读书"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                searchField
                searchButton
                if !settings.recentSearches.isEmpty {
                    recentSection
                }
                hotSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 120)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 30, weight: .bold))
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.bottom, 4)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("搜索笔记、用户、话题", text: $term)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($focused)
                .onSubmit { submit() }
            if !term.isEmpty {
                Button {
                    term = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.secondary.opacity(0.6))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
        )
    }

    private var searchButton: some View {
        Button {
            submit()
        } label: {
            Text("搜索")
                .font(.system(size: 16, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(
                    settings.themeColor,
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .disabled(term.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        .opacity(term.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("最近搜索")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button("清空") {
                    settings.clearRecent()
                }
                .font(.system(size: 13))
                .foregroundStyle(settings.themeColor)
            }
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 78), spacing: 8)],
                alignment: .leading,
                spacing: 8
            ) {
                ForEach(settings.recentSearches, id: \.self) { item in
                    chip(item) {
                        term = item
                        submit()
                    }
                }
            }
        }
    }

    private var hotSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("试试这些")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.secondary)
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 78), spacing: 8)],
                alignment: .leading,
                spacing: 8
            ) {
                ForEach(hotTerms, id: \.self) { item in
                    chip(item) {
                        term = item
                        submit()
                    }
                }
            }
        }
    }

    private func chip(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13))
                .lineLimit(1)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    Color(.secondarySystemGroupedBackground),
                    in: Capsule()
                )
                .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
    }

    private func submit() {
        let trimmed = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        focused = false
        settings.addRecent(trimmed)
        onSubmit(trimmed)
    }
}
