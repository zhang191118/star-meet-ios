import SwiftUI

// MARK: - 记忆视图
struct MemoryView: View {
    @StateObject private var viewModel: MemoryViewModel
    @State private var showAddMemory = false
    @State private var selectedMemoryType: String?
    @State private var searchText = ""
    private let initialMemoryType: String?

    init(initialCharacterID: String? = nil, initialMemoryType: String? = nil) {
        self.initialMemoryType = initialMemoryType
        _viewModel = StateObject(
            wrappedValue: MemoryViewModel(
                preferredCharacterID: initialCharacterID,
                preferredMemoryType: initialMemoryType
            )
        )
        _selectedMemoryType = State(initialValue: initialMemoryType)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                memoryBackground

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        memorySearchBar
                        memoryHeader

                        if viewModel.isLoading && viewModel.memories.isEmpty {
                            loadingView
                        } else if viewModel.memories.isEmpty {
                            emptyStateView
                        } else {
                            memoryListView
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                    .padding(.bottom, 120)
                }
            }
            .navigationTitle("记忆")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showAddMemory = true }) {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Circle())
                    }
                }
            }
            .sheet(isPresented: $showAddMemory) {
                if let characterID = viewModel.selectedCharacterID {
                    AddMemoryView(viewModel: viewModel, characterID: characterID)
                } else {
                    Text("请先创建角色")
                        .alert("提示", isPresented: $showAddMemory) {
                            Button("确定", role: .cancel) {}
                        }
                }
            }
            .onChange(of: searchText) { newValue in
                viewModel.searchMemories(query: newValue)
            }
            .onAppear {
                viewModel.loadData()
            }
        }
    }

    private var memorySearchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(Color.white.opacity(0.55))

            ZStack(alignment: .leading) {
                if searchText.isEmpty {
                    Text("搜索记忆")
                        .foregroundColor(Color.white.opacity(0.34))
                }

                TextField("", text: $searchText)
                    .foregroundColor(.white)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.white.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private var memoryBackground: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: "120D20"),
                    Color(hex: "19132A"),
                    Color(hex: "130F24")
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color(hex: "EC4899").opacity(0.16))
                .frame(width: 250, height: 250)
                .blur(radius: 44)
                .offset(x: -130, y: -260)

            Circle()
                .fill(Color(hex: "7C8DFF").opacity(0.16))
                .frame(width: 220, height: 220)
                .blur(radius: 50)
                .offset(x: 150, y: -170)
        }
    }

    private var memoryHeader: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("记住重要的事")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Text(memorySummary)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color.white.opacity(0.72))
                .lineSpacing(4)

            HStack(spacing: 10) {
                memoryHeroChip(icon: "brain.head.profile", title: "\(viewModel.memories.count) 条已整理")
                memoryHeroChip(icon: "sparkles", title: selectedCharacterName)
            }
        }
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
                .tint(.white)
            Text("正在整理记忆...")
                .foregroundColor(Color.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 80)
    }

    private var emptyStateView: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "EC4899").opacity(0.24), Color(hex: "7C8DFF").opacity(0.24)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)

                Image(systemName: "brain.head.profile")
                    .font(.system(size: 50))
                    .foregroundColor(.white)
            }

            VStack(spacing: 12) {
                Text("暂无记忆")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text(emptyStateSubtitle)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }

            if !viewModel.characters.isEmpty {
                Button(action: { showAddMemory = true }) {
                    HStack {
                        Image(systemName: "plus")
                        Text("添加一条")
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                    .background(Color(hex: "EC4899"))
                    .clipShape(Capsule())
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private var memoryListView: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 14) {
                sectionTitle(title: "角色切换", subtitle: nil)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(viewModel.characters) { character in
                            CharacterChip(
                                name: character.name,
                                isSelected: viewModel.selectedCharacterID == character.character_id,
                                action: {
                                    viewModel.selectCharacter(character.character_id)
                                }
                            )
                        }
                    }
                }
            }

            if viewModel.isSearching || viewModel.errorMessage != nil || viewModel.statusMessage != nil {
                statusBanner
            }

            VStack(alignment: .leading, spacing: 16) {
                sectionTitle(title: "记忆概览", subtitle: nil)

                VStack(spacing: 14) {
                    statsSection
                    memoryTrustSection
                }
            }

            VStack(alignment: .leading, spacing: 14) {
                sectionTitle(title: "按类型查看", subtitle: nil)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        FilterChip(
                            title: "全部",
                            isSelected: selectedMemoryType == nil,
                            action: { selectedMemoryType = nil }
                        )

                        ForEach(memoryTypes, id: \.0) { type in
                            FilterChip(
                                title: type.1,
                                isSelected: selectedMemoryType == type.0,
                                action: { selectedMemoryType = type.0 }
                            )
                        }
                    }
                }
            }

            if let focusBannerText {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "scope")
                        .foregroundColor(Color(hex: "EC4899"))

                    Text(focusBannerText)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.72))
                        .lineSpacing(3)

                    Spacer()
                }
                .padding(14)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 14) {
                sectionTitle(title: "记忆列表", subtitle: nil)

                ForEach(filteredMemories) { memory in
                    MemoryRowView(
                        memory: memory,
                        isHighlighted: shouldHighlight(memory)
                    )
                    .contextMenu {
                        Button(role: .destructive) {
                            viewModel.deleteMemory(memory)
                        } label: {
                            Text("删除记忆")
                        }
                    }
                }
            }
        }
        .refreshable {
            viewModel.loadData()
        }
    }

    private var filteredMemories: [Memory] {
        if let type = selectedMemoryType {
            return viewModel.memories.filter { $0.memory_type == type }
        }
        return viewModel.memories
    }

    private var emptyStateSubtitle: String {
        if !searchText.isEmpty {
            return "没有找到和“\(searchText)”相关的记忆。"
        }
        if viewModel.characters.isEmpty {
            return "创建角色后，这里会慢慢记住你们。"
        }
        return "聊得越多，这里记得越多。"
    }

    private var statusBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            if viewModel.isSearching {
                Label("正在搜索记忆...", systemImage: "magnifyingglass")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(hex: "EC4899"))
            } else if let errorMessage = viewModel.errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(hex: "FDBA74"))
            } else if let statusMessage = viewModel.statusMessage {
                Label(statusMessage, systemImage: "checkmark.circle.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(hex: "EC4899"))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var focusBannerText: String? {
        guard let initialMemoryType else { return nil }
        return "当前只看\(memoryTypeTitle(initialMemoryType))。"
    }

    private var statsSection: some View {
        HStack(spacing: 12) {
            StatCard(
                title: "事实",
                count: viewModel.stats.factCount,
                icon: "star.fill",
                color: .blue
            )
            StatCard(
                title: "事件",
                count: viewModel.stats.eventCount,
                icon: "calendar",
                color: .orange
            )
            StatCard(
                title: "偏好",
                count: viewModel.stats.preferenceCount,
                icon: "heart.fill",
                color: .pink
            )
            StatCard(
                title: "情绪",
                count: viewModel.stats.emotionCount,
                icon: "face.smiling",
                color: .purple
            )
        }
    }

    private var memoryTrustSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.shield.fill")
                    .foregroundColor(Color(hex: "EC4899"))
                Text("记忆规则")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
            }

            Text("手动补充的内容优先；如果自动记忆不准确，删掉即可。")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color.white.opacity(0.7))
                .lineSpacing(4)
                .lineLimit(2)

            HStack(spacing: 10) {
                MemoryTrustChip(title: "手动记忆优先", icon: "pencil.circle.fill", tint: .pink)
                MemoryTrustChip(title: "自动记忆可删改", icon: "wand.and.stars", tint: .purple)
            }
        }
    }

    private func deleteMemory(at offsets: IndexSet) {
        for index in offsets {
            let memory = filteredMemories[index]
            viewModel.deleteMemory(memory)
        }
    }

    private func shouldHighlight(_ memory: Memory) -> Bool {
        guard let selectedMemoryType else { return false }
        return memory.memory_type == selectedMemoryType && memory.source != "auto"
    }

    private func memoryTypeTitle(_ type: String) -> String {
        memoryTypes.first(where: { $0.0 == type })?.1 ?? "相关"
    }

    private var memoryTypes: [(String, String)] {
        [("fact", "事实"), ("event", "事件"), ("preference", "偏好"), ("emotion", "情绪")]
    }

    private var selectedCharacterName: String {
        viewModel.characters.first(where: { $0.character_id == viewModel.selectedCharacterID })?.name ?? "全部关系"
    }

    private var memorySummary: String {
        if viewModel.memories.isEmpty {
            return "重要的话会留在这里。"
        }

        return "这里是 \(selectedCharacterName) 的记忆。"
    }

    private func memoryHeroChip(icon: String, title: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundColor(Color.white.opacity(0.84))
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.08))
        .clipShape(Capsule())
    }

    private func sectionTitle(title: String, subtitle: String?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.64))
                    .lineSpacing(3)
            }
        }
    }
}

// MARK: - 角色选择芯片
struct CharacterChip: View {
    let name: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "F472B6"), Color(hex: "8B5CF6")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 24, height: 24)

                Text(name)
                    .font(.subheadline)
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(isSelected ? Color(hex: "EC4899") : Color.white.opacity(0.08))
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 筛选芯片
struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(isSelected ? Color(hex: "EC4899") : Color.white.opacity(0.08))
                )
                .foregroundColor(.white.opacity(isSelected ? 1 : 0.82))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 统计卡片
struct StatCard: View {
    let title: String
    let count: Int
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)

            Text("\(count)")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.white)

            Text(title)
                .font(.caption)
                .foregroundColor(Color.white.opacity(0.58))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(color.opacity(0.16))
        .cornerRadius(16)
    }
}

struct MemoryTrustChip: View {
    let title: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundColor(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(tint.opacity(0.12))
        .clipShape(Capsule())
    }
}

// MARK: - 记忆行视图
struct MemoryRowView: View {
    let memory: Memory
    let isHighlighted: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // 头部
            HStack {
                // 类型标签
                Text(memoryTypeLabel)
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(memoryTypeColor.opacity(0.2))
                    .foregroundColor(memoryTypeColor)
                    .cornerRadius(4)

                Spacer()

                // 重要性
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { index in
                        Image(systemName: index < memory.importance ? "star.fill" : "star")
                            .font(.caption2)
                            .foregroundColor(index < memory.importance ? .yellow : .gray)
                    }
                }

                // 时间
                if memory.created_at > 0 {
                    Text(formatTime(memory.created_at))
                        .font(.caption)
                        .foregroundColor(Color.white.opacity(0.46))
                }
            }

            // 内容
            Text(memory.content)
                .font(.system(size: 15, weight: .medium))
                .lineLimit(3)
                .foregroundColor(.white)

            // 来源
            HStack {
                Image(systemName: memory.source == "auto" ? "wand.and.stars" : "pencil")
                    .font(.caption2)
                    .foregroundColor(Color.white.opacity(0.52))

                Text(sourceLine)
                    .font(.caption2)
                    .foregroundColor(Color.white.opacity(0.52))
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isHighlighted ? memoryTypeColor.opacity(0.18) : Color.white.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isHighlighted ? memoryTypeColor.opacity(0.36) : Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private var memoryTypeLabel: String {
        switch memory.memory_type {
        case "fact": return "事实"
        case "event": return "事件"
        case "preference": return "偏好"
        case "emotion": return "情绪"
        default: return "记忆"
        }
    }

    private var memoryTypeColor: Color {
        switch memory.memory_type {
        case "fact": return .blue
        case "event": return .orange
        case "preference": return .pink
        case "emotion": return .purple
        default: return .gray
        }
    }

    private func formatTime(_ timestamp: Int64) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd HH:mm"
        return formatter.string(from: date)
    }

    private var sourceLine: String {
        memory.source == "auto" ? "自动提取，建议校验" : "手动添加，优先级更高"
    }
}

// MARK: - 添加记忆视图
struct AddMemoryView: View {
    @ObservedObject var viewModel: MemoryViewModel
    let characterID: String
    @Environment(\.dismiss) private var dismiss

    @State private var content = ""
    @State private var memoryType = "fact"
    @State private var importance = 3

    private let memoryTypes = [
        ("fact", "事实", "如：用户喜欢蓝色"),
        ("event", "事件", "如：用户今天加班到很晚"),
        ("preference", "偏好", "如：用户喜欢听周杰伦的歌"),
        ("emotion", "情绪", "如：用户今天心情很好")
    ]

    var body: some View {
        NavigationView {
            Form {
                // 记忆内容
                Section("记忆内容") {
                    TextEditor(text: $content)
                        .frame(minHeight: 120)
                }

                // 记忆类型
                Section("记忆类型") {
                    ForEach(memoryTypes, id: \.0) { type in
                        Button(action: { memoryType = type.0 }) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(type.1)
                                        .font(.headline)
                                        .foregroundColor(.primary)

                                    Text(type.2)
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }

                                Spacer()

                                if memoryType == type.0 {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(DesignSystem.Colors.primary)
                                }
                            }
                        }
                    }
                }

                // 重要性
                Section("重要性") {
                    HStack {
                        Text("重要性")

                        Spacer()

                        Picker("重要性", selection: $importance) {
                            ForEach(1...3, id: \.self) { level in
                                HStack {
                                    ForEach(0..<level, id: \.self) { _ in
                                        Image(systemName: "star.fill")
                                            .foregroundColor(.yellow)
                                    }
                                }
                                .tag(level)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                }
            }
            .navigationTitle("添加记忆")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(viewModel.isSaving ? "保存中..." : "保存") {
                        viewModel.addMemory(content: content, memoryType: memoryType, characterID: characterID, importance: importance) { success in
                            if success {
                                dismiss()
                            }
                        }
                    }
                    .disabled(content.isEmpty || viewModel.isSaving)
                }
            }
        }
    }
}

// MARK: - 记忆视图模型
class MemoryViewModel: ObservableObject {
    @Published var memories: [Memory] = []
    @Published var characters: [AICharacter] = []
    @Published var selectedCharacterID: String?
    @Published var stats = MemoryStats()
    @Published var isLoading = false
    @Published var isSaving = false
    @Published var isSearching = false
    @Published var errorMessage: String?
    @Published var statusMessage: String?

    private let apiClient = APIClient.shared
    private let preferredCharacterID: String?
    private var searchWorkItem: DispatchWorkItem?

    init(preferredCharacterID: String? = nil, preferredMemoryType: String? = nil) {
        self.preferredCharacterID = preferredCharacterID
    }

    struct MemoryStats {
        var factCount = 0
        var eventCount = 0
        var preferenceCount = 0
        var emotionCount = 0
    }

    func loadData() {
        errorMessage = nil
        loadCharacters()
    }

    private func loadCharacters() {
        let userID = UserDefaults.standard.string(forKey: "currentUserID") ?? ""

        if userID.isEmpty {
            apiClient.getOrCreateUser { [weak self] result in
                switch result {
                case .success(let user):
                    UserDefaults.standard.set(user.user_id, forKey: "currentUserID")
                    self?.fetchCharacters()
                case .failure(let error):
                    self?.errorMessage = error.localizedDescription
                }
            }
        } else {
            fetchCharacters()
        }
    }

    private func fetchCharacters() {
        let userID = UserDefaults.standard.string(forKey: "currentUserID") ?? ""
        guard !userID.isEmpty else { return }

        apiClient.getCharacterList() { [weak self] result in
            switch result {
            case .success(let response):
                self?.characters = response.list
                guard let self else { return }

                if let preferredCharacterID = self.preferredCharacterID,
                   response.list.contains(where: { $0.character_id == preferredCharacterID }) {
                    self.selectedCharacterID = preferredCharacterID
                } else if self.selectedCharacterID == nil, let firstCharacter = response.list.first {
                    self.selectedCharacterID = firstCharacter.character_id
                }

                if self.selectedCharacterID != nil {
                    self.loadMemories()
                } else {
                    self.memories = []
                    self.statusMessage = "先创建一个角色，记忆页才会有可管理的内容。"
                }
            case .failure(let error):
                self?.errorMessage = error.localizedDescription
            }
        }
    }

    func selectCharacter(_ characterID: String) {
        selectedCharacterID = characterID
        loadMemories()
    }

    func loadMemories() {
        guard let characterID = selectedCharacterID else { return }
        let userID = UserDefaults.standard.string(forKey: "currentUserID") ?? ""

        guard !userID.isEmpty else { return }

        isLoading = true
        isSearching = false
        errorMessage = nil

        apiClient.getMemoryList(characterID: characterID) { [weak self] result in
            self?.isLoading = false

            switch result {
            case .success(let response):
                self?.memories = response.list
                self?.calculateStats()
                self?.statusMessage = response.list.isEmpty ? "当前角色还没有沉淀出记忆，可以先手动补几条重要信息。" : nil
            case .failure(let error):
                self?.errorMessage = error.localizedDescription
            }
        }
    }

    private func calculateStats() {
        stats.factCount = memories.filter { $0.memory_type == "fact" }.count
        stats.eventCount = memories.filter { $0.memory_type == "event" }.count
        stats.preferenceCount = memories.filter { $0.memory_type == "preference" }.count
        stats.emotionCount = memories.filter { $0.memory_type == "emotion" }.count
    }

    func addMemory(content: String, memoryType: String, characterID: String, importance: Int = 3, completion: @escaping (Bool) -> Void = { _ in }) {
        guard !characterID.isEmpty else { return }
        isSaving = true
        errorMessage = nil

        apiClient.addMemory(characterID: characterID, content: content, memoryType: memoryType) { [weak self] result in
            guard let self else {
                completion(false)
                return
            }

            self.isSaving = false
            switch result {
            case .success(let memory):
                var newMemory = memory
                newMemory.importance = importance
                self.memories.insert(newMemory, at: 0)
                self.calculateStats()
                self.statusMessage = "已补充一条\(self.memoryTypeTitle(memoryType))记忆。"
                self.errorMessage = nil
                ToastManager.shared.success("记忆已保存")
                completion(true)
            case .failure(let error):
                self.errorMessage = error.localizedDescription
                self.statusMessage = nil
                ToastManager.shared.error("记忆保存失败，请稍后重试")
                completion(false)
            }
        }
    }

    func deleteMemory(_ memory: Memory) {
        let snapshot = memories
        memories.removeAll { $0.memory_id == memory.memory_id }
        calculateStats()
        statusMessage = "正在删除记忆..."

        apiClient.deleteMemory(memoryID: memory.memory_id) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success:
                self.statusMessage = "已删除一条记忆。"
                self.errorMessage = nil
                ToastManager.shared.success("记忆已删除")
            case .failure(let error):
                self.memories = snapshot
                self.calculateStats()
                self.errorMessage = error.localizedDescription
                self.statusMessage = nil
                ToastManager.shared.error("删除失败，已恢复原记录")
            }
        }
    }
    
    func searchMemories(query: String) {
        searchWorkItem?.cancel()
        errorMessage = nil

        if query.isEmpty {
            isSearching = false
            statusMessage = nil
            loadMemories()
            return
        }
        
        guard let characterID = selectedCharacterID else { return }

        isSearching = true
        let workItem = DispatchWorkItem { [weak self] in
            self?.apiClient.searchMemories(characterID: characterID, query: query) { result in
                guard let self else { return }
                self.isSearching = false
                switch result {
                case .success(let response):
                    self.memories = response.list
                    self.calculateStats()
                    self.statusMessage = response.list.isEmpty
                        ? "没有找到和“\(query)”相关的记忆。"
                        : "已找到 \(response.list.count) 条和“\(query)”相关的记忆。"
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                    self.statusMessage = nil
                }
            }
        }
        searchWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: workItem)
    }

    private func memoryTypeTitle(_ type: String) -> String {
        switch type {
        case "fact":
            return "事实"
        case "event":
            return "事件"
        case "preference":
            return "偏好"
        case "emotion":
            return "情绪"
        default:
            return "相关"
        }
    }
}
