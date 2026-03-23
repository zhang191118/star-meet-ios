import SwiftUI

struct CharacterCustomizeView: View {
    let character: AICharacter
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedSpeechTone: String = ""
    @State private var selectedPersonalityTags: [String] = []
    @State private var selectedHobbies: [String] = []
    @State private var selectedCatchphrases: [String] = []
    @State private var selectedInteractionMode: String = "active"
    @State private var appearance: String = ""
    @State private var birthday: String = ""
    @State private var constellation: String = ""
    @State private var strengths: String = ""
    @State private var weaknesses: String = ""
    
    @State private var isSaving = false
    @State private var showAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationView {
            Form {
                // 说话语气
                Section("说话语气") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(CharacterCustomizeOptions.speechTones, id: \.self) { tone in
                                ChoiceChip(
                                    title: tone,
                                    isSelected: selectedSpeechTone == tone
                                ) {
                                    selectedSpeechTone = tone
                                }
                            }
                        }
                    }
                }
                
                // 性格标签
                Section("性格标签（可多选）") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(CharacterCustomizeOptions.personalityTags, id: \.self) { tag in
                                ChoiceChip(
                                    title: tag,
                                    isSelected: selectedPersonalityTags.contains(tag)
                                ) {
                                    if selectedPersonalityTags.contains(tag) {
                                        selectedPersonalityTags.removeAll { $0 == tag }
                                    } else {
                                        selectedPersonalityTags.append(tag)
                                    }
                                }
                            }
                        }
                    }
                }
                
                // 爱好
                Section("爱好（可多选）") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(CharacterCustomizeOptions.hobbyOptions, id: \.self) { hobby in
                                ChoiceChip(
                                    title: hobby,
                                    isSelected: selectedHobbies.contains(hobby)
                                ) {
                                    if selectedHobbies.contains(hobby) {
                                        selectedHobbies.removeAll { $0 == hobby }
                                    } else {
                                        selectedHobbies.append(hobby)
                                    }
                                }
                            }
                        }
                    }
                }
                
                // 口头禅
                Section("口头禅（可多选）") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(CharacterCustomizeOptions.catchphraseOptions, id: \.self) { phrase in
                                ChoiceChip(
                                    title: phrase,
                                    isSelected: selectedCatchphrases.contains(phrase)
                                ) {
                                    if selectedCatchphrases.contains(phrase) {
                                        selectedCatchphrases.removeAll { $0 == phrase }
                                    } else {
                                        selectedCatchphrases.append(phrase)
                                    }
                                }
                            }
                        }
                    }
                }
                
                // 互动模式
                Section("互动模式") {
                    Picker("选择模式", selection: $selectedInteractionMode) {
                        ForEach(CharacterCustomizeOptions.interactionModes, id: \.0) { mode in
                            Text(mode.1).tag(mode.0)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                // 外貌描述
                Section("外貌描述") {
                    TextEditor(text: $appearance)
                        .frame(height: 80)
                        .placeholder("描述角色的外貌特征...")
                }
                
                // 生日和星座
                Section("生日信息") {
                    HStack {
                        TextField("生日", text: $birthday)
                            .keyboardType(.numberPad)
                        Text("月/DD")
                    }
                    
                    Picker("星座", selection: $constellation) {
                        Text("选择星座").tag("")
                        ForEach(CharacterCustomizeOptions.constellations, id: \.self) {星座 in
                            Text(星座).tag(星座)
                        }
                    }
                }
                
                // 个性描述
                Section("个性描述") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("优点")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("描述角色的优点...", text: $strengths)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("缺点")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("描述角色的缺点(可以有小的坏习惯)...", text: $weaknesses)
                    }
                }
            }
            .navigationTitle("角色定制")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        saveConfig()
                    }
                    .disabled(isSaving)
                }
            }
            .alert("提示", isPresented: $showAlert) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(alertMessage)
            }
            .onAppear {
                loadCurrentConfig()
            }
        }
    }
    
    private func loadCurrentConfig() {
        APIClient.shared.getCharacterConfig(characterID: character.character_id) { result in
            switch result {
            case .success(let config):
                selectedSpeechTone = config.speech_tone ?? ""
                selectedPersonalityTags = config.personality ?? []
                selectedHobbies = config.hobbies ?? []
                selectedCatchphrases = config.catchphrases ?? []
                selectedInteractionMode = config.interaction_mode ?? "active"
                appearance = config.appearance ?? ""
                birthday = config.birthday ?? ""
                constellation = config.constellation ?? ""
                strengths = config.strengths ?? ""
                weaknesses = config.weaknesses ?? ""
            case .failure:
                break
            }
        }
    }
    
    private func saveConfig() {
        isSaving = true
        
        APIClient.shared.updateCharacterConfig(
            characterID: character.character_id,
            speechTone: selectedSpeechTone,
            personality: selectedPersonalityTags,
            hobbies: selectedHobbies,
            catchphrases: selectedCatchphrases,
            strengths: strengths,
            weaknesses: weaknesses,
            interactionMode: selectedInteractionMode,
            appearance: appearance,
            birthday: birthday,
            constellation: constellation,
            personalityTags: selectedPersonalityTags
        ) { result in
            isSaving = false
            
            switch result {
            case .success:
                alertMessage = "保存成功！"
                showAlert = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    dismiss()
                }
            case .failure(let error):
                alertMessage = "保存失败: \(error.localizedDescription)"
                showAlert = true
            }
        }
    }
}

// MARK: - 选择标签组件
struct ChoiceChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.blue : Color.gray.opacity(0.2))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(16)
        }
    }
}

#Preview {
    CharacterCustomizeView(character: AICharacter(
        character_id: "test",
        name: "测试角色"
    ))
}
