import SwiftUI

struct ProfileEditSheet: View {
    @Environment(\.dismiss) private var dismiss
    
    enum EditType {
        case nickname
        case gender
        case age
    }
    
    let editType: EditType
    @Binding var nickname: String
    @Binding var gender: String
    @Binding var age: Int
    
    @State private var tempNickname: String = ""
    @State private var tempAge: String = ""
    @State private var tempGender: String = "unknown"
    
    var body: some View {
        NavigationView {
            ZStack {
                DesignSystem.Colors.background.ignoresSafeArea()
                
                VStack(spacing: 24) {
                    switch editType {
                    case .nickname:
                        nicknameEditView
                    case .gender:
                        genderEditView
                    case .age:
                        ageEditView
                    }
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { saveChanges() }
                }
            }
            .onAppear {
                tempNickname = nickname
                tempAge = age > 0 ? "\(age)" : ""
                tempGender = gender
            }
        }
    }
    
    private var navigationTitle: String {
        switch editType {
        case .nickname: return "修改昵称"
        case .gender: return "选择性别"
        case .age: return "修改年龄"
        }
    }
    
    private var nicknameEditView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("昵称")
                .font(.headline)
                .foregroundColor(DesignSystem.Colors.textSecondary)
            
            TextField("请输入昵称", text: $tempNickname)
                .font(.title3)
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
        }
    }
    
    private var genderEditView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("选择性别")
                .font(.headline)
                .foregroundColor(DesignSystem.Colors.textSecondary)
            
            HStack(spacing: 16) {
                genderButton(title: "男生", value: "male", icon: "person.fill")
                genderButton(title: "女生", value: "female", icon: "person.fill")
                genderButton(title: "保密", value: "unknown", icon: "questionmark.circle.fill")
            }
        }
    }
    
    private func genderButton(title: String, value: String, icon: String) -> some View {
        Button(action: { tempGender = value }) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 30))
                    .foregroundColor(tempGender == value ? .white : DesignSystem.Colors.textSecondary)
                
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(tempGender == value ? .white : DesignSystem.Colors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(
                tempGender == value 
                    ? DesignSystem.Colors.primaryGradient 
                    : Color.gray.opacity(0.1)
            )
            .cornerRadius(12)
        }
    }
    
    private var ageEditView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("年龄")
                .font(.headline)
                .foregroundColor(DesignSystem.Colors.textSecondary)
            
            TextField("请输入年龄", text: $tempAge)
                .keyboardType(.numberPad)
                .font(.title3)
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
            
            Text("年龄范围：1-150岁")
                .font(.caption)
                .foregroundColor(DesignSystem.Colors.textTertiary)
        }
    }
    
    private func saveChanges() {
        switch editType {
        case .nickname:
            nickname = tempNickname
        case .gender:
            gender = tempGender
        case .age:
            if let a = Int(tempAge), a > 0 && a < 150 {
                age = a
            }
        }
        dismiss()
    }
}
