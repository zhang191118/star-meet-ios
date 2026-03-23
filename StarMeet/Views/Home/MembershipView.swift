import SwiftUI

struct MembershipView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = MembershipViewModel()
    @StateObject private var membershipManager = MembershipManager.shared
    @State private var isRestoring = false
    @State private var restoreMessage = ""

    var body: some View {
        ZStack {
            premiumBackground

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    membershipHeader
                    benefitsSection

                    if membershipManager.flowState != .idle || membershipManager.errorMessage != nil || membershipManager.statusMessage != nil {
                        purchaseFeedbackSection
                    }

                    plansSection
                    trustSection
                    faqSection
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 32)
            }
        }
        .navigationTitle("会员中心")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("关闭") { dismiss() }
                    .foregroundColor(.white.opacity(0.82))
            }
        }
        .onAppear {
            membershipManager.refreshMembershipStatus()
        }
    }

    private var premiumBackground: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: "110E1E"),
                    Color(hex: "19122B"),
                    Color(hex: "231937"),
                    Color(hex: "100B1B")
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color(hex: "FF8FB8").opacity(0.18))
                .frame(width: 280, height: 280)
                .blur(radius: 48)
                .offset(x: -120, y: -260)

            Circle()
                .fill(Color(hex: "F6C15A").opacity(0.16))
                .frame(width: 220, height: 220)
                .blur(radius: 42)
                .offset(x: 140, y: -170)

            Circle()
                .fill(Color(hex: "8B5CF6").opacity(0.14))
                .frame(width: 240, height: 240)
                .blur(radius: 50)
                .offset(x: 150, y: 280)
        }
    }

    private var membershipHeader: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "F6C15A"), Color(hex: "FF8FB8"), Color(hex: "8B5CF6")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 82, height: 82)
                        .shadow(color: Color(hex: "F6C15A").opacity(0.28), radius: 18, y: 10)

                    Image(systemName: membershipManager.isVIP ? "crown.fill" : "sparkles")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(membershipManager.isVIP ? "你已经在会员状态中" : "把陪伴体验拉满一点")
                        .font(.system(size: 27, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text(membershipManager.isVIP
                         ? "当前权益已经开启，聊天、互动和专属内容都会按更完整的模式运行。"
                         : "不是为了堆功能，而是让聊天更顺、关系更深、内容更自由。")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.74))
                        .lineSpacing(4)
                }

                Spacer(minLength: 0)
            }

            HStack(spacing: 10) {
                premiumChip(icon: "heart.fill", title: membershipManager.isVIP ? "权益已生效" : "更高关系浓度")
                premiumChip(icon: "brain.head.profile", title: "长期陪伴")
                premiumChip(icon: "sparkles", title: "限定体验")
            }

            HStack(spacing: 12) {
                statTile(
                    title: membershipManager.isVIP ? "会员状态" : "建议开启",
                    value: membershipManager.isVIP ? "VIP" : "升级",
                    accent: Color(hex: "FDE68A")
                )
                statTile(
                    title: "有效期",
                    value: membershipManager.isVIP ? membershipManager.expireDateText : "未开通",
                    accent: Color(hex: "FDBA74")
                )
            }
        }
        .padding(22)
        .background(
            LinearGradient(
                colors: [Color(hex: "2A1D3A"), Color(hex: "60385D"), Color(hex: "7A475A")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
        .shadow(color: Color(hex: "FF8FB8").opacity(0.24), radius: 24, y: 16)
    }

    private var benefitsSection: some View {
        membershipSurface(
            title: "开通后会得到什么",
            subtitle: "把会员价值说得具体，不让用户只看到价格。"
        ) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(viewModel.benefits, id: \.title) { benefit in
                    VStack(alignment: .leading, spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.white.opacity(0.08))
                                .frame(width: 42, height: 42)

                            Image(systemName: benefit.icon)
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(Color(hex: "FFB4C9"))
                        }

                        Text(benefit.title)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)

                        Text(benefit.description)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Color.white.opacity(0.64))
                            .lineSpacing(3)

                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, minHeight: 132, alignment: .leading)
                    .padding(16)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            }
        }
    }

    private var purchaseFeedbackSection: some View {
        membershipSurface(
            title: "当前状态",
            subtitle: "购买、恢复或同步中的状态会显示在这里。"
        ) {
            VStack(alignment: .leading, spacing: 12) {
                if membershipManager.flowState != .idle {
                    HStack(alignment: .top, spacing: 12) {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(.white)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(membershipManager.flowState.title)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                            Text(membershipManager.statusMessage ?? membershipManager.flowState.detail)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Color.white.opacity(0.66))
                        }
                    }
                } else if let errorMessage = membershipManager.errorMessage {
                    statusRow(
                        icon: "exclamationmark.triangle.fill",
                        iconColor: Color(hex: "FCA5A5"),
                        title: "购买没有完成",
                        detail: errorMessage
                    )
                } else if let statusMessage = membershipManager.statusMessage {
                    statusRow(
                        icon: "checkmark.circle.fill",
                        iconColor: Color(hex: "86EFAC"),
                        title: "状态已刷新",
                        detail: statusMessage
                    )
                }
            }
        }
    }

    private var plansSection: some View {
        membershipSurface(
            title: "选择适合你的方案",
            subtitle: "把常用方案放在前面，减少比价和犹豫。"
        ) {
            VStack(spacing: 12) {
                ForEach(viewModel.plans) { plan in
                    PlanCard(
                        plan: plan,
                        isSelected: viewModel.selectedPlan?.id == plan.id,
                        isCurrentPlan: membershipManager.isVIP && membershipManager.currentLevel == plan.membershipLevel
                    ) {
                        viewModel.selectedPlan = plan
                    }
                }

                if let selectedPlan = viewModel.selectedPlan {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: selectedPlan.membershipLevel == .lifetime ? "infinity.circle.fill" : "checkmark.circle.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(Color(hex: "FDE68A"))

                        VStack(alignment: .leading, spacing: 4) {
                            Text("已选 \(selectedPlan.name)")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                            Text(selectedPlan.detailDescription)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Color.white.opacity(0.62))
                                .lineSpacing(3)
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }

                Button(action: {
                    viewModel.purchase()
                }) {
                    Text(buttonTitle)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(canPurchaseSelectedPlan ? purchaseGradient : disabledGradient)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .disabled(!canPurchaseSelectedPlan)

                Button(action: restorePurchases) {
                    HStack(spacing: 8) {
                        if isRestoring {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .tint(.white)
                        } else {
                            Image(systemName: "arrow.clockwise.circle.fill")
                        }
                        Text(isRestoring ? "恢复中..." : "恢复购买")
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.86))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color.white.opacity(0.07))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .disabled(isRestoring)

                if !restoreMessage.isEmpty {
                    Text(restoreMessage)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.56))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var trustSection: some View {
        membershipSurface(
            title: "订阅透明说明",
            subtitle: "把用户最担心的续费、恢复和数据安全提前说清楚。"
        ) {
            VStack(spacing: 12) {
                TrustRow(
                    icon: "arrow.clockwise.circle.fill",
                    title: "支持恢复购买",
                    description: "换设备或重装后可以直接同步当前权益，不需要重复开通。"
                )

                TrustRow(
                    icon: "lock.shield.fill",
                    title: "过期后数据仍保留",
                    description: "聊天记录、角色关系和记忆内容不会因为会员到期被清空。"
                )

                TrustRow(
                    icon: "creditcard.fill",
                    title: "续费规则前置说明",
                    description: "月卡、季卡、年卡按订阅规则管理，终身会员为一次付费；具体以 App Store 购买页为准。"
                )
            }
        }
    }

    private var faqSection: some View {
        membershipSurface(
            title: "常见问题",
            subtitle: "把临门一脚前最容易卡住的疑问先解决。"
        ) {
            VStack(spacing: 10) {
                ForEach(viewModel.faqs, id: \.question) { faq in
                    FAQRow(question: faq.question, answer: faq.answer)
                }
            }
        }
    }

    private var purchaseGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "F6C15A"), Color(hex: "FF8FB8"), Color(hex: "8B5CF6")],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    private var disabledGradient: LinearGradient {
        LinearGradient(
            colors: [Color.white.opacity(0.10), Color.white.opacity(0.08)],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    private func membershipSurface<Content: View>(
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.60))
                    .lineSpacing(3)
            }

            content()
        }
        .padding(20)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private func premiumChip(icon: String, title: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.10))
        .clipShape(Capsule())
    }

    private func statTile(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.54))
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(accent)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func statusRow(icon: String, iconColor: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(iconColor)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                Text(detail)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.66))
                    .lineSpacing(3)
            }

            Spacer()
        }
        .padding(16)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var buttonTitle: String {
        if membershipManager.isPurchasing {
            return membershipManager.flowState.title
        }
        if let selectedPlan = viewModel.selectedPlan,
           membershipManager.isVIP,
           membershipManager.currentLevel == selectedPlan.membershipLevel {
            return "当前已是该套餐"
        }
        return viewModel.selectedPlan == nil ? "请选择订阅计划" : "立即开通会员"
    }

    private var canPurchaseSelectedPlan: Bool {
        guard let selectedPlan = viewModel.selectedPlan else { return false }
        if membershipManager.isPurchasing {
            return false
        }
        if membershipManager.isVIP, membershipManager.currentLevel == selectedPlan.membershipLevel {
            return false
        }
        return true
    }

    private func restorePurchases() {
        isRestoring = true
        restoreMessage = ""

        membershipManager.restorePurchases { restored in
            isRestoring = false
            restoreMessage = restored ? "已同步当前会员状态。" : "暂未发现可恢复的有效会员。"
            if restored {
                ToastManager.shared.success("会员状态已恢复")
            } else {
                ToastManager.shared.info("当前没有可恢复的有效订阅")
            }
        }
    }
}

struct PlanCard: View {
    let plan: SubscriptionPlan
    let isSelected: Bool
    let isCurrentPlan: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            Text(plan.name)
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white)

                            if let badge = plan.badgeText {
                                Text(badge)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color(hex: "1A132A"))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color(hex: "FDE68A"))
                                    .clipShape(Capsule())
                            }
                        }

                        Text(plan.duration)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color.white.opacity(0.58))
                    }

                    Spacer()

                    if isCurrentPlan {
                        Text("当前方案")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Color(hex: "86EFAC"))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color(hex: "86EFAC").opacity(0.12))
                            .clipShape(Capsule())
                    }
                }

                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    Text(plan.priceText)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text(plan.highlightDescription)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.64))
                }

                if plan.originalPrice > plan.price {
                    Text("原价 \(plan.originalPriceText)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.42))
                        .strikethrough()
                }

                Text(plan.detailDescription)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.68))
                    .lineSpacing(3)

                HStack(spacing: 8) {
                    ForEach(plan.membershipLevel.features.prefix(2), id: \.self) { feature in
                        Text(feature)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.74))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(isSelected ? Color.white.opacity(0.14) : Color.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(isSelected ? Color(hex: "FDE68A") : Color.white.opacity(0.05), lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct TrustRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 40, height: 40)

                Image(systemName: icon)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(Color(hex: "FFB4C9"))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                Text(description)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.64))
                    .lineSpacing(3)
            }

            Spacer()
        }
        .padding(16)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct FAQRow: View {
    let question: String
    let answer: String

    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    isExpanded.toggle()
                }
            }) {
                HStack(spacing: 12) {
                    Text(question)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.leading)

                    Spacer()

                    Image(systemName: isExpanded ? "minus.circle.fill" : "plus.circle.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(Color.white.opacity(0.56))
                }
                .padding(16)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)

            if isExpanded {
                Text(answer)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.66))
                    .lineSpacing(4)
                    .padding(.horizontal, 16)
                    .padding(.top, -2)
            }
        }
    }
}

class MembershipViewModel: ObservableObject {
    @Published var selectedPlan: SubscriptionPlan?
    @Published var benefits: [Benefit] = []
    @Published var plans: [SubscriptionPlan] = []
    @Published var faqs: [FAQ] = []

    private let apiClient = APIClient.shared
    private let membershipManager = MembershipManager.shared

    init() {
        loadData()
    }

    func loadData() {
        loadStaticContent()
        loadPlans()
    }

    private func loadStaticContent() {
        benefits = [
            Benefit(icon: "waveform", title: "语音消息", description: "语音互动更顺畅，不再被额度限制打断。"),
            Benefit(icon: "video", title: "视频消息", description: "能解锁更丰富的表达方式，让角色反馈更有临场感。"),
            Benefit(icon: "heart.fill", title: "更高互动上限", description: "长期关系培养更平滑，互动节奏不会轻易卡住。"),
            Benefit(icon: "photo.on.photo", title: "高清内容", description: "图片和部分限定内容会以更完整的质量呈现。"),
            Benefit(icon: "bell.slash", title: "减少打扰", description: "把无关的中断感降下来，让聊天更沉浸。"),
            Benefit(icon: "star.fill", title: "会员限定表达", description: "部分表情、玩法和专属内容会优先开放给会员。")
        ]

        faqs = [
            FAQ(question: "订阅后可以退款吗？", answer: "苹果订阅可通过 App Store 申请退款，其他支付方式请以对应购买说明和客服处理结果为准。"),
            FAQ(question: "会自动续费吗？", answer: "月卡、季卡、年卡按订阅规则管理，终身会员为一次付费；具体以 App Store 订阅页展示为准。"),
            FAQ(question: "会员过期后数据会保留吗？", answer: "会保留。聊天记录、角色关系和记忆不会清空，重新订阅即可继续完整体验。")
        ]
    }

    private func loadPlans() {
        let fallbackPlans = Self.defaultPlans
        plans = fallbackPlans
        selectedPlan = preferredPlan(in: fallbackPlans)

        apiClient.getSubscriptionPlans { [weak self] result in
            guard let self else { return }

            switch result {
            case .success(let catalog):
                let loadedPlans = catalog.compactMap(SubscriptionPlan.init(catalogPlan:))
                guard !loadedPlans.isEmpty else { return }

                let selectedPlanID = self.selectedPlan?.id
                self.plans = loadedPlans
                self.selectedPlan = loadedPlans.first(where: { $0.id == selectedPlanID }) ?? self.preferredPlan(in: loadedPlans)
            case .failure:
                break
            }
        }
    }

    func purchase() {
        guard let selectedPlan else { return }

        membershipManager.purchase(selectedPlan.membershipLevel) { [weak self] result in
            guard let self else { return }

            switch result {
            case .success:
                self.membershipManager.refreshMembershipStatus()
                ToastManager.shared.success("会员已开通，权益已刷新")
            case .failure:
                if let errorMessage = self.membershipManager.errorMessage, !errorMessage.isEmpty {
                    ToastManager.shared.error(errorMessage)
                }
            }
        }
    }

    private static let defaultPlans: [SubscriptionPlan] = [
        SubscriptionPlan(id: "monthly", name: "月卡", price: 30, originalPrice: 38, duration: "30天"),
        SubscriptionPlan(id: "quarterly", name: "季卡", price: 78, originalPrice: 98, duration: "90天"),
        SubscriptionPlan(id: "yearly", name: "年卡", price: 268, originalPrice: 368, duration: "365天"),
        SubscriptionPlan(id: "lifetime", name: "终身会员", price: 998, originalPrice: 1298, duration: "长期有效")
    ]

    private func preferredPlan(in plans: [SubscriptionPlan]) -> SubscriptionPlan? {
        if membershipManager.isVIP,
           let currentPlan = plans.first(where: { $0.membershipLevel == membershipManager.currentLevel }) {
            return currentPlan
        }

        return plans.first(where: { $0.membershipLevel == .yearly }) ?? plans.first
    }
}

struct Benefit: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let description: String
}

struct SubscriptionPlan: Identifiable {
    let id: String
    let name: String
    let price: Double
    let originalPrice: Double
    let duration: String

    init(id: String, name: String, price: Double, originalPrice: Double, duration: String) {
        self.id = id
        self.name = name
        self.price = price
        self.originalPrice = originalPrice
        self.duration = duration
    }

    init?(catalogPlan: SubscriptionCatalogPlan) {
        guard MembershipLevel(rawValue: catalogPlan.plan_id) != nil else {
            return nil
        }

        id = catalogPlan.plan_id
        name = catalogPlan.name
        price = catalogPlan.price
        originalPrice = catalogPlan.price
        duration = SubscriptionPlan.durationText(days: catalogPlan.duration)
    }

    var membershipLevel: MembershipLevel {
        switch id {
        case MembershipLevel.monthly.rawValue:
            return .monthly
        case MembershipLevel.quarterly.rawValue:
            return .quarterly
        case MembershipLevel.yearly.rawValue:
            return .yearly
        case MembershipLevel.lifetime.rawValue:
            return .lifetime
        default:
            return .monthly
        }
    }

    var priceText: String {
        "¥\(Self.priceFormatter.string(from: NSNumber(value: price)) ?? "\(price)")"
    }

    var originalPriceText: String {
        "¥\(Self.priceFormatter.string(from: NSNumber(value: originalPrice)) ?? "\(originalPrice)")"
    }

    var badgeText: String? {
        switch membershipLevel {
        case .yearly:
            return "人气推荐"
        case .lifetime:
            return "长期省心"
        default:
            return nil
        }
    }

    var highlightDescription: String {
        switch membershipLevel {
        case .free:
            return "基础模式"
        case .monthly:
            return "先轻量体验"
        case .quarterly:
            return "更适合稳定使用"
        case .yearly:
            return "长期最划算"
        case .lifetime:
            return "一次开通，持续可用"
        }
    }

    var detailDescription: String {
        switch membershipLevel {
        case .free:
            return "保留基础能力，适合先了解产品的整体体验。"
        case .monthly:
            return "适合先试一段时间，快速感受完整会员能力。"
        case .quarterly:
            return "适合已经开始建立固定聊天节奏的用户。"
        case .yearly:
            return "适合想长期培养关系、减少反复续费的人。"
        case .lifetime:
            return "适合已经确认长期使用，希望一次处理干净。"
        }
    }

    private static func durationText(days: Int) -> String {
        switch days {
        case 30:
            return "30天"
        case 90:
            return "90天"
        case 365:
            return "365天"
        default:
            return days >= 3650 ? "长期有效" : "\(days)天"
        }
    }

    private static let priceFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        formatter.decimalSeparator = "."
        return formatter
    }()
}

struct FAQ: Identifiable {
    let id = UUID()
    let question: String
    let answer: String
}
