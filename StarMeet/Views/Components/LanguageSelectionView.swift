import SwiftUI

// MARK: - Language Selection View
struct LanguageSelectionView: View {
    @Binding var isPresented: Bool
    @Binding var selectedLanguage: SupportedLanguage
    @Binding var selectedRegion: String

    @StateObject private var localization = LocalizationManager.shared

    var body: some View {
        NavigationView {
            List {
                // Region Selection
                Section(localizedString("select_region")) {
                    ForEach(RegionLanguage.allRegions, id: \.region) { region in
                        Button(action: {
                            selectedRegion = region.region
                            if let firstLang = region.languages.first {
                                selectedLanguage = firstLang
                            }
                        }) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(region.region)
                                        .foregroundColor(.primary)
                                    Text(region.languages.map { $0.displayName }.joined(separator: ", "))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                if selectedRegion == region.region {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(DesignSystem.Colors.primary)
                                }
                            }
                        }
                    }
                }

                // Language Selection
                Section(localizedString("select_language")) {
                    ForEach(SupportedLanguage.allCases, id: \.self) { language in
                        Button(action: {
                            selectedLanguage = language
                        }) {
                            HStack {
                                Text(language.flag)
                                    .font(.title2)

                                Text(language.displayName)
                                    .foregroundColor(.primary)

                                Spacer()

                                if selectedLanguage == language {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(DesignSystem.Colors.primary)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(localizedString("language"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(localizedString("done")) {
                        isPresented = false
                    }
                }
            }
        }
    }

    private func localizedString(_ key: String) -> String {
        LocalizationManager.getString(key, for: LocalizationManager.shared.currentLanguage)
    }
}

// MARK: - Language Row View
struct LanguageRowView: View {
    let language: SupportedLanguage
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(language.flag)
                    .font(.title2)

                VStack(alignment: .leading, spacing: 2) {
                    Text(language.displayName)
                        .font(.body)
                        .foregroundColor(.primary)

                    Text(language.region)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(DesignSystem.Colors.primary)
                } else {
                    Image(systemName: "circle")
                        .foregroundColor(.gray.opacity(0.3))
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Current Language Display
struct CurrentLanguageDisplay: View {
    @StateObject private var localization = LocalizationManager.shared

    var body: some View {
        HStack(spacing: 8) {
            Text(localization.currentLanguage.flag)
                .font(.title3)

            Text(localization.currentLanguage.displayName)
                .font(.body)

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(DesignSystem.Colors.backgroundSecondary)
        )
    }
}

// MARK: - Preview
