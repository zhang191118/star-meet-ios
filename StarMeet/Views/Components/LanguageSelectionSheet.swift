import SwiftUI

// MARK: - 语言选择Sheet
struct LanguageSelectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var localization = LocalizationManager.shared
    
    var body: some View {
        NavigationView {
            ZStack {
                DesignSystem.Colors.immersiveGradient
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 16) {
                        Text("选择您的语言")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.top)
                        
                        ForEach(SupportedLanguage.allCases, id: \.self) { language in
                            languageRow(language)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("语言")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                    .foregroundColor(DesignSystem.Colors.primary)
                }
            }
        }
    }
    
    private func languageRow(_ language: SupportedLanguage) -> some View {
        Button(action: {
            localization.setLanguage(language)
            dismiss()
        }) {
            HStack {
                Text(language.flag)
                    .font(.title2)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(language.displayName)
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Text(language.region)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                }
                
                Spacer()
                
                if localization.currentLanguage == language {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(DesignSystem.Colors.primary)
                        .font(.title2)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.1))
            )
        }
    }
}

#Preview {
    LanguageSelectionSheet()
}
