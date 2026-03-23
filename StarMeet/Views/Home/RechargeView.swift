import SwiftUI

struct RechargeView: View {
    @StateObject private var currencyManager = CurrencyManager.shared
    @State private var selectedCurrency: CurrencyType = .star
    @State private var showPurchaseAlert = false
    @State private var selectedPackage: RechargePackage?
    @State private var isPurchasing = false

    var body: some View {
        ZStack {
            rechargeBackground

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    heroBalanceSection
                    if let errorMessage = currencyManager.error, !errorMessage.isEmpty {
                        errorSection(message: errorMessage)
                    }
                    currencyTypeSelector
                    packagesSection
                    safetySection
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 32)
            }
        }
        .navigationTitle("充值")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            currencyManager.loadBalance()
            currencyManager.loadPackages()
        }
        .onChange(of: currencyManager.packages.map(\.id)) { _ in
            let packages = currencyManager.packages
            guard !packages.isEmpty else { return }
            if !packages.contains(where: { $0.currency == selectedCurrency }) {
                selectedCurrency = packages.first?.currency ?? selectedCurrency
            }
        }
        .alert("确认购买", isPresented: $showPurchaseAlert) {
            Button("取消", role: .cancel) {}
            Button("确认") {
                if let package = selectedPackage {
                    purchasePackage(package)
                }
            }
        } message: {
            Text("确认购买 \(selectedPackage?.name ?? "") 吗？完成后会自动到账。")
        }
        .overlay {
            if isPurchasing {
                ZStack {
                    Color.black.opacity(0.55)
                        .ignoresSafeArea()

                    VStack(spacing: 14) {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(.white)
                            .scaleEffect(1.2)
                        Text("正在完成购买...")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 28)
                    .padding(.vertical, 24)
                    .background(Color.white.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
            }
        }
    }

    private var rechargeBackground: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: "110E1E"),
                    Color(hex: "1B1530"),
                    Color(hex: "241A39"),
                    Color(hex: "0F0B1B")
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(accentColor.opacity(0.20))
                .frame(width: 280, height: 280)
                .blur(radius: 50)
                .offset(x: -120, y: -270)

            Circle()
                .fill(Color.white.opacity(0.10))
                .frame(width: 220, height: 220)
                .blur(radius: 46)
                .offset(x: 150, y: 280)
        }
    }

    private var heroBalanceSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    Circle()
                        .fill(currencyGradient(for: selectedCurrency))
                        .frame(width: 78, height: 78)
                        .shadow(color: accentColor.opacity(0.30), radius: 18, y: 10)

                    Image(systemName: selectedCurrency.icon)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("把余额准备好，再轻松进入互动")
                        .font(.system(size: 27, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text("不同货币对应不同玩法，先选用途，再选一个最顺手的充值包。")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.72))
                        .lineSpacing(4)
                }
            }

            HStack(spacing: 10) {
                balanceTile(currency: .star, balance: currencyManager.starBalance)
                balanceTile(currency: .moon, balance: currencyManager.moonBalance)
                balanceTile(currency: .sun, balance: currencyManager.sunBalance)
            }

            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill")
                    .foregroundColor(Color(hex: "86EFAC"))
                Text("安全支付，按系统购买流程完成，到账后会自动刷新余额。")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.58))
                Spacer()
            }
        }
        .padding(22)
        .background(
            LinearGradient(
                colors: [
                    accentColor.opacity(0.95),
                    accentColor.opacity(0.72),
                    Color(hex: "2A223F")
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    private func balanceTile(currency: CurrencyType, balance: Int64) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: currency.icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
            Text("\(balance)")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
            Text(currency.displayName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.62))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var currencyTypeSelector: some View {
        sectionSurface(
            title: "先选你要补哪一种货币",
            subtitle: "把用途写清楚，避免用户在抽卡、礼物和会员之间来回猜。"
        ) {
            VStack(spacing: 12) {
                ForEach([CurrencyType.star, .moon, .sun], id: \.self) { type in
                    currencyTypeButton(type: type)
                }
            }
        }
    }

    private func currencyTypeButton(type: CurrencyType) -> some View {
        let isSelected = selectedCurrency == type

        return Button(action: { selectedCurrency = type }) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(isSelected ? currencyGradient(for: type) : LinearGradient(colors: [Color.white.opacity(0.08), Color.white.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 46, height: 46)

                    Image(systemName: type.icon)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(type.displayName)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                    Text(currencyHint(for: type))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.62))
                        .lineSpacing(3)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(isSelected ? .white : Color.white.opacity(0.32))
            }
            .padding(16)
            .background(Color.white.opacity(isSelected ? 0.10 : 0.06))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(isSelected ? accentColor.opacity(0.50) : Color.white.opacity(0.05), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var packagesSection: some View {
        let filteredPackages = currencyManager.packages
            .filter { $0.currency == selectedCurrency }
            .sorted { $0.amount < $1.amount }

        return sectionSurface(
            title: "\(selectedCurrency.displayName) 套餐",
            subtitle: "默认按更容易下手的顺序排，让充值动作足够直接。"
        ) {
            VStack(spacing: 12) {
                if filteredPackages.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(currencyManager.error == nil ? "正在准备可用套餐..." : "暂时还没拿到可用套餐。")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(Color.white.opacity(0.56))
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if currencyManager.error != nil {
                            Button("重新加载") {
                                currencyManager.loadBalance()
                                currencyManager.loadPackages()
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                        }
                    }
                    .padding(.vertical, 8)
                } else {
                    ForEach(filteredPackages) { package in
                        packageCard(package, isRecommended: package.id == recommendedPackageID(in: filteredPackages))
                    }
                }
            }
        }
    }

    private func packageCard(_ package: RechargePackage, isRecommended: Bool) -> some View {
        Button(action: {
            selectedPackage = package
            showPurchaseAlert = true
        }) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(currencyGradient(for: selectedCurrency))
                        .frame(width: 58, height: 58)

                    Image(systemName: selectedCurrency.icon)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(package.name)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)

                        if isRecommended {
                            Text("推荐")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color(hex: "120F23"))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color(hex: "FDE68A"))
                                .clipShape(Capsule())
                        }
                    }

                    Text(packageDetailText(for: package))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.62))
                        .lineSpacing(3)

                    HStack(spacing: 8) {
                        packageMetaChip("\(package.amount) \(selectedCurrency.displayName)")
                        if package.amount >= 300 {
                            packageMetaChip("额外多送 \(package.amount / 10)")
                        } else {
                            packageMetaChip("适合快速补充")
                        }
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    Text("¥\(Int(package.price))")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    if package.amount >= 300 {
                        Text("多送 \(package.amount / 10)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Color(hex: "86EFAC"))
                    }
                }
            }
            .padding(18)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(isRecommended ? accentColor.opacity(0.45) : Color.white.opacity(0.05), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isPurchasing)
    }

    private var safetySection: some View {
        sectionSurface(
            title: "购买前说明",
            subtitle: "尽量把到账和支付风险讲清楚，减少用户犹豫。"
        ) {
            VStack(spacing: 12) {
                safetyRow(
                    icon: "checkmark.shield.fill",
                    title: "支付流程受系统保护",
                    description: "购买会通过系统支付流程完成，不会在页面内额外索取敏感信息。"
                )
                safetyRow(
                    icon: "arrow.clockwise.circle.fill",
                    title: "到账后自动刷新",
                    description: "购买成功后会自动同步余额；如果网络较慢，也可稍后重新进入页面查看。"
                )
            }
        }
    }

    private func errorSection(message: String) -> some View {
        sectionSurface(
            title: "当前状态",
            subtitle: "余额或套餐拉取失败时，把原因直接放在页面里。"
        ) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(Color(hex: "FBBF24"))

                VStack(alignment: .leading, spacing: 6) {
                    Text("数据还没同步成功")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                    Text(message)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.66))
                        .lineSpacing(3)
                }

                Spacer()

                Button("重试") {
                    currencyManager.loadBalance()
                    currencyManager.loadPackages()
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.08))
                .clipShape(Capsule())
            }
            .padding(16)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func safetyRow(icon: String, title: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 40, height: 40)

                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(accentColor)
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

    private func packageMetaChip(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(Color.white.opacity(0.72))
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.08))
            .clipShape(Capsule())
    }

    private func sectionSurface<Content: View>(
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

    private var accentColor: Color {
        switch selectedCurrency {
        case .star:
            return Color(hex: "F59E0B")
        case .moon:
            return Color(hex: "A855F7")
        case .sun:
            return Color(hex: "F97316")
        }
    }

    private func currencyHint(for type: CurrencyType) -> String {
        switch type {
        case .star:
            return "更适合基础互动、礼物和轻量消耗。"
        case .moon:
            return "更适合抽取角色、活动玩法和高级内容。"
        case .sun:
            return "更适合会员、限定权益和高价值能力。"
        }
    }

    private func packageDetailText(for package: RechargePackage) -> String {
        if package.amount >= 300 {
            return "适合想一次补足，减少频繁充值的人。"
        }
        if package.amount >= 100 {
            return "适合日常稳定使用，性价比较均衡。"
        }
        return "适合先少量补充，快速进入当前玩法。"
    }

    private func recommendedPackageID(in packages: [RechargePackage]) -> RechargePackage.ID? {
        if let package = packages.first(where: { $0.amount >= 300 }) {
            return package.id
        }
        let middleIndex = max(packages.count / 2, 0)
        return packages.indices.contains(middleIndex) ? packages[middleIndex].id : packages.first?.id
    }

    private func currencyGradient(for type: CurrencyType) -> LinearGradient {
        switch type {
        case .star:
            return LinearGradient(colors: [Color(hex: "F59E0B"), Color(hex: "F97316")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .moon:
            return LinearGradient(colors: [Color(hex: "8B5CF6"), Color(hex: "D946EF")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .sun:
            return LinearGradient(colors: [Color(hex: "F97316"), Color(hex: "EF4444")], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private func purchasePackage(_ package: RechargePackage) {
        isPurchasing = true
        currencyManager.recharge(package: package) { success in
            isPurchasing = false
            if success {
                ToastManager.shared.success("充值成功！\(package.amount) \(package.currency.displayName) 已到账")
            } else {
                ToastManager.shared.error("充值失败，请稍后重试")
            }
        }
    }
}
