import SwiftUI

private enum SessionSearchScope: String, CaseIterable, Identifiable {
    case all
    case unread
    case pinned
    case reconnect

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "全部"
        case .unread: return "待回复"
        case .pinned: return "置顶"
        case .reconnect: return "待召回"
        }
    }

    var icon: String {
        switch self {
        case .all: return "square.grid.2x2.fill"
        case .unread: return "message.badge.fill"
        case .pinned: return "pin.fill"
        case .reconnect: return "clock.arrow.circlepath"
        }
    }
}

struct SessionSearchView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var selectedScope: SessionSearchScope = .all
    @State private var recentSessionIDs: [String] = []
    @State private var lastActiveCharacterID: String?
    @State private var lastActiveConversationAt: TimeInterval = 0
    let sessions: [Session]
    let onSelect: (Session) -> Void

    private let recentSessionStorageKey = "recent_session_search_history"
    private let activeConversationKey = "last_active_conversation_character_id"
    private let activeConversationTimeKey = "last_active_conversation_at"

    private var filteredSessions: [Session] {
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return scopedSessions
            .filter { sessionMatchesKeyword($0, keyword: keyword) }
            .sorted { lhs, rhs in
                searchScore(for: lhs, keyword: keyword) > searchScore(for: rhs, keyword: keyword)
            }
    }

    private var unreadCount: Int {
        filteredSessions.reduce(0) { $0 + $1.unread_count }
    }

    private var pinnedCount: Int {
        filteredSessions.filter { $0.is_pinned ?? false }.count
    }

    private var scopedSessions: [Session] {
        sessions.filter { matchesScope($0) }
    }

    private var recentSessions: [Session] {
        guard searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }

        let recentMap = Dictionary(uniqueKeysWithValues: recentSessionIDs.enumerated().map { ($1, $0) })
        return sessions
            .filter { recentMap[$0.id] != nil && matchesScope($0) }
            .sorted {
                (recentMap[$0.id] ?? .max) < (recentMap[$1.id] ?? .max)
            }
    }

    private var resultSessions: [Session] {
        let recentIDs = Set(recentSessions.map(\.id))
        return filteredSessions.filter { !recentIDs.contains($0.id) }
    }

    private var quickAccessItems: [SearchQuickAccessItem] {
        guard searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }

        var items: [SearchQuickAccessItem] = []
        var seenIDs = Set<String>()

        func append(_ session: Session?, title: String, icon: String) {
            guard let session, seenIDs.insert(session.id).inserted else { return }
            items.append(SearchQuickAccessItem(session: session, title: title, icon: icon))
        }

        append(scopedSessions.first(where: isRecentlyActive), title: "刚刚聊过", icon: "clock.arrow.circlepath")
        append(scopedSessions.first(where: { $0.unread_count > 0 }), title: "先回未读", icon: "message.badge.fill")
        append(scopedSessions.first(where: { inactiveHours(for: $0) >= 12 }), title: "待召回", icon: "bolt.fill")
        append(scopedSessions.first(where: { $0.is_pinned ?? false }), title: "置顶关系", icon: "pin.fill")
        append(scopedSessions.first, title: "最近活跃", icon: "sparkles")

        return Array(items.prefix(4))
    }

    private var suggestedQueries: [SearchSuggestion] {
        guard searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }

        var suggestions: [SearchSuggestion] = []
        var seenTitles = Set<String>()

        func append(_ title: String?, icon: String) {
            guard let title,
                  !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  seenTitles.insert(title).inserted else { return }
            suggestions.append(SearchSuggestion(title: title, icon: icon))
        }

        for session in scopedSessions.prefix(5) {
            append(session.character_info.name, icon: "person.fill")
            append(session.character_info.relationship, icon: "heart.fill")
            append(session.character_info.occupation, icon: "briefcase.fill")
        }

        return Array(suggestions.prefix(8))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundLayer

                VStack(spacing: 18) {
                    searchField
                    scopeBar
                    summaryCard
                    quickAccessSection
                    suggestionSection

                    if filteredSessions.isEmpty {
                        emptyState
                    } else {
                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 12) {
                                if !recentSessions.isEmpty {
                                    HStack(alignment: .top, spacing: 12) {
                                        searchSectionHeader(
                                            title: "最近打开",
                                            subtitle: "直接回到你刚刚点过的关系"
                                        )

                                        Spacer()

                                        Button("清空") {
                                            clearRecentSessions()
                                        }
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(Color(hex: "F9A8D4"))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 10)
                                        .background(Color.white.opacity(0.08))
                                        .clipShape(Capsule())
                                        .buttonStyle(.plain)
                                    }

                                    ForEach(recentSessions) { session in
                                        Button {
                                            handleSelection(session)
                                        } label: {
                                            SessionSearchRow(session: session, accentLabel: "最近打开")
                                        }
                                        .buttonStyle(.plain)
                                    }

                                    if !resultSessions.isEmpty {
                                        searchSectionHeader(
                                            title: "其它结果",
                                            subtitle: "按活跃度、未读和关键词命中综合排序"
                                        )
                                    }
                                }

                                ForEach(resultSessions) { session in
                                    Button {
                                        handleSelection(session)
                                    } label: {
                                        SessionSearchRow(
                                            session: session,
                                            accentLabel: resultAccent(for: session)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.bottom, 24)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
            }
            .navigationTitle("搜索会话")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
            .onAppear {
                loadRecentSessions()
                loadRecentConversationMarker()
            }
        }
    }

    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: "130F24"),
                    Color(hex: "1E1634"),
                    DesignSystem.Colors.background
                ],
                startPoint: .topLeading,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color(hex: "F25EA9").opacity(0.15))
                .frame(width: 240, height: 240)
                .blur(radius: 44)
                .offset(x: -130, y: -250)

            Circle()
                .fill(Color(hex: "7C3AED").opacity(0.16))
                .frame(width: 220, height: 220)
                .blur(radius: 44)
                .offset(x: 140, y: -170)
        }
    }

    private var searchField: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(Color.white.opacity(0.55))

            TextField("搜名字、关系或最近一句话", text: $searchText)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.white)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(Color.white.opacity(0.45))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.white.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(searchText.isEmpty ? summaryTitle : "搜索结果")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Text(searchText.isEmpty
                ? summarySubtitle
                : "共找到 \(filteredSessions.count) 个相关会话，其中 \(unreadCount) 条未读、\(pinnedCount) 个置顶。")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color.white.opacity(0.68))
                .lineSpacing(3)

            HStack(spacing: 10) {
                summaryChip(title: "\(filteredSessions.count) 个会话", icon: "bubble.left.and.bubble.right.fill")
                summaryChip(title: "\(unreadCount) 条未读", icon: "bell.badge.fill")
                if selectedScope != .all {
                    summaryChip(title: selectedScope.title, icon: selectedScope.icon)
                } else if let relationship = filteredSessions.first?.character_info.relationship, !relationship.isEmpty {
                    summaryChip(title: relationship, icon: "heart.fill")
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var quickAccessSection: some View {
        Group {
            if !quickAccessItems.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    searchSectionHeader(
                        title: "快捷进入",
                        subtitle: "把最可能点击的几段关系直接放到搜索框下，减少输入前的犹豫。"
                    )

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(quickAccessItems) { item in
                                Button {
                                    handleSelection(item.session)
                                } label: {
                                    SearchQuickAccessCard(item: item)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
    }

    private var suggestionSection: some View {
        Group {
            if !suggestedQueries.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    searchSectionHeader(
                        title: "推荐词",
                        subtitle: "不确定搜什么时，直接点一个高频名字、关系或职业标签。"
                    )

                    FlexibleTagFlow(items: suggestedQueries) { item in
                        Button {
                            searchText = item.title
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: item.icon)
                                Text(item.title)
                            }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white.opacity(0.84))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var scopeBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(SessionSearchScope.allCases) { scope in
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            selectedScope = scope
                        }
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: scope.icon)
                            Text(scope.title)
                            Text("\(count(for: scope))")
                                .foregroundColor(selectedScope == scope ? Color(hex: "F25EA9") : Color.white.opacity(0.65))
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(selectedScope == scope ? 0.16 : 0.08))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func summaryChip(title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundColor(Color.white.opacity(0.78))
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.08))
        .clipShape(Capsule())
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: searchText.isEmpty ? "sparkles" : "magnifyingglass")
                .font(.system(size: 36, weight: .bold))
                .foregroundColor(Color.white.opacity(0.5))

            Text(searchText.isEmpty ? "输入关键词开始搜索" : "没有找到匹配的关系")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Text(searchText.isEmpty
                ? "试试角色名字、关系类型或你记得的一句话，也可以先切到待回复或置顶范围。"
                : "可以换角色名、关系词，或者搜索最近一句聊天内容。")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color.white.opacity(0.68))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
    }

    private func searchSectionHeader(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Text(subtitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(Color.white.opacity(0.58))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
        .padding(.bottom, 2)
    }

    private var summaryTitle: String {
        switch selectedScope {
        case .all:
            return "快速回到最该继续的关系"
        case .unread:
            return "先处理正在等你的关系"
        case .pinned:
            return "优先维护你主动定义的重要对象"
        case .reconnect:
            return "把快断掉的会话重新接上"
        }
    }

    private var summarySubtitle: String {
        switch selectedScope {
        case .all:
            return "高频陪伴产品的核心不是角色多，而是用户能在几秒内重新进入想聊的那段关系。"
        case .unread:
            return "先回掉高意愿消息，关系热度会更稳定。"
        case .pinned:
            return "把你自己标记的重要对象放在最前面，决策更轻。"
        case .reconnect:
            return "把超过半天没续上的关系集中找出来，减少自然流失。"
        }
    }

    private func count(for scope: SessionSearchScope) -> Int {
        sessions.filter { matchesScope($0, scope: scope) }.count
    }

    private func matchesScope(_ session: Session, scope: SessionSearchScope? = nil) -> Bool {
        switch scope ?? selectedScope {
        case .all:
            return true
        case .unread:
            return session.unread_count > 0
        case .pinned:
            return session.is_pinned ?? false
        case .reconnect:
            return inactiveHours(for: session) >= 12
        }
    }

    private func sessionMatchesKeyword(_ session: Session, keyword: String) -> Bool {
        if keyword.isEmpty {
            return true
        }

        return searchableText(for: session).localizedCaseInsensitiveContains(keyword)
    }

    private func searchScore(for session: Session, keyword: String) -> Int {
        var score = max(0, 10_000 - inactiveHours(for: session) * 12)

        if isRecentlyActive(session) {
            score += 2_000
        }
        if session.unread_count > 0 {
            score += 1_000 + min(session.unread_count, 20) * 20
        }
        if session.is_pinned ?? false {
            score += 800
        }

        guard !keyword.isEmpty else {
            return score
        }

        let normalizedKeyword = keyword.lowercased()
        let name = session.character_info.name.lowercased()
        let relationship = (session.character_info.relationship ?? "").lowercased()
        let message = (session.last_message ?? "").lowercased()

        if name == normalizedKeyword {
            score += 4_000
        } else if name.contains(normalizedKeyword) {
            score += 2_200
        }

        if relationship.contains(normalizedKeyword) {
            score += 900
        }

        if message.contains(normalizedKeyword) {
            score += 600
        }

        return score
    }

    private func resultAccent(for session: Session) -> String? {
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        if keyword.isEmpty {
            if isRecentlyActive(session) {
                return "刚刚聊过"
            }
            if session.unread_count > 0 {
                return "待回复"
            }
            if session.is_pinned ?? false {
                return "置顶关系"
            }
            if inactiveHours(for: session) >= 12 {
                return "待召回"
            }
            return nil
        }

        let normalizedKeyword = keyword.lowercased()
        let name = session.character_info.name.lowercased()
        let relationship = (session.character_info.relationship ?? "").lowercased()
        let occupation = (session.character_info.occupation ?? "").lowercased()
        let message = (session.last_message ?? "").lowercased()

        if name == normalizedKeyword || name.contains(normalizedKeyword) {
            return "命中名字"
        }
        if relationship.contains(normalizedKeyword) {
            return "命中关系"
        }
        if occupation.contains(normalizedKeyword) {
            return "命中职业"
        }
        if message.contains(normalizedKeyword) {
            return "命中消息"
        }
        return nil
    }

    private func searchableText(for session: Session) -> String {
        [
            session.character_info.name,
            session.character_info.relationship ?? "",
            session.character_info.occupation ?? "",
            session.last_message ?? ""
        ]
        .joined(separator: " ")
    }

    private func inactiveHours(for session: Session) -> Int {
        guard session.last_message_at > 0 else { return 0 }
        return max(Int(Date().timeIntervalSince1970 - TimeInterval(session.last_message_at)) / 3600, 0)
    }

    private func isRecentlyActive(_ session: Session) -> Bool {
        guard let lastActiveCharacterID,
              lastActiveCharacterID == session.character_info.character_id else {
            return false
        }

        let recentWindow: TimeInterval = 30 * 60
        return lastActiveConversationAt > 0
            && Date().timeIntervalSince1970 - lastActiveConversationAt <= recentWindow
    }

    private func loadRecentSessions() {
        recentSessionIDs = UserDefaults.standard.stringArray(forKey: recentSessionStorageKey) ?? []
    }

    private func loadRecentConversationMarker() {
        let characterID = UserDefaults.standard.string(forKey: activeConversationKey)
        let timestamp = UserDefaults.standard.double(forKey: activeConversationTimeKey)

        lastActiveCharacterID = characterID?.isEmpty == false ? characterID : nil
        lastActiveConversationAt = timestamp
    }

    private func handleSelection(_ session: Session) {
        persistRecentSession(session.id)
        dismiss()
        DispatchQueue.main.async {
            onSelect(session)
        }
    }

    private func clearRecentSessions() {
        recentSessionIDs = []
        UserDefaults.standard.removeObject(forKey: recentSessionStorageKey)
    }

    private func persistRecentSession(_ sessionID: String) {
        var updated = recentSessionIDs.filter { $0 != sessionID }
        updated.insert(sessionID, at: 0)
        if updated.count > 8 {
            updated = Array(updated.prefix(8))
        }
        recentSessionIDs = updated
        UserDefaults.standard.set(updated, forKey: recentSessionStorageKey)
    }
}

private struct SearchSuggestion: Identifiable {
    let title: String
    let icon: String

    var id: String { title }
}

private struct FlexibleTagFlow<Data: RandomAccessCollection, Content: View>: View where Data.Element: Identifiable {
    let items: Data
    let content: (Data.Element) -> Content

    private let columns = [
        GridItem(.adaptive(minimum: 92), spacing: 10, alignment: .leading)
    ]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
            ForEach(items) { item in
                content(item)
            }
        }
    }
}

private struct SearchQuickAccessItem: Identifiable {
    let session: Session
    let title: String
    let icon: String

    var id: String { "\(session.id)-\(title)" }
}

private struct SearchQuickAccessCard: View {
    let item: SearchQuickAccessItem

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: item.icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Color(hex: "FDE68A"))

                Text(item.title)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
            }

            Text(item.session.character_info.name)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)

            Text(item.session.last_message ?? "点进去继续你们刚刚的话题。")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(Color.white.opacity(0.68))
                .lineLimit(2)

            HStack(spacing: 8) {
                if let relationship = item.session.character_info.relationship, !relationship.isEmpty {
                    quickChip(title: relationship, icon: "heart.fill")
                }

                if item.session.unread_count > 0 {
                    quickChip(title: "\(item.session.unread_count) 未读", icon: "message.badge.fill")
                }
            }
        }
        .padding(16)
        .frame(width: 210, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private func quickChip(title: String, icon: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 10, weight: .semibold))
        .foregroundColor(Color.white.opacity(0.76))
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.08))
        .clipShape(Capsule())
    }
}

private struct SessionSearchRow: View {
    let session: Session
    var accentLabel: String? = nil

    var body: some View {
        HStack(spacing: 14) {
            avatar

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(session.character_info.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)

                    if let relationship = session.character_info.relationship, !relationship.isEmpty {
                        rowChip(title: relationship, icon: "heart.fill")
                    }

                    if session.unread_count > 0 {
                        rowChip(title: "\(session.unread_count) 未读", icon: "message.badge.fill", tint: Color(hex: "FB7185"))
                    }

                    if let accentLabel, !accentLabel.isEmpty {
                        rowChip(title: accentLabel, icon: "clock.fill", tint: Color(hex: "FDE68A"))
                    }
                }

                Text(session.last_message ?? "还没有开始聊天，点进去直接开启。")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.7))
                    .lineLimit(2)

                HStack(spacing: 8) {
                    rowChip(title: relativeTime(for: session.last_message_at), icon: "clock")
                    if let occupation = session.character_info.occupation, !occupation.isEmpty {
                        rowChip(title: occupation, icon: "briefcase.fill")
                    }
                }
            }

            Spacer(minLength: 8)

            Image(systemName: "arrow.right.circle.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(Color.white.opacity(0.5))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var avatar: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "F25EA9"), Color(hex: "8B5CF6")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 58, height: 58)

            if let avatar = session.character_info.avatar, let url = URL(string: avatar) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Circle().fill(Color.white.opacity(0.14))
                }
                .frame(width: 50, height: 50)
                .clipShape(Circle())
            } else {
                Text(String(session.character_info.name.prefix(1)))
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
            }
        }
    }

    private func rowChip(title: String, icon: String, tint: Color = Color.white.opacity(0.76)) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundColor(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.08))
        .clipShape(Capsule())
    }

    private func relativeTime(for timestamp: Int64) -> String {
        guard timestamp > 0 else { return "刚建立" }
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
