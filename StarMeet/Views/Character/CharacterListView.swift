import SwiftUI

struct CharacterListView: View {
    @StateObject private var viewModel = CharacterListViewModel()
    @State private var showCreateSheet = false
    @State private var searchText = ""
    @State private var selectedCategory = "全部"
    @State private var statusMessage = ""
    @State private var encounteredCharacterForChat: AICharacter?

    private let categories = ["全部", "推荐", "恋人", "朋友", "导师", "虚拟偶像", "萌宠", "二次元", "职业"]

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundLayer

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        headerSection
                        segmentControl

                        if !statusMessage.isEmpty {
                            statusBanner
                        }

                        if viewModel.selectedTab == 0 {
                            discoveryContent
                        } else {
                            myCompanionsContent
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                    .padding(.bottom, 120)
                }
                .refreshable {
                    viewModel.refreshAll()
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showCreateSheet) {
                CharacterEditorView(viewModel: viewModel)
            }
            .fullScreenCover(item: $encounteredCharacterForChat) { character in
                NavigationStack {
                    chatDestination(for: character)
                }
            }
            .onAppear {
                if viewModel.characters.isEmpty && viewModel.myCharacters.isEmpty {
                    viewModel.loadCharacters()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .navigateToDiscoveryTab)) { _ in
                viewModel.selectedTab = 0
                statusMessage = ""
                searchText = ""
                selectedCategory = "全部"
                if viewModel.characters.isEmpty {
                    viewModel.loadCharacters()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .conversationDidChange)) { _ in
                guard !viewModel.currentUserID.isEmpty else { return }
                viewModel.loadMyCharacters()
            }
        }
    }

    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: "120D20"),
                    Color(hex: "1B1230"),
                    DesignSystem.Colors.background
                ],
                startPoint: .topLeading,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color(hex: "FB7185").opacity(0.16))
                .frame(width: 260, height: 260)
                .blur(radius: 48)
                .offset(x: -150, y: -260)

            Circle()
                .fill(Color(hex: "6366F1").opacity(0.18))
                .frame(width: 220, height: 220)
                .blur(radius: 46)
                .offset(x: 150, y: -170)
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(viewModel.selectedTab == 0 ? "发现" : "我的陪伴")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(Color.white.opacity(0.62))

                    Text(viewModel.selectedTab == 0 ? "遇见想继续聊下去的角色" : "把熟悉的人留在手边")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .lineSpacing(4)

                    Text(viewModel.selectedTab == 0 ? "先看感觉，再开始聊天。" : "常聊的关系会更快回到眼前。")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.64))
                }

                Spacer()

                HStack(spacing: 10) {
                    Button {
                        viewModel.refreshAll()
                    } label: {
                        topIcon(systemName: "arrow.clockwise")
                    }
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                searchBar

                if viewModel.selectedTab == 0 {
                    categoryChips
                    recommendationContextBar
                }
            }
        }
    }

    private var segmentControl: some View {
        Picker("角色", selection: $viewModel.selectedTab) {
            Text("发现").tag(0)
            Text("我的").tag(1)
        }
        .pickerStyle(.segmented)
        .onChange(of: viewModel.selectedTab) { newValue in
            if newValue == 1 && viewModel.myCharacters.isEmpty {
                viewModel.loadMyCharacters()
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(Color.white.opacity(0.55))

            ZStack(alignment: .leading) {
                if searchText.isEmpty {
                    Text(viewModel.selectedTab == 0 ? "搜索角色或关系感" : "搜索你的角色")
                        .foregroundColor(Color.white.opacity(0.34))
                }

                TextField("", text: $searchText)
                    .foregroundColor(.white)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onChange(of: searchText) { _ in
                        handleSearchChange()
                    }
            }

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                    handleSearchChange()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(Color.white.opacity(0.45))
                }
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

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(categories, id: \.self) { category in
                    Button {
                        selectedCategory = category
                        performDiscoverySearch()
                    } label: {
                        Text(category)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(selectedCategory == category ? .white : Color.white.opacity(0.74))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(selectedCategory == category ? Color(hex: "F43F8D") : Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var statusBanner: some View {
        Text(statusMessage)
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(Color(hex: "FDE68A"))
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var recommendationContextBar: some View {
        HStack(spacing: 10) {
            miniFilterBadge(icon: "sparkles", text: currentDiscoveryContextTitle)
            miniFilterBadge(icon: "heart.text.square.fill", text: "\(viewModel.characters.count) 位待选")

            if !searchText.isEmpty {
                miniFilterBadge(icon: "magnifyingglass", text: "搜索中")
            }

            Spacer(minLength: 0)
        }
    }

    private var discoveryContent: some View {
        VStack(alignment: .leading, spacing: 22) {
            if viewModel.isLoading && viewModel.characters.isEmpty {
                loadingBlock(title: "正在匹配更适合你的角色")
            } else if viewModel.characters.isEmpty {
                discoveryEmptyState
            } else {
                if let spotlight = viewModel.characters.first {
                    discoverySpotlight(spotlight) {
                        encounter(spotlight, startChatOnSuccess: true)
                    }
                }

                featuredRail
                discoveryGrid
            }
        }
    }

    private var myCompanionsContent: some View {
        VStack(alignment: .leading, spacing: 22) {
            if viewModel.isLoading && viewModel.myCharacters.isEmpty {
                loadingBlock(title: "正在加载你的陪伴关系")
            } else if filteredMyCharacters.isEmpty {
                myEmptyState
            } else {
                if let lead = filteredMyCharacters.first {
                    myLeadCard(lead)
                }

                myHorizontalRail
                myGrid
            }
        }
    }

    private func discoverySpotlight(_ character: AICharacter, onEncounter: @escaping () -> Void) -> some View {
        let spotlightHeight: CGFloat = 248

        return VStack(alignment: .leading, spacing: 16) {
            sectionHeader(
                eyebrow: "一眼心动",
                title: "先从这位开始",
                subtitle: nil
            )

            VStack(alignment: .leading, spacing: 14) {
                ZStack(alignment: .bottomLeading) {
                    AsyncImage(url: URL(string: character.avatar ?? "")) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        LinearGradient(
                            colors: [
                                character.gender == "male" ? Color(hex: "2563EB") : Color(hex: "EC4899"),
                                Color(hex: "7C3AED")
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    }
                    .frame(height: spotlightHeight)
                    .clipped()

                    LinearGradient(
                        colors: [.black.opacity(0.86), .black.opacity(0.18), .clear],
                        startPoint: .bottom,
                        endPoint: .top
                    )

                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            capsuleLabel(text: character.relationship, icon: "heart.fill")
                            capsuleLabel(text: character.interaction_style ?? "高互动", icon: "message.badge.fill")
                        }

                        Text(character.name)
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundColor(.white)

                        Text(discoveryOpening(for: character))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(Color.white.opacity(0.88))
                            .lineSpacing(3)
                            .lineLimit(2)
                    }
                    .padding(16)
                }
                .frame(height: spotlightHeight)
                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )

                HStack(spacing: 10) {
                    NavigationLink(destination: detailDestination(for: character)) {
                        HStack(spacing: 8) {
                            Image(systemName: "person.text.rectangle.fill")
                            Text("看看")
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(action: onEncounter) {
                        HStack(spacing: 8) {
                            Image(systemName: "heart.circle.fill")
                            Text(viewModel.isEncountering ? "准备中" : "开聊")
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                        .background(
                            LinearGradient(
                                colors: [Color(hex: "F43F8D"), Color(hex: "8B5CF6")],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isEncountering)
                }

            }
            .padding(16)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
            )
        }
    }

    private var discoveryStatsStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                DiscoveryMetricPill(title: "可邂逅", value: "\(viewModel.characters.count)", icon: "sparkles", tint: Color(hex: "FB7185"))
                DiscoveryMetricPill(title: "高热度", value: "\(viewModel.characters.filter { ($0.chat_count + ($0.affection ?? 0)) > 0 }.count)", icon: "flame.fill", tint: Color(hex: "8B5CF6"))
                DiscoveryMetricPill(title: "已拥有", value: "\(viewModel.myCharacters.count)", icon: "heart.fill", tint: Color(hex: "F59E0B"))
            }
        }
    }

    private var featuredRail: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(
                eyebrow: "精选角色",
                title: "这些角色也值得看看",
                subtitle: nil
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(viewModel.characters.prefix(6)) { character in
                        FeaturedDiscoveryCard(
                            character: character,
                            reason: recommendationReason(for: character),
                            detailDestination: detailDestination(for: character)
                        )
                        .frame(width: 240)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var discoveryGrid: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(
                eyebrow: "继续发现",
                title: "再看看别的选择",
                subtitle: nil
            )

            LazyVGrid(columns: gridColumns, spacing: 16) {
                ForEach(viewModel.characters) { character in
                    DiscoveryCharacterCard(
                        character: character,
                        reason: recommendationReason(for: character),
                        detailDestination: detailDestination(for: character),
                        isEncountering: viewModel.isEncountering,
                        onEncounter: {
                            encounter(character, startChatOnSuccess: true)
                        }
                    )
                }
            }
        }
    }

    private var myStatsSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                DiscoveryMetricPill(title: "已邂逅", value: "\(filteredMyCharacters.count)", icon: "heart.circle.fill", tint: Color(hex: "FB7185"))
                DiscoveryMetricPill(title: "高好感", value: "\(filteredMyCharacters.filter { ($0.affection ?? 0) >= 60 }.count)", icon: "star.fill", tint: Color(hex: "F59E0B"))
                DiscoveryMetricPill(title: "常在聊", value: "\(filteredMyCharacters.filter { $0.chat_count > 0 }.count)", icon: "message.fill", tint: Color(hex: "6366F1"))
                DiscoveryMetricPill(title: "收藏过", value: "\(filteredMyCharacters.filter { $0.favorite_count > 0 }.count)", icon: "bookmark.fill", tint: Color(hex: "22C55E"))
            }
        }
    }

    private func myLeadCard(_ character: AICharacter) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(
                eyebrow: "继续你最熟悉的那位",
                title: "先回到最容易接上话题的关系",
                subtitle: nil
            )

            ZStack(alignment: .bottomLeading) {
                AsyncImage(url: URL(string: character.bg_image ?? character.avatar ?? "")) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    LinearGradient(
                        colors: [Color(hex: "0F172A"), Color(hex: "4C1D95"), Color(hex: "DB2777")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .frame(height: 250)
                .clipped()

                LinearGradient(
                    colors: [.black.opacity(0.82), .clear],
                    startPoint: .bottom,
                    endPoint: .top
                )

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            capsuleLabel(text: character.relationship, icon: "heart.fill")
                        if let affection = character.affection {
                            capsuleLabel(text: "好感 \(affection)", icon: "sparkles")
                        }
                    }

                    Text(character.name)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text(character.background ?? "继续这段关系，把今天没聊完的话题接上。")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.8))
                        .lineLimit(1)

                    Text("聊过 \(character.chat_count) 次 · 喜欢 \(character.favorite_count)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.66))

                    HStack(spacing: 10) {
                        NavigationLink(destination: chatDestination(for: character)) {
                            HStack(spacing: 8) {
                                Image(systemName: "message.fill")
                                Text("继续聊天")
                            }
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(Color(hex: "8B5CF6"))
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)

                        NavigationLink(destination: ownedDetailDestination(for: character)) {
                            HStack(spacing: 8) {
                                Image(systemName: "person.text.rectangle.fill")
                                Text("看档案")
                            }
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(22)
            }
            .frame(height: 250)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
    }

    private var myHorizontalRail: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(
                eyebrow: "随手切换",
                title: "把常聊对象留在手边",
                subtitle: nil
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(filteredMyCharacters.prefix(8)) { character in
                        MyCompanionRailCard(
                            character: character,
                            chatDestination: chatDestination(for: character),
                            detailDestination: ownedDetailDestination(for: character)
                        )
                        .frame(width: 160)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var myGrid: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(
                eyebrow: "全部陪伴",
                title: "需要时再慢慢挑",
                subtitle: nil
            )

            LazyVGrid(columns: gridColumns, spacing: 16) {
                ForEach(filteredMyCharacters) { character in
                    MyCompanionCard(
                        character: character,
                        chatDestination: chatDestination(for: character),
                        detailDestination: ownedDetailDestination(for: character)
                    )
                }
            }
        }
    }

    private var discoveryEmptyState: some View {
        emptyStatePanel(
            icon: "sparkles.rectangle.stack.fill",
            title: "暂时没刷到合适的人",
            description: "换个关键词，或者直接做一个更对味的角色。",
            tags: searchText.isEmpty ? ["先选关系", "试试推荐"] : ["关键词太长", "换个关系词"],
            buttonTitle: "创建角色",
            buttonTint: Color(hex: "F43F8D")
        ) {
            showCreateSheet = true
        }
    }

    private var myEmptyState: some View {
        emptyStatePanel(
            icon: "heart.slash.circle.fill",
            title: searchText.isEmpty ? "你的陪伴列表还是空的" : "这里没有匹配结果",
            description: searchText.isEmpty ? "先去发现页邂逅一个角色，这里就会开始变得有温度。" : "缩短一点关键词，或者回发现页看看新的人。",
            tags: searchText.isEmpty ? ["先去发现", "从推荐开始"] : ["名字", "关系", "职业"],
            buttonTitle: "去发现",
            buttonTint: Color(hex: "8B5CF6")
        ) {
            viewModel.selectedTab = 0
        }
    }

    private func loadingBlock(title: String) -> some View {
        VStack(spacing: 14) {
            ProgressView()
                .tint(.white)
                .scaleEffect(1.2)
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.72))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    private var filteredMyCharacters: [AICharacter] {
        let candidates: [AICharacter]

        if searchText.isEmpty {
            candidates = viewModel.myCharacters
        } else {
            let keyword = searchText.lowercased()
            candidates = viewModel.myCharacters.filter { character in
                character.name.lowercased().contains(keyword)
                    || (character.occupation?.lowercased().contains(keyword) ?? false)
                    || character.relationship.lowercased().contains(keyword)
                    || (character.background?.lowercased().contains(keyword) ?? false)
            }
        }

        return candidates.sorted(by: myCharacterPriority)
    }

    private func myCharacterPriority(_ first: AICharacter, _ second: AICharacter) -> Bool {
        let firstScore = (first.affection ?? 0) * 10 + first.chat_count * 8 + first.favorite_count * 3
        let secondScore = (second.affection ?? 0) * 10 + second.chat_count * 8 + second.favorite_count * 3

        if firstScore != secondScore {
            return firstScore > secondScore
        }

        if first.created_at != second.created_at {
            return first.created_at > second.created_at
        }

        return first.name.localizedCompare(second.name) == .orderedAscending
    }

    private var gridColumns: [GridItem] {
        [
            GridItem(.flexible(), spacing: 14),
            GridItem(.flexible(), spacing: 14)
        ]
    }

    private func handleSearchChange() {
        statusMessage = ""

        if viewModel.selectedTab == 0 {
            performDiscoverySearch()
        }
    }

    private func performDiscoverySearch() {
        viewModel.searchCharacters(keyword: searchText, category: selectedCategory)
    }

    private var currentDiscoveryContextTitle: String {
        if !searchText.isEmpty {
            return "最接近你的搜索"
        }
        if selectedCategory == "推荐" || selectedCategory == "全部" {
            return "为你推荐"
        }
        return selectedCategory
    }

    private func discoveryOpening(for character: AICharacter) -> String {
        if let style = character.interaction_style, !style.isEmpty {
            return "从一句轻一点的话开始，会更适合\(style)互动。"
        }

        if let occupation = character.occupation, !occupation.isEmpty {
            return "先聊聊\(occupation)的日常，会更自然。"
        }

        return "先说说你现在的状态，会更容易接上。"
    }

    private func recommendationReason(for character: AICharacter) -> String {
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !keyword.isEmpty {
            if character.name.lowercased().contains(keyword) {
                return "名字命中"
            }
            if (character.occupation?.lowercased().contains(keyword) ?? false) {
                return "职业匹配"
            }
            if character.relationship.lowercased().contains(keyword) {
                return "关系贴合"
            }
            return "气质接近"
        }

        switch selectedCategory {
        case "恋人", "朋友", "导师", "虚拟偶像", "萌宠", "二次元":
            return "氛围贴合"
        case "职业":
            return character.occupation == nil ? "设定完整" : "职业清晰"
        case "推荐", "全部":
            if let affection = character.affection, affection >= 60 {
                return "热度高"
            }
            if character.favorite_count > 0 {
                return "收藏不错"
            }
            if character.chat_count > 0 {
                return "容易复聊"
            }
            if let style = character.interaction_style, !style.isEmpty {
                return "风格明确"
            }
            return "适合长聊"
        default:
            return "适合长聊"
        }
    }

    private func encounter(_ character: AICharacter, startChatOnSuccess: Bool = false) {
        encounter(character, switchTabOnSuccess: false, startChatOnSuccess: startChatOnSuccess)
    }

    private func encounter(_ character: AICharacter, switchTabOnSuccess: Bool, startChatOnSuccess: Bool = false) {
        viewModel.encounterCharacter(character, switchToMyTabOnSuccess: switchTabOnSuccess) { success, error in
            if success {
                statusMessage = startChatOnSuccess
                    ? "已将 \(character.name) 加入陪伴列表，正在带你去聊天"
                    : "已将 \(character.name) 加入你的陪伴列表"
                if startChatOnSuccess {
                    encounteredCharacterForChat = character
                }
            } else {
                statusMessage = error ?? "邂逅失败，请稍后重试"
            }
        }
    }

    private func topIcon(systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 17, weight: .bold))
            .foregroundColor(.white)
            .frame(width: 44, height: 44)
            .background(Color.white.opacity(0.1))
            .clipShape(Circle())
    }

    private func sectionHeader(eyebrow: String, title: String, subtitle: String?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(eyebrow.uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Color.white.opacity(0.52))

            Text(title)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.64))
                    .lineSpacing(3)
            }
        }
    }

    private func miniFilterBadge(icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(text)
        }
        .font(.system(size: 11, weight: .bold))
        .foregroundColor(Color.white.opacity(0.82))
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.08))
        .clipShape(Capsule())
    }

    private func emptyStatePanel(
        icon: String,
        title: String,
        description: String,
        tags: [String],
        buttonTitle: String,
        buttonTint: Color,
        action: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 84, height: 84)

                Image(systemName: icon)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(.white.opacity(0.82))
            }

            VStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text(description)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.68))
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 8) {
                ForEach(tags, id: \.self) { tag in
                    miniFilterBadge(icon: "sparkles", text: tag)
                }
            }

            Button(action: action) {
                Text(buttonTitle)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(buttonTint)
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.vertical, 28)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private func capsuleLabel(text: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(text)
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundColor(.white)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.12))
        .clipShape(Capsule())
    }

    private func statBlock(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.56))
            Text(value)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func detailDestination(for character: AICharacter) -> some View {
        CharacterDetailView(
            character: character,
            isFromDiscovery: true,
            onStartChat: nil,
            onEncounter: { selected in
                encounter(selected, switchTabOnSuccess: false, startChatOnSuccess: true)
            }
        )
    }

    private func ownedDetailDestination(for character: AICharacter) -> some View {
        CharacterDetailView(
            character: character,
            isFromDiscovery: false,
            onStartChat: nil,
            onEncounter: nil
        )
    }

    private func chatDestination(for character: AICharacter) -> some View {
        let bgImage = character.bg_image ?? BackgroundImageService.shared.generateBackgroundImageURL(for: character)
        return ChatView(
            characterID: character.character_id,
            characterName: character.name,
            characterAvatar: character.avatar,
            characterBackground: character.background,
            bgImage: bgImage
        )
    }
}

private struct DiscoveryMetricPill: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(tint)

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.58))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.08))
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct FeaturedDiscoveryCard<Destination: View>: View {
    let character: AICharacter
    let reason: String
    let detailDestination: Destination

    var body: some View {
        NavigationLink(destination: detailDestination) {
            ZStack(alignment: .bottomLeading) {
                AsyncImage(url: URL(string: character.avatar ?? "")) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    LinearGradient(
                        colors: [
                            character.gender == "male" ? Color(hex: "2563EB") : Color(hex: "EC4899"),
                            Color(hex: "7C3AED")
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .frame(height: 280)
                .clipped()

                LinearGradient(
                    colors: [.black.opacity(0.84), .clear],
                    startPoint: .bottom,
                    endPoint: .top
                )

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        tag(text: character.relationship, tint: Color.white.opacity(0.2))
                        tag(text: reason, tint: Color(hex: "F472B6").opacity(0.22))
                    }

                    Text(character.name)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text(character.background ?? character.description ?? "适合慢慢聊熟。")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.86))
                        .lineLimit(1)
                }
                .padding(18)
            }
            .frame(height: 280)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func tag(text: String, tint: Color) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .foregroundColor(.white.opacity(0.88))
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(tint)
            .clipShape(Capsule())
    }
}

private struct DiscoveryCharacterCard<Destination: View>: View {
    let character: AICharacter
    let reason: String
    let detailDestination: Destination
    let isEncountering: Bool
    let onEncounter: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .topLeading) {
                AsyncImage(url: URL(string: character.avatar ?? "")) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    LinearGradient(
                        colors: [
                            character.gender == "male" ? Color(hex: "2563EB") : Color(hex: "EC4899"),
                            Color(hex: "7C3AED")
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .frame(height: 200)
                .clipped()

                capsuleOverlay
                    .padding(12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(character.name)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)

                        Text(character.occupation ?? character.relationship)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.58))
                            .lineLimit(1)
                    }
                }

                Text(character.background ?? character.description ?? "适合慢慢聊熟。")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.72))
                    .lineLimit(1)

                HStack(spacing: 8) {
                    tag(text: character.relationship, tint: Color.white.opacity(0.1))
                    tag(text: reason, tint: Color(hex: "F59E0B").opacity(0.24))
                }

                HStack(spacing: 8) {
                    NavigationLink(destination: detailDestination) {
                        Text("资料")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(Color.white.opacity(0.9))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        onEncounter()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "heart.circle.fill")
                            Text(isEncountering ? "准备中" : "开聊")
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            LinearGradient(
                                colors: [Color(hex: "F43F8D"), Color(hex: "8B5CF6")],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(isEncountering)
                }

            }
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
        }
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private var capsuleOverlay: some View {
        HStack(spacing: 6) {
            Image(systemName: "sparkles")
            Text(character.interaction_style ?? "高互动")
        }
        .font(.system(size: 10, weight: .bold))
        .foregroundColor(.white)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color.black.opacity(0.22))
        .clipShape(Capsule())
    }

    private func tag(text: String, tint: Color) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .foregroundColor(.white.opacity(0.88))
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(tint)
            .clipShape(Capsule())
    }
}

private struct MyCompanionRailCard<ChatDestination: View, DetailDestination: View>: View {
    let character: AICharacter
    let chatDestination: ChatDestination
    let detailDestination: DetailDestination

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .topTrailing) {
                AsyncImage(url: URL(string: character.avatar ?? "")) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    LinearGradient(
                        colors: [Color(hex: "312E81"), Color(hex: "DB2777")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .frame(width: 132, height: 170)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                NavigationLink(destination: detailDestination) {
                    Text("资料")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.24))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(10)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(character.name)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Text(character.relationship)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.58))
            }

            NavigationLink(destination: chatDestination) {
                HStack(spacing: 6) {
                    Image(systemName: "message.fill")
                    Text("继续")
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color(hex: "8B5CF6"))
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct MyCompanionCard<ChatDestination: View, DetailDestination: View>: View {
    let character: AICharacter
    let chatDestination: ChatDestination
    let detailDestination: DetailDestination

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .topLeading) {
                AsyncImage(url: URL(string: character.avatar ?? "")) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    LinearGradient(
                        colors: [Color(hex: "312E81"), Color(hex: "DB2777")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .frame(height: 200)
                .clipped()

                HStack(spacing: 6) {
                    Image(systemName: "heart.fill")
                    Text(character.relationship)
                }
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.28))
                .clipShape(Capsule())
                .padding(12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    Text(character.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Spacer()

                    Text("聊天 \(character.chat_count)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(hex: "C4B5FD"))
                }

                Text(character.background ?? "继续你们之间的专属剧情。")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.72))
                    .lineLimit(1)

                HStack(spacing: 10) {
                    NavigationLink(destination: detailDestination) {
                        Text("资料")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white.opacity(0.9))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    NavigationLink(destination: chatDestination) {
                        HStack(spacing: 6) {
                            Image(systemName: "message.fill")
                            Text("继续")
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color(hex: "8B5CF6"))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
        }
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}
