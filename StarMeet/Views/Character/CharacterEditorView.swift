import SwiftUI
import PhotosUI

struct CharacterEditorView: View {
    @ObservedObject var viewModel: CharacterListViewModel
    @Environment(\.dismiss) private var dismiss
    
    // 编辑模式
    var editingCharacter: AICharacter?
    @State private var isEditing: Bool = false

    @State private var name = ""
    @State private var gender = "female"
    @State private var age = 22
    @State private var personality: [String] = []
    @State private var occupation = ""
    @State private var background = ""
    @State private var relationship = "恋人"
    @State private var interactionStyle = "撒娇型"
    
    @State private var selectedItem: PhotosPickerItem?
    @State private var avatarImage: UIImage?
    @State private var avatarURL: String?
    @State private var isUploading = false

    private let genderOptions = ["female": "女生", "male": "男生"]
    private let relationshipOptions = ["恋人", "朋友", "配偶", "灵魂伴侣"]
    private let styleOptions = ["撒娇型", "温柔型", "活泼型", "御姐型", "可爱型"]
    
    private let personalityOptions = [
        "温柔", "体贴", "活泼", "可爱", "内向", "外向",
        "浪漫", "幽默", "成熟", "单纯", "聪明", "粘人",
        "傲娇", "贤惠", "率真", "感性"
    ]
    
    private let apiClient = APIClient.shared

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack {
                        Spacer()
                        avatarPreview
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }

                Section("基本信息") {
                    TextField("名字", text: $name)

                    Picker("性别", selection: $gender) {
                        ForEach(Array(genderOptions.keys), id: \.self) { key in
                            Text(genderOptions[key]!).tag(key)
                        }
                    }

                    Stepper("年龄: \(age)", value: $age, in: 18...60)

                    TextField("职业（选填）", text: $occupation)
                }

                Section("性格特征") {
                    // 显示已选数量提示
                    HStack {
                        Text("性格特征")
                            .font(.subheadline)
                        Spacer()
                        Text("\(personality.count)/6 已选")
                            .font(.caption)
                            .foregroundColor(personality.count >= 6 ? .orange : .secondary)
                    }
                    
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 10) {
                        ForEach(personalityOptions, id: \.self) { trait in
                            PersonalityChip(
                                title: trait,
                                isSelected: personality.contains(trait),
                                action: {
                                    if personality.contains(trait) {
                                        personality.removeAll { $0 == trait }
                                    } else if personality.count < 6 {
                                        // 最多选择6个
                                        personality.append(trait)
                                    }
                                }
                            )
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section("关系设定") {
                    Picker("关系", selection: $relationship) {
                        ForEach(relationshipOptions, id: \.self) { option in
                            Text(option).tag(option)
                        }
                    }

                    Picker("互动风格", selection: $interactionStyle) {
                        ForEach(styleOptions, id: \.self) { option in
                            Text(option).tag(option)
                        }
                    }
                }

                Section("角色背景") {
                    TextEditor(text: $background)
                        .frame(minHeight: 100)
                }
            }
            .navigationTitle(isEditing ? "编辑角色" : "创建角色")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "保存" : "创建") {
                        if isEditing {
                            saveCharacter()
                        } else {
                            createCharacter()
                        }
                    }
                    .disabled(name.isEmpty)
                }
            }
            .onAppear {
                if let character = editingCharacter {
                    isEditing = true
                    name = character.name
                    gender = character.gender
                    age = character.age ?? 22
                    personality = character.personality
                    occupation = character.occupation ?? ""
                    background = character.background ?? ""
                    relationship = character.relationship
                    interactionStyle = character.interaction_style ?? "撒娇型"
                    avatarURL = character.avatar
                }
            }
        }
    }

    private var avatarPreview: some View {
        PhotosPicker(selection: $selectedItem, matching: .images) {
            ZStack {
                if let image = avatarImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 100, height: 100)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                } else if let urlString = avatarURL, let url = URL(string: urlString) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        Circle()
                            .fill(Color.gray.opacity(0.15))
                    }
                    .frame(width: 100, height: 100)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white, lineWidth: 2))
                } else {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: gender == "male" ? [Color.blue, Color.blue.opacity(0.6)] : [DesignSystem.Colors.primary, DesignSystem.Colors.secondary],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 100, height: 100)
                    
                    Image(systemName: "camera.fill")
                        .font(.system(size: 30))
                        .foregroundColor(.white)
                }
                
                if isUploading {
                    ZStack {
                        Color.black.opacity(0.3)
                            .clipShape(Circle())
                        ProgressView()
                            .tint(.white)
                    }
                    .frame(width: 100, height: 100)
                }
            }
            .padding()
        }
        .onChange(of: selectedItem) { newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    await MainActor.run {
                        self.avatarImage = image
                        self.uploadAvatar(image)
                    }
                }
            }
        }
    }
    
    private func uploadAvatar(_ image: UIImage) {
        isUploading = true
        AliyunOSSManager.shared.uploadImage(image, path: "avatars") { result in
            isUploading = false
            switch result {
            case .success(let url):
                self.avatarURL = url
            case .failure(let error):
                print("Upload failed: \(error.localizedDescription)")
            }
        }
    }

    private func createCharacter() {
        viewModel.createCharacter(
            name: name,
            avatar: avatarURL,
            gender: gender,
            age: age,
            personality: personality,
            occupation: occupation.isEmpty ? nil : occupation,
            background: background.isEmpty ? nil : background,
            relationship: relationship,
            interactionStyle: interactionStyle
        )
        dismiss()
    }
    
    private func saveCharacter() {
        guard let character = editingCharacter else { return }
        
        apiClient.updateCharacter(
            characterID: character.character_id,
            name: name,
            avatar: avatarURL,
            personality: personality,
            background: background.isEmpty ? nil : background
        ) { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    dismiss()
                case .failure(let error):
                    print("Update failed: \(error.localizedDescription)")
                }
            }
        }
    }
}

struct PersonalityChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? DesignSystem.Colors.primary : Color.gray.opacity(0.1))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(20)
        }
    }
}
