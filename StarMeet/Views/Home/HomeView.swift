import SwiftUI

private enum HomeSessionFilter: String, CaseIterable, Identifiable {
    case all
    case unread
    case pinned
    case reconnect

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "全部"
        case .unread: return "待回覆"
        case .pinned: return "置頂"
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

struct HomeView: View {
    @StateObject private var viewModel = SessionListViewModel()

    @State private var showNotifications = false
    @State private var showCreateSheet = false
    @State private var showSessionSearch = false
    @State private var showCompanionModeSheet = false
    @State private var selectedSessionForSearch: Session?
    @State private var selectedSessionFilter: HomeSessionFilter = .all
    @State private var companionSettings = UserSettings()
    @State private var hasLoadedCompanionSettings = false
    @State private var isSavingCompanionSettings = false
    @State private var companionSettingsFeedback: String?
    @State private var lastActiveCharacterID: String?
    @State private var lastActiveConversationAt: TimeInterval = 0

    private let apiClient = APIClient.shared
    private let activeConversationKey = "last_active_conversation_character_id"
    private let activeConversationTimeKey = "last_active_conversation_at"

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundLayer

                Group {
                    if viewModel.isLoading && viewModel.sessions.isEmpty {
                        loadingState
                    } else if let error = viewModel.errorMessage, viewModel.sessions.isEmpty {
                        errorState(error)
                    } else if viewModel.sessions.isEmpty {
                        emptyState
                    } else {
                        content
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showNotifications) {
                NotificationCenterView()
            }
            .sheet(isPresented: $showSessionSearch) {
                SessionSearchView(sessions: viewModel.sessions) { session in
                    selectedSessionForSearch = session
                }
            }
            .sheet(isPresented: $showCreateSheet) {
                CharacterEditorView(viewModel: CharacterListViewModel())
            }
            .sheet(isPresented: $showCompanionModeSheet) {
                CompanionModeQuickSheet(initialSettings: companionSettings, isSaving: isSavingCompanionSettings) { updated in
                    saveCompanionSettings(updated)
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
            .fullScreenCover(item: $selectedSessionForSearch) { session in
                NavigationStack {
                    chatDestination(for: session)
                }
            }
            .onAppear {
                if viewModel.sessions.isEmpty && !viewModel.isLoading {
                    viewModel.loadSessions()
                }
                loadRecentConversationMarker()
                if !hasLoadedCompanionSettings {
                    loadCompanionSettings()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .conversationDidChange)) { _ in
                guard !viewModel.isLoading else { return }
                viewModel.loadSessions()
            }
            .onReceive(NotificationCenter.default.publisher(for: .activeConversationDidChange)) { _ in
                loadRecentConversationMarker()
            }
            .onReceive(NotificationCenter.default.publisher(for: .companionSettingsDidChange)) { notification in
                if let settings = notification.object as? UserSettings {
                    companionSettings = settings
                    hasLoadedCompanionSettings = true
                } else {
                    loadCompanionSettings()
                }
            }
        }
    }

    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: "171320"),
                    Color(hex: "231B31"),
                    Color(hex: "181621")
                ],
                startPoint: .topLeading,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color(hex: "E5AFC0").opacity(0.16))
                .frame(width: 260, height: 260)
                .blur(radius: 40)
                .offset(x: -130, y: -280)

            Circle()
                .fill(Color(hex: "D7C2E8").opacity(0.13))
                .frame(width: 220, height: 220)
                .blur(radius: 40)
                .offset(x: 150, y: -180)
        }
    }

    private var content: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                headerSection
                heroSpotlightSection
                attentionBannerSection
                compactStatusSection
                nextActionSection
                actionSummarySection
                inboxSection
                continuityMiniSection
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 120)
        }
        .refreshable {
            viewModel.loadSessions()
            loadCompanionSettings()
        }
    }

    private var loadingState: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                headerSection
                heroSpotlightSection
                compactStatusSection
                SkeletonListView(count: 4, type: .card)
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
        }
    }

    private func errorState(_ error: String) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                headerSection
                compactStatusSection
                ErrorStateView(message: error) {
                    viewModel.loadSessions()
                }
                .padding(.top, 80)
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
        }
    }

    private var emptyState: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                headerSection

                VStack(alignment: .leading, spacing: 18) {
                    Text("目前還沒有進行中的陪伴關係。")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text("前往探索頁遇見一個角色後，首頁就會變成你的日常陪伴面板，方便你延續對話、查看未讀，並快速回到最常聊的關係。")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.74))
                        .lineSpacing(5)

                    Button {
                        NotificationCenter.default.post(name: .navigateToDiscoveryTab, object: nil)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles")
                            Text("前往探索頁")
                        }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [Color(hex: "F25EA9"), Color(hex: "8B5CF6")],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(Capsule())
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .fill(Color.white.opacity(0.09))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(Color.white.opacity(0.09), lineWidth: 1)
                )
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 120)
        }
        .refreshable {
            viewModel.loadSessions()
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(greetingTitle)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.65))

                    Text(greetingSubtitle)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(2)
                }

                Spacer()

                HStack(spacing: 10) {
                    Button {
                        showSessionSearch = true
                    } label: {
                        headerIcon(systemName: "magnifyingglass")
                    }
                    .disabled(viewModel.sessions.isEmpty)
                    .opacity(viewModel.sessions.isEmpty ? 0.45 : 1)

                    Button {
                        showNotifications = true
                    } label: {
                        headerIcon(systemName: "bell.fill")
                            .overlay(alignment: .topTrailing) {
                                if unreadCount > 0 {
                                    Circle()
                                        .fill(Color(hex: "FB7185"))
                                        .frame(width: 10, height: 10)
                                }
                            }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 14) {
                Text(headerSummary)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.72))
                    .lineSpacing(4)

                HStack(spacing: 10) {
                    homeSummaryChip(icon: "sparkles", title: "今天 \(activeTodayCount) 段互動")
                    homeSummaryChip(icon: "message.badge.fill", title: unreadCount == 0 ? "目前沒有未讀" : "\(unreadCount) 則未讀")
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
            )
        }
    }

    private var heroSpotlightSection: some View {
        Group {
            if let session = primarySession {
                let prompt = recommendedPrompt(for: session)
                let spotlightHeight: CGFloat = 340

                ZStack(alignment: .bottomLeading) {
                    AsyncImage(url: URL(string: session.character_info.bg_image ?? session.character_info.avatar ?? "")) { image in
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
                    .frame(height: spotlightHeight)
                    .clipped()

                    LinearGradient(
                        colors: [
                            .black.opacity(0.96),
                            .black.opacity(0.82),
                            .black.opacity(0.42),
                            .clear
                        ],
                        startPoint: .bottom,
                        endPoint: .top
                    )

                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 8) {
                            spotlightTag(
                                title: isRecentlyActive(session)
                                    ? "剛剛聊過"
                                    : (session.is_pinned ?? false ? "置頂關係" : "繼續陪伴"),
                                icon: isRecentlyActive(session)
                                    ? "clock.arrow.circlepath"
                                    : (session.is_pinned ?? false ? "pin.fill" : "heart.fill")
                            )

                            if session.unread_count > 0 {
                                spotlightTag(title: "\(session.unread_count) 則未讀", icon: "message.badge.fill")
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text(session.character_info.name)
                                .font(.system(size: 25, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }

                        Text(prompt)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white.opacity(0.88))
                            .lineSpacing(3)
                            .lineLimit(2)

                        HStack(alignment: .bottom) {
                                HStack(spacing: 6) {
                                    Image(systemName: "clock")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(Color.white.opacity(0.65))
                                    Text(relativeTime(for: session.last_message_at))
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.92))
                            }

                            Spacer()

                            ViewThatFits(in: .horizontal) {
                                HStack(spacing: 10) {
                                    spotlightContinueButton(session: session)
                                    spotlightPromptButton(session: session, prompt: prompt)
                                }

                                VStack(spacing: 10) {
                                    spotlightContinueButton(session: session)
                                    spotlightPromptButton(session: session, prompt: prompt)
                                }
                            }
                        }
                    }
                    .padding(20)
                }
                .frame(height: spotlightHeight)
                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(Color.white.opacity(0.09), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.18), radius: 18, y: 10)
            }
        }
    }

    private func spotlightPromptButton(session: Session, prompt: String) -> some View {
        NavigationLink(destination: prefilledChatDestination(for: session, prompt: prompt)) {
            HStack(spacing: 8) {
                Image(systemName: "paperplane.fill")
                Text("帶一句開場")
            }
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.13), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func spotlightContinueButton(session: Session) -> some View {
        NavigationLink(destination: chatDestination(for: session)) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.right.circle.fill")
                Text(isRecentlyActive(session) ? "接著聊" : "繼續對話")
            }
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(
                LinearGradient(
                    colors: [Color(hex: "F25EA9"), Color(hex: "8B5CF6")],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var compactStatusSection: some View {
        HStack(spacing: 12) {
            HomeMetricCard(
                title: "進行中",
                value: "\(viewModel.sessions.count)",
                subtitle: "陪伴關係",
                icon: "heart.text.square.fill",
                color: Color(hex: "F25EA9")
            )

            HomeMetricCard(
                title: "未讀",
                value: "\(unreadCount)",
                subtitle: "待回覆",
                icon: "bubble.left.and.bubble.right.fill",
                color: Color(hex: "8B5CF6")
            )

            HomeMetricCard(
                title: "置頂",
                value: "\(pinnedCount)",
                subtitle: "重點關係",
                icon: "pin.fill",
                color: Color(hex: "F59E0B")
            )
        }
    }

    private var actionSummarySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("快速篩選")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Text(actionSummaryText)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.72))
                .lineSpacing(3)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    actionFilterChip(filter: .all, title: "全部", count: prioritizedSessions.count)
                    actionFilterChip(filter: .unread, title: "未讀", count: unreadCount)
                    actionFilterChip(filter: .reconnect, title: "待續", count: reconnectSessions.count)
                    actionFilterChip(filter: .pinned, title: "置頂", count: pinnedCount)
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        actionFilterChip(filter: .all, title: "全部", count: prioritizedSessions.count)
                        actionFilterChip(filter: .unread, title: "未讀", count: unreadCount)
                    }

                    HStack(spacing: 10) {
                        actionFilterChip(filter: .reconnect, title: "待續", count: reconnectSessions.count)
                        actionFilterChip(filter: .pinned, title: "置頂", count: pinnedCount)
                    }
                }
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private var continuityMiniSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(companionModeHeadline)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Text(companionModeSummary)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color.white.opacity(0.72))
                .lineSpacing(4)

            Button {
                showCompanionModeSheet = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "dial.high.fill")
                    Text("調整陪伴模式")
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.09))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.white.opacity(0.13), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            HStack(spacing: 8) {
                Image(systemName: companionSettings.privacy_mode ? "eye.slash.fill" : "checkmark.shield.fill")
                    .foregroundColor(Color(hex: "FDE68A"))
                Text(companionSettingsFeedback ?? (companionSettings.privacy_mode ? "目前不會調用長期記憶" : "目前會延續你的長期偏好"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.64))
                    .lineLimit(2)
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private var resumeSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(
                eyebrow: "繼續陪伴",
                title: filterSectionTitle,
                subtitle: nil
            )

            if visibleSessions.isEmpty {
                filteredEmptyCard(
                    title: emptyFilterTitle,
                    subtitle: emptyFilterSubtitle
                )
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(visibleSessions.prefix(5)) { session in
                            ContinueSessionCard(
                                session: session,
                                prompt: recommendedPrompt(for: session),
                                primaryDestination: chatDestination(for: session),
                                promptDestination: prefilledChatDestination(for: session, prompt: recommendedPrompt(for: session))
                            )
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private var nextActionSection: some View {
        Group {
            if let recommendation = nextActionRecommendation {
                let prompt = recommendedPrompt(for: recommendation.session)

                VStack(alignment: .leading, spacing: 16) {
                    sectionHeader(
                        eyebrow: "接下來先做",
                        title: "現在最值得先處理的關係",
                        subtitle: nil
                    )

                    VStack(alignment: .leading, spacing: 16) {
                        HStack(alignment: .top, spacing: 14) {
                            AvatarView(
                                url: recommendation.session.character_info.avatar,
                                name: recommendation.session.character_info.name,
                                size: 58
                            )

                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 8) {
                                    spotlightTag(title: recommendation.badgeTitle, icon: recommendation.badgeIcon)

                                    if recommendation.filter != selectedSessionFilter {
                                        Button {
                                            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                                selectedSessionFilter = recommendation.filter
                                            }
                                        } label: {
                                            Text("查看同類")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundColor(Color(hex: "F9A8D4"))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(Color.white.opacity(0.08))
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }

                                Text(recommendation.title)
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                            }
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Text(recommendation.session.character_info.name)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(.white)

                                if let relationship = recommendation.session.character_info.relationship,
                                   !relationship.isEmpty {
                                    spotlightTag(title: relationship, icon: "heart.fill")
                                }

                                Text(relativeTime(for: recommendation.session.last_message_at))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(Color.white.opacity(0.56))
                            }

                            Text(prompt)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.white)
                                .lineSpacing(3)
                                .lineLimit(2)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white.opacity(0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                        HStack(spacing: 10) {
                            NavigationLink(destination: prefilledChatDestination(for: recommendation.session, prompt: prompt)) {
                                HStack(spacing: 8) {
                                    Image(systemName: "paperplane.fill")
                                    Text(recommendation.primaryActionTitle)
                                }
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .background(Color(hex: "F25EA9"))
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)

                            NavigationLink(destination: chatDestination(for: recommendation.session)) {
                                HStack(spacing: 8) {
                                    Image(systemName: "bubble.left.and.bubble.right.fill")
                                    Text("直接進入")
                                }
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white.opacity(0.92))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .background(Color.white.opacity(0.1))
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(18)
                    .background(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.14),
                                Color.white.opacity(0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )
                }
            }
        }
    }

    private var attentionBannerSection: some View {
        Group {
            if unreadCount > 0 || !reconnectSessions.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(attentionBannerTitle)
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundColor(.white)

                            if let attentionBannerSubtitle {
                                Text(attentionBannerSubtitle)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(Color.white.opacity(0.72))
                                    .lineSpacing(3)
                            }
                        }

                        Spacer(minLength: 8)

                        HStack(spacing: -10) {
                            ForEach(attentionSessions.prefix(3)) { session in
                                AvatarView(
                                    url: session.character_info.avatar,
                                    name: session.character_info.name,
                                    size: 38
                                )
                                .overlay(
                                    Circle()
                                        .stroke(Color(hex: "1E1634"), lineWidth: 2)
                                )
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        if let session = topUnreadSession {
                            Button {
                                selectedSessionForSearch = session
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "message.badge.fill")
                                    Text("先回最急的")
                                }
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .background(Color(hex: "FB7185"))
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }

                        if !reconnectSessions.isEmpty {
                            Button {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                    selectedSessionFilter = .reconnect
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "clock.arrow.circlepath")
                                    Text("查看待召回")
                                }
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white.opacity(0.92))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .background(Color.white.opacity(0.1))
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(18)
                .background(
                    LinearGradient(
                        colors: [
                            Color(hex: "FB7185").opacity(0.18),
                            Color(hex: "8B5CF6").opacity(0.16)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            }
        }
    }

    private var pulseSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(
                eyebrow: "今日節奏",
                title: "今天的關係溫度",
                subtitle: nil
            )

            HStack(spacing: 12) {
                PulseCard(
                    title: "節奏值",
                    value: "\(relationshipPulseScore)",
                    subtitle: pulseSummary,
                    icon: "waveform.path.ecg",
                    tint: Color(hex: "F25EA9")
                )

                PulseCard(
                    title: "待繼續",
                    value: "\(reconnectSessions.count)",
                    subtitle: "可召回",
                    icon: "clock.arrow.circlepath",
                    tint: Color(hex: "8B5CF6")
                )
            }
        }
    }

    private var reconnectSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(
                eyebrow: "重新接上",
                title: reconnectSessions.isEmpty ? "今晚節奏不錯" : "這些關係快冷下來了",
                subtitle: nil
            )

            if reconnectSessions.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(Color(hex: "34D399"))

                    Text("目前沒有明顯沉寂的關係，你的會話節奏維持得不錯。")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.72))

                    Spacer()
                }
                .padding(18)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            } else {
                VStack(spacing: 12) {
                    ForEach(reconnectSessions.prefix(3)) { session in
                        reconnectCard(for: session)
                    }
                }
            }
        }
    }

    private var inboxSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                sectionHeader(
                    eyebrow: "最近對話",
                    title: "把常聊的關係留在第一屏",
                    subtitle: nil
                )

                Spacer()

                if prioritizedSessions.count > 4 {
                    Button {
                        showSessionSearch = true
                    } label: {
                        HStack(spacing: 6) {
                            Text("查看全部")
                            Image(systemName: "arrow.right")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Color(hex: "F9A8D4"))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.09))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            if visibleSessions.isEmpty {
                filteredEmptyCard(
                    title: emptyFilterTitle,
                    subtitle: emptyFilterSubtitle
                )
            } else {
                VStack(spacing: 12) {
                    ForEach(visibleSessions.prefix(4)) { session in
                        InboxSessionRow(
                            session: session,
                            prompt: recommendedPrompt(for: session),
                            reason: reopenReason(for: session),
                            primaryDestination: chatDestination(for: session),
                            promptDestination: prefilledChatDestination(for: session, prompt: recommendedPrompt(for: session))
                        )
                        .contextMenu {
                            Button((session.is_pinned ?? false) ? "取消置頂" : "置頂") {
                                viewModel.togglePin(session: session)
                            }

                            Button(role: .destructive) {
                                if let index = viewModel.sessions.firstIndex(where: { $0.id == session.id }) {
                                    viewModel.deleteSession(at: IndexSet(integer: index))
                                }
                            } label: {
                                Text("刪除會話")
                            }
                        }
                    }
                }
            }
        }
    }

    private var greetingTitle: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:
            return "早安"
        case 12..<18:
            return "午安"
        default:
            return "晚安"
        }
    }

    private var greetingSubtitle: String {
        let nickname = UserDefaults.standard.string(forKey: "userNickname") ?? ""
        return nickname.isEmpty ? "把最想延續的關係放回手邊" : "\(nickname)，先回到你現在最想繼續的那段關係"
    }

    private var headerSummary: String {
        if let session = primarySession {
            return "\(session.character_info.name) 很適合先接上。"
        }

        return "更快回到值得繼續的陪伴。"
    }

    private var unreadCount: Int {
        viewModel.sessions.reduce(0) { $0 + $1.unread_count }
    }

    private var pinnedCount: Int {
        viewModel.sessions.filter { $0.is_pinned ?? false }.count
    }

    private var primarySession: Session? {
        visibleSessions.first ?? prioritizedSessions.first
    }

    private var nextActionRecommendation: HomeNextAction? {
        if let session = prioritizedSessions.first(where: { $0.unread_count > 0 }) {
            return HomeNextAction(
                session: session,
                filter: .unread,
                badgeTitle: "待回覆",
                badgeIcon: "message.badge.fill",
                title: "先接住這則正在等你的訊息",
                subtitle: "",
                primaryActionTitle: "帶這句回覆"
            )
        }

        if let session = reconnectSessions.first {
            return HomeNextAction(
                session: session,
                filter: .reconnect,
                badgeTitle: "待召回",
                badgeIcon: "clock.arrow.circlepath",
                title: "把這段快冷下來的關係重新接上",
                subtitle: "",
                primaryActionTitle: "帶這句召回"
            )
        }

        if let session = prioritizedSessions.first(where: { $0.is_pinned ?? false }) {
            return HomeNextAction(
                session: session,
                filter: .pinned,
                badgeTitle: "置頂關係",
                badgeIcon: "pin.fill",
                title: "先維護你主動定義的重要對象",
                subtitle: "",
                primaryActionTitle: "繼續維護"
            )
        }

        if let session = primarySession {
            return HomeNextAction(
                session: session,
                filter: .all,
                badgeTitle: "繼續陪伴",
                badgeIcon: "sparkles",
                title: "回到你最順手的一段關係裡",
                subtitle: "",
                primaryActionTitle: "直接開聊"
            )
        }

        return nil
    }

    private var topUnreadSession: Session? {
        prioritizedSessions.first(where: { $0.unread_count > 0 })
    }

    private var topReconnectSession: Session? {
        reconnectSessions.first
    }

    private var attentionSessions: [Session] {
        var sessions: [Session] = []
        var seenIDs = Set<String>()

        for session in [topUnreadSession, topReconnectSession, primarySession].compactMap({ $0 }) {
            guard seenIDs.insert(session.id).inserted else { continue }
            sessions.append(session)
        }

        return sessions
    }

    private var attentionBannerTitle: String {
        if unreadCount > 0 && !reconnectSessions.isEmpty {
            return "現在有訊息在等你，也有關係快斷線了"
        }
        if unreadCount > 0 {
            return "先處理正在等你的訊息"
        }
        return "有些關係需要你今天重新接一下"
    }

    private var attentionBannerSubtitle: String? {
        nil
    }

    private var prioritizedSessions: [Session] {
        viewModel.sessions.sorted(by: compareSessionPriority)
    }

    private var visibleSessions: [Session] {
        prioritizedSessions.filter(matchesSelectedFilter)
    }

    private var companionModeHeadline: String {
        "\(relationshipModeTitle(companionSettings.relationship_mode)) · \(responseStyleTitle(companionSettings.response_style))"
    }

    private var companionModeSummary: String {
        let length = responseLengthTitle(companionSettings.response_length)
        let memory = companionSettings.memory_enabled ? "保留記憶" : "不保留長期偏好"
        let proactive = companionSettings.proactive_enable ? "互動更主動" : "互動更克制"
        let privacy = companionSettings.privacy_mode ? "隱私優先" : "連續陪伴"
        return "\(length)回覆 · \(memory) · \(proactive) · \(privacy)"
    }

    private var actionSummaryText: String {
        if unreadCount == 0, reconnectSessions.isEmpty, pinnedCount == 0 {
            return "現在節奏比較安靜，先從全部關係裡挑一段繼續。"
        }

        return "\(unreadCount) 則未讀 · \(reconnectSessions.count) 段待續 · \(pinnedCount) 個置頂對象"
    }

    private func loadCompanionSettings() {
        guard AppSession.currentToken?.isEmpty == false else {
            return
        }

        apiClient.getUserSettings { result in
            switch result {
            case .success(let settings):
                companionSettings = settings
                hasLoadedCompanionSettings = true
            case .failure:
                break
            }
        }
    }

    private var sessionFilterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(HomeSessionFilter.allCases) { filter in
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            selectedSessionFilter = filter
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: filter.icon)
                            Text(filter.title)
                            Text("\(count(for: filter))")
                                .foregroundColor(selectedSessionFilter == filter ? Color(hex: "F25EA9") : Color.white.opacity(0.65))
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(selectedSessionFilter == filter ? Color.white.opacity(0.16) : Color.white.opacity(0.08))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(selectedSessionFilter == filter ? Color.white.opacity(0.12) : Color.clear, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var priorityActionStrip: some View {
        Group {
            if unreadCount > 0 || !reconnectSessions.isEmpty || pinnedCount > 0 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        if unreadCount > 0 {
                            priorityActionCard(
                                title: "先回未讀",
                                subtitle: "\(unreadCount) 則訊息在等你",
                                icon: "message.badge.fill",
                                tint: Color(hex: "FB7185")
                            ) {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                    selectedSessionFilter = .unread
                                }
                            }
                        }

                        if !reconnectSessions.isEmpty {
                            priorityActionCard(
                                title: "召回關係",
                                subtitle: "\(reconnectSessions.count) 段關係快斷了",
                                icon: "clock.arrow.circlepath",
                                tint: Color(hex: "8B5CF6")
                            ) {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                    selectedSessionFilter = .reconnect
                                }
                            }
                        }

                        if pinnedCount > 0 {
                            priorityActionCard(
                                title: "維護置頂",
                                subtitle: "\(pinnedCount) 個重點對象",
                                icon: "pin.fill",
                                tint: Color(hex: "F59E0B")
                            ) {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                    selectedSessionFilter = .pinned
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var filterSectionTitle: String {
        switch selectedSessionFilter {
        case .all:
            return "把最順手的關係放回手邊"
        case .unread:
            return "先接住正在等你的訊息"
        case .pinned:
            return "先維護你標記的重要關係"
        case .reconnect:
            return "把快冷下來的關係接上"
        }
    }

    private var filterSectionSubtitle: String {
        switch selectedSessionFilter {
        case .all:
            return ""
        case .unread:
            return ""
        case .pinned:
            return ""
        case .reconnect:
            return ""
        }
    }

    private var emptyFilterTitle: String {
        switch selectedSessionFilter {
        case .all:
            return "還沒有可繼續的會話"
        case .unread:
            return "目前沒有待回覆的訊息"
        case .pinned:
            return "你還沒有置頂關係"
        case .reconnect:
            return "目前沒有需要召回的關係"
        }
    }

    private var emptyFilterSubtitle: String {
        switch selectedSessionFilter {
        case .all:
            return "前往探索頁開啟新的關係。"
        case .unread:
            return "現在沒有待回覆訊息。"
        case .pinned:
            return "置頂後會顯示在這裡。"
        case .reconnect:
            return "目前沒有需要召回的關係。"
        }
    }

    private func filteredEmptyCard(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Text(subtitle)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color.white.opacity(0.68))
                .lineSpacing(3)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private func priorityActionCard(title: String, subtitle: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(tint)
                    .frame(width: 38, height: 38)
                    .background(Color.white.opacity(0.12))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.64))
                }

                Spacer(minLength: 0)

                Image(systemName: "arrow.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Color.white.opacity(0.5))
            }
            .padding(14)
            .frame(width: 220, alignment: .leading)
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func matchesSelectedFilter(_ session: Session) -> Bool {
        switch selectedSessionFilter {
        case .all:
            return true
        case .unread:
            return session.unread_count > 0
        case .pinned:
            return session.is_pinned ?? false
        case .reconnect:
            return reconnectSessions.contains(where: { $0.id == session.id })
        }
    }

    private func count(for filter: HomeSessionFilter) -> Int {
        switch filter {
        case .all:
            return prioritizedSessions.count
        case .unread:
            return prioritizedSessions.filter { $0.unread_count > 0 }.count
        case .pinned:
            return prioritizedSessions.filter { $0.is_pinned ?? false }.count
        case .reconnect:
            return reconnectSessions.count
        }
    }

    private func saveCompanionSettings(_ settings: UserSettings) {
        guard !isSavingCompanionSettings else { return }

        isSavingCompanionSettings = true
        apiClient.updateUserSettings(settings: settings) { result in
            DispatchQueue.main.async {
                isSavingCompanionSettings = false
                switch result {
                case .success(let savedSettings):
                    companionSettings = savedSettings
                    hasLoadedCompanionSettings = true
                    companionSettingsFeedback = "已切換為\(relationshipModeTitle(savedSettings.relationship_mode))，新的陪伴風格會從下一次回覆開始生效。"
                    NotificationCenter.default.post(name: .companionSettingsDidChange, object: savedSettings)
                    showCompanionModeSheet = false
                case .failure(let error):
                    companionSettingsFeedback = error.localizedDescription
                }
            }
        }
    }

    private func loadRecentConversationMarker() {
        let characterID = UserDefaults.standard.string(forKey: activeConversationKey)
        let timestamp = UserDefaults.standard.double(forKey: activeConversationTimeKey)

        lastActiveCharacterID = characterID?.isEmpty == false ? characterID : nil
        lastActiveConversationAt = timestamp
    }

    private func relationshipModeTitle(_ id: String) -> String {
        switch id {
        case "romantic":
            return "戀人感"
        case "friend":
            return "朋友感"
        case "supportive":
            return "療癒感"
        default:
            return "自然陪伴"
        }
    }

    private func responseStyleTitle(_ id: String) -> String {
        switch id {
        case "gentle":
            return "溫柔回應"
        case "playful":
            return "俏皮互動"
        case "intense":
            return "高濃度陪伴"
        case "balanced":
            return "平衡表達"
        default:
            return "自然表達"
        }
    }

    private func responseLengthTitle(_ id: String) -> String {
        switch id {
        case "short":
            return "簡短節奏"
        case "long":
            return "細膩展開"
        default:
            return "自然節奏"
        }
    }

    private var activeTodayCount: Int {
        let startOfDay = Calendar.current.startOfDay(for: Date()).timeIntervalSince1970
        return viewModel.sessions.filter { Double($0.last_message_at) >= startOfDay }.count
    }

    private var reconnectSessions: [Session] {
        let threshold = Date().addingTimeInterval(-12 * 60 * 60).timeIntervalSince1970
        return prioritizedSessions.filter { Double($0.last_message_at) < threshold }
    }

    private var relationshipPulseScore: Int {
        let base = min(viewModel.sessions.count * 12, 36)
        let unreadBoost = min(unreadCount * 6, 24)
        let activeBoost = min(activeTodayCount * 18, 36)
        let pinBoost = min(pinnedCount * 8, 16)
        return min(base + unreadBoost + activeBoost + pinBoost, 100)
    }

    private var pulseSummary: String {
        if activeTodayCount >= 3 {
            return "活躍中"
        }
        if unreadCount > 0 {
            return "有回信"
        }
        if reconnectSessions.count > 0 {
            return "待召回"
        }
        return "平穩"
    }

    private func headerIcon(systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 17, weight: .bold))
            .foregroundColor(.white)
            .frame(width: 44, height: 44)
            .background(Color.white.opacity(0.09))
            .clipShape(Circle())
    }

    private func homeSummaryChip(icon: String, title: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundColor(Color.white.opacity(0.82))
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.09))
        .clipShape(Capsule())
    }

    private func spotlightTag(title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundColor(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.13))
        .clipShape(Capsule())
    }

    private func actionFilterChip(filter: HomeSessionFilter, title: String, count: Int) -> some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                selectedSessionFilter = filter
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: filter.icon)
                Text(title)
                Text("\(count)")
                    .foregroundColor(selectedSessionFilter == filter ? .white : Color.white.opacity(0.62))
            }
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(selectedSessionFilter == filter ? Color.white.opacity(0.13) : Color.white.opacity(0.09))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(selectedSessionFilter == filter ? Color.white.opacity(0.13) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func sectionHeader(eyebrow: String, title: String, subtitle: String?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(eyebrow.uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Color.white.opacity(0.54))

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

    private func relativeTime(for timestamp: Int64) -> String {
        guard timestamp > 0 else { return "剛剛" }
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        formatter.locale = Locale(identifier: "zh_Hant_TW")
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    private func inactivityText(for session: Session) -> String {
        guard session.last_message_at > 0 else { return "剛建立，還沒開始聊" }

        let hours = max(Int(Date().timeIntervalSince1970 - TimeInterval(session.last_message_at)) / 3600, 1)
        if hours < 24 {
            return "\(hours) 小時沒繼續"
        }
        return "\(hours / 24) 天沒繼續"
    }

    private func recommendedPrompt(for session: Session) -> String {
        let snippet = lastMessageSnippet(for: session)

        if session.unread_count > 0 {
            if let snippet {
                return "看到你提到「\(snippet)」，想接著聊。"
            }
            return "看到你的訊息了，想馬上接住。"
        }

        let hours = inactiveHours(for: session)
        if hours >= 24 {
            if let snippet {
                return "還記得你上次說的「\(snippet)」。"
            }
            return "隔了一陣子，又想來找你。"
        }

        if let occupation = session.character_info.occupation, !occupation.isEmpty {
            return "想聽你用\(occupation)的視角聊聊現在。"
        }

        if let snippet {
            return "順著你上次那句「\(snippet)」繼續聊。"
        }

        return "想回來繼續聊聊。"
    }

    private func reopenReason(for session: Session) -> String {
        if isRecentlyActive(session) {
            return "剛剛聊過"
        }
        if session.unread_count > 0 {
            return "有回信在等你"
        }

        let hours = inactiveHours(for: session)
        if hours >= 24 {
            return "超過一天沒續上"
        }
        if hours >= 8 {
            return "節奏快斷了"
        }
        if session.is_pinned ?? false {
            return "置頂關係該維護了"
        }
        return "現在接著聊最順"
    }

    private func inactiveHours(for session: Session) -> Int {
        guard session.last_message_at > 0 else { return 0 }
        return max(Int(Date().timeIntervalSince1970 - TimeInterval(session.last_message_at)) / 3600, 0)
    }

    private func lastMessageSnippet(for session: Session) -> String? {
        guard let lastMessage = session.last_message?
            .trimmingCharacters(in: .whitespacesAndNewlines),
            !lastMessage.isEmpty else {
            return nil
        }

        return String(lastMessage.prefix(18))
    }

    private func compareSessionPriority(_ first: Session, _ second: Session) -> Bool {
        let firstRecentlyActive = isRecentlyActive(first)
        let secondRecentlyActive = isRecentlyActive(second)

        if firstRecentlyActive != secondRecentlyActive {
            return firstRecentlyActive
        }

        let firstUnread = first.unread_count > 0
        let secondUnread = second.unread_count > 0

        if firstUnread != secondUnread {
            return firstUnread
        }

        let firstPinned = first.is_pinned ?? false
        let secondPinned = second.is_pinned ?? false

        if firstPinned != secondPinned {
            return firstPinned
        }

        if first.last_message_at != second.last_message_at {
            return first.last_message_at > second.last_message_at
        }

        return first.character_info.name.localizedCompare(second.character_info.name) == .orderedAscending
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

    private func chatDestination(for session: Session) -> some View {
        let character = session.character_info
        let bgImage = character.bg_image ?? BackgroundImageService.shared.generateBackgroundImageURL(for: character)
        return ChatView(
            characterID: character.character_id,
            characterName: character.name,
            characterAvatar: character.avatar,
            characterBackground: character.background,
            bgImage: bgImage
        )
    }

    private func prefilledChatDestination(for session: Session, prompt: String) -> some View {
        PrefilledChatRoute(
            characterID: session.character_info.character_id,
            prompt: prompt,
            destination: chatDestination(for: session)
        )
    }

    private func reconnectCard(for session: Session) -> some View {
        let prompt = recommendedPrompt(for: session)

        return VStack(alignment: .leading, spacing: 12) {
            NavigationLink(destination: chatDestination(for: session)) {
                ReconnectSessionRow(
                    session: session,
                    inactivityText: inactivityText(for: session)
                )
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 10) {
                Text("推薦開場")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color.white.opacity(0.5))

                Text(prompt)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white)
                    .lineSpacing(3)

                NavigationLink(destination: prefilledChatDestination(for: session, prompt: prompt)) {
                    HStack(spacing: 8) {
                        Image(systemName: "paperplane.fill")
                        Text("用這句開聊")
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(Color(hex: "8B5CF6"))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct HomeNextAction {
    let session: Session
    let filter: HomeSessionFilter
    let badgeTitle: String
    let badgeIcon: String
    let title: String
    let subtitle: String
    let primaryActionTitle: String
}

private struct PrefilledChatRoute<Destination: View>: View {
    let characterID: String
    let prompt: String
    let destination: Destination
    @State private var hasPreparedDraft = false

    var body: some View {
        destination
            .onAppear {
                guard !hasPreparedDraft else { return }
                hasPreparedDraft = true
                UserDefaults.standard.set(prompt, forKey: "chat_draft_\(characterID)")
            }
    }
}

private struct PulseCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(tint)

            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.54))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}

private struct ReconnectSessionRow: View {
    let session: Session
    let inactivityText: String

    var body: some View {
        HStack(spacing: 14) {
            AvatarView(url: session.character_info.avatar, name: session.character_info.name, size: 60)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(session.character_info.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)

                    if let relationship = session.character_info.relationship {
                        Text(relationship)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.76))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                }

                Text(inactivityText)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Color(hex: "FDE68A"))

                Text(session.last_message ?? "重新點進來，把你們的關係接上。")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.66))
                    .lineLimit(1)
            }

            Spacer()

            Image(systemName: "arrow.up.right.circle.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(Color.white.opacity(0.8))
        }
        .padding(16)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct HomeMetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(color)

            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.86))
                Text(subtitle)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.5))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct ContinueSessionCard<PrimaryDestination: View, PromptDestination: View>: View {
    let session: Session
    let prompt: String
    let primaryDestination: PrimaryDestination
    let promptDestination: PromptDestination

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                AvatarView(url: session.character_info.avatar, name: session.character_info.name, size: 56)

                VStack(alignment: .leading, spacing: 4) {
                    Text(session.character_info.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(session.character_info.relationship ?? "陪伴中")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.62))
                }

                Spacer()
            }

            Text(session.last_message ?? "繼續這段關係，讓對話不要斷開。")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color.white.opacity(0.8))
                .lineLimit(2)

            Text(prompt)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(Color.white.opacity(0.9))
                .lineSpacing(2)
                .lineLimit(2)

            HStack(spacing: 10) {
                NavigationLink(destination: promptDestination) {
                    HStack(spacing: 6) {
                        Image(systemName: "paperplane.fill")
                        Text("開聊")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color(hex: "8B5CF6"))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                NavigationLink(destination: primaryDestination) {
                    HStack(spacing: 6) {
                        Text("繼續")
                        Image(systemName: "arrow.up.right")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.92))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.1))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Spacer()
            }
        }
        .frame(width: 250, alignment: .leading)
        .padding(18)
        .background(
            LinearGradient(
                colors: [
                    Color.white.opacity(0.14),
                    Color.white.opacity(0.08)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}

private struct InboxSessionRow<PrimaryDestination: View, PromptDestination: View>: View {
    let session: Session
    let prompt: String
    let reason: String
    let primaryDestination: PrimaryDestination
    let promptDestination: PromptDestination

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            NavigationLink(destination: primaryDestination) {
                HStack(spacing: 14) {
                    ZStack(alignment: .bottomTrailing) {
                        AvatarView(url: session.character_info.avatar, name: session.character_info.name, size: 62)

                        if session.is_pinned ?? false {
                            Image(systemName: "pin.fill")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(5)
                                .background(Color(hex: "F25EA9"))
                                .clipShape(Circle())
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Text(session.character_info.name)
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(.white)
                                .lineLimit(1)

                            if let relationship = session.character_info.relationship {
                                Text(relationship)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(Color.white.opacity(0.8))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.white.opacity(0.09))
                                    .clipShape(Capsule())
                            }

                            Spacer()

                            Text(rowTimestamp)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(session.unread_count > 0 ? Color(hex: "F9A8D4") : Color.white.opacity(0.46))
                        }

                        HStack(spacing: 8) {
                            Text(session.last_message ?? "還沒有最新訊息")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(Color.white.opacity(session.unread_count > 0 ? 0.88 : 0.62))
                                .lineLimit(1)

                            Spacer()

                            if session.unread_count > 0 {
                                Text(session.unread_count > 99 ? "99+" : "\(session.unread_count)")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(Color(hex: "FB7185"))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(hex: "FDE68A"))

                    Text(reason)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Color.white.opacity(0.72))
                }

                Text(prompt)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
                    .lineSpacing(2)
                    .lineLimit(2)

                HStack(spacing: 10) {
                    NavigationLink(destination: promptDestination) {
                        HStack(spacing: 6) {
                            Image(systemName: "paperplane.fill")
                            Text("開聊")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color(hex: "8B5CF6"))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    NavigationLink(destination: primaryDestination) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.right")
                            Text("繼續")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white.opacity(0.9))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.09))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.09))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private var rowTimestamp: String {
        guard session.last_message_at > 0 else { return "剛剛" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        formatter.locale = Locale(identifier: "zh_Hant_TW")
        return formatter.localizedString(
            for: Date(timeIntervalSince1970: TimeInterval(session.last_message_at)),
            relativeTo: Date()
        )
    }
}

private struct CompanionStateChip: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(tint)

            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.58))

            Text(value)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.9)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

class SessionListViewModel: ObservableObject {
    @Published var sessions: [Session] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var activeSessionActionID: String?

    private let apiClient = APIClient.shared

    func loadSessions() {
        errorMessage = nil
        let userID = UserDefaults.standard.string(forKey: "currentUserID") ?? ""

        if userID.isEmpty {
            apiClient.getOrCreateUser { [weak self] result in
                switch result {
                case .success(let user):
                    UserDefaults.standard.set(user.user_id, forKey: "currentUserID")
                    self?.fetchSessions()
                case .failure(let error):
                    self?.errorMessage = "會話初始化失敗：\(error.localizedDescription)"
                }
            }
        } else {
            fetchSessions()
        }
    }

    private func fetchSessions() {
        isLoading = true

        apiClient.getSessions() { [weak self] result in
            self?.isLoading = false

            switch result {
            case .success(let response):
                self?.sessions = response.list.sorted { first, second in
                    let firstPinned = first.is_pinned ?? false
                    let secondPinned = second.is_pinned ?? false

                    if firstPinned != secondPinned {
                        return firstPinned
                    }
                    return first.last_message_at > second.last_message_at
                }
                self?.errorMessage = nil
            case .failure(let error):
                self?.errorMessage = "會話刷新失敗：\(error.localizedDescription)"
            }
        }
    }

    func deleteSession(at offsets: IndexSet) {
        let targets = offsets.map { sessions[$0] }
        let snapshot = sessions

        sessions.remove(atOffsets: offsets)
        activeSessionActionID = targets.first?.id

        targets.forEach { session in
            apiClient.deleteSession(sessionID: session.id) { [weak self] result in
                guard let self else { return }
                self.activeSessionActionID = nil
                switch result {
                case .success:
                    ToastManager.shared.success("會話已刪除")
                case .failure(let error):
                    self.sessions = snapshot
                    self.errorMessage = "刪除失敗：\(error.localizedDescription)"
                    ToastManager.shared.error("刪除失敗，已恢復會話")
                }
            }
        }
    }

    func togglePin(session: Session) {
        guard let index = sessions.firstIndex(where: { $0.id == session.id }) else { return }

        let snapshot = sessions
        var updatedSession = sessions[index]
        updatedSession.is_pinned = !(updatedSession.is_pinned ?? false)
        sessions[index] = updatedSession
        activeSessionActionID = session.id

        let characterID = session.character_info.character_id

        apiClient.updateSession(
            characterID: characterID,
            isPinned: updatedSession.is_pinned ?? false
        ) { [weak self] result in
            guard let self else { return }
            self.activeSessionActionID = nil
            switch result {
            case .success:
                ToastManager.shared.success(updatedSession.is_pinned == true ? "已置頂會話" : "已取消置頂")
            case .failure(let error):
                self.sessions = snapshot
                self.errorMessage = "置頂狀態儲存失敗：\(error.localizedDescription)"
                ToastManager.shared.error("置頂狀態未儲存，已恢復原順序")
            }
        }

        withAnimation {
            sessions.sort { first, second in
                let firstPinned = first.is_pinned ?? false
                let secondPinned = second.is_pinned ?? false

                if firstPinned != secondPinned {
                    return firstPinned
                }
                return first.last_message_at > second.last_message_at
            }
        }
    }
}
