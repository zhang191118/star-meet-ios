import SwiftUI

struct CharacterStoreView: View {
    @StateObject private var gachaManager = GachaManager.shared
    @State private var selectedTab = 0
    @State private var showingPurchaseSheet = false
    @State private var selectedCharacter: UserCharacter?
    
    var body: some View {
        NavigationView {
            ZStack {
                DesignSystem.Colors.night
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    storeTabs
                    
                    TabView(selection: $selectedTab) {
                        ownedCharactersView
                            .tag(0)
                        
                        allCharactersView
                            .tag(1)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
            }
            .navigationTitle("角色")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                loadData()
            }
            .sheet(isPresented: $showingPurchaseSheet) {
                if let character = selectedCharacter {
                    CharacterPurchaseSheet(character: character) {
                        showingPurchaseSheet = false
                    }
                }
            }
        }
    }
    
    private var storeTabs: some View {
        HStack(spacing: 0) {
            TabButton(title: "我的角色", isSelected: selectedTab == 0) {
                withAnimation { selectedTab = 0 }
            }
            
            TabButton(title: "角色商店", isSelected: selectedTab == 1) {
                withAnimation { selectedTab = 1 }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
    
    private var ownedCharactersView: some View {
        ScrollView {
            if gachaManager.ownedCharacters.isEmpty {
                EmptyOwnedView()
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    ForEach(gachaManager.ownedCharacters) { character in
                        OwnedCharacterCard(character: character) {
                            selectedCharacter = character
                            showingPurchaseSheet = true
                        }
                    }
                }
                .padding()
            }
        }
    }
    
    private var allCharactersView: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(gachaManager.pools.flatMap { $0.characters ?? [] }) { character in
                    StoreCharacterCard(character: character)
                }
            }
            .padding()
        }
    }
    
    private func loadData() {
        Task {
            gachaManager.loadOwnedCharacters()
            gachaManager.loadPools()
        }
    }
}

struct TabButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(isSelected ? .white : .white.opacity(0.6))
                
                Rectangle()
                    .fill(isSelected ? DesignSystem.Colors.primary : Color.clear)
                    .frame(height: 3)
                    .clipShape(Capsule())
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct OwnedCharacterCard: View {
    let character: UserCharacter
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    CharacterAvatar(character: character.character, size: 80)
                    
                    if character.isFavorite {
                        Image(systemName: "heart.fill")
                            .foregroundColor(.red)
                            .font(.caption)
                            .padding(4)
                            .background(Circle().fill(Color.white))
                            .offset(x: 4, y: -4)
                    }
                }
                
                Text(character.character?.name ?? "未知")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                HStack(spacing: 4) {
                    ForEach(0..<character.star_level, id: \.self) { _ in
                        Image(systemName: "star.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.yellow)
                    }
                }
                
                Text("经验: \(character.exp)")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(character.isFavorite ? DesignSystem.Colors.primary : Color.clear, lineWidth: 2)
            )
        }
    }
}

struct StoreCharacterCard: View {
    let character: GachaCharacter
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .topTrailing) {
                CharacterAvatar(character: character.character, size: 80)
                
                RarityBadge(rarity: character.rarity)
            }
            
            Text(character.character?.name ?? "未知")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.white)
                .lineLimit(1)
            
            Text("¥\(100 + character.weight * 50)")
                .font(.caption)
                .foregroundColor(DesignSystem.Colors.primary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.1))
        )
    }
}

struct CharacterAvatar: View {
    let character: AICharacter?
    let size: CGFloat
    
    var body: some View {
        ZStack {
            Circle()
                .fill(DesignSystem.Colors.purpleGradient)
                .frame(width: size, height: size)
            
            if let avatar = character?.avatar, let url = URL(string: avatar) {
                AsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Image(systemName: "person.fill")
                        .font(.system(size: size * 0.4))
                        .foregroundColor(.white)
                }
                .frame(width: size - 4, height: size - 4)
                .clipShape(Circle())
            } else {
                Image(systemName: "person.fill")
                    .font(.system(size: size * 0.4))
                    .foregroundColor(.white)
            }
        }
    }
}

struct RarityBadge: View {
    let rarity: GachaRarity
    
    var body: some View {
        Text(rarity.displayName)
            .font(.caption2)
            .fontWeight(.bold)
            .foregroundColor(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(rarityColor)
            .clipShape(Capsule())
    }
    
    private var rarityColor: Color {
        switch rarity {
        case .SSR: return .orange
        case .SR: return .purple
        case .R: return .blue
        case .N: return .gray
        }
    }
}

struct EmptyOwnedView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 60))
                .foregroundColor(.white.opacity(0.5))
            
            Text("还没有角色")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.white)
            
            Text("去抽卡获取你的第一个角色吧")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 100)
    }
}

struct CharacterPurchaseSheet: View {
    let character: UserCharacter
    let onDismiss: () -> Void
    
    @State private var selectedAction: String = "upgrade"
    
    var body: some View {
        NavigationView {
            ZStack {
                DesignSystem.Colors.night
                    .ignoresSafeArea()
                
                VStack(spacing: 24) {
                    CharacterAvatar(character: character.character, size: 120)
                    
                    Text(character.character?.name ?? "未知")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    HStack(spacing: 16) {
                        StarLevelView(level: character.star_level)
                        
                        VStack(alignment: .leading) {
                            Text("经验值")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.6))
                            Text("\(character.exp)")
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                    }
                    .padding()
                    .background(Color.white.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    
                    VStack(spacing: 12) {
                        PurchaseActionButton(
                            title: "升级",
                            subtitle: "消耗道具提升等级",
                            icon: "arrow.up.circle.fill",
                            isSelected: selectedAction == "upgrade"
                        ) {
                            selectedAction = "upgrade"
                        }
                        
                        PurchaseActionButton(
                            title: "设置为喜欢",
                            subtitle: "展示在角色列表首位",
                            icon: "heart.fill",
                            isSelected: selectedAction == "favorite"
                        ) {
                            selectedAction = "favorite"
                        }
                        
                        PurchaseActionButton(
                            title: "查看详情",
                            subtitle: "查看角色背景故事",
                            icon: "book.fill",
                            isSelected: selectedAction == "detail"
                        ) {
                            selectedAction = "detail"
                        }
                    }
                    
                    Spacer()
                    
                    Button {
                        onDismiss()
                    } label: {
                        Text("确认")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(DesignSystem.Colors.purpleGradient)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                }
                .padding()
            }
            .navigationTitle("角色详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") {
                        onDismiss()
                    }
                    .foregroundColor(DesignSystem.Colors.primary)
                }
            }
        }
    }
}

struct PurchaseActionButton: View {
    let title: String
    let subtitle: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(isSelected ? DesignSystem.Colors.primary : .white)
                    .frame(width: 40)
                
                VStack(alignment: .leading) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                }
                
                Spacer()
                
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? DesignSystem.Colors.primary : .white.opacity(0.5))
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? DesignSystem.Colors.primary.opacity(0.2) : Color.white.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? DesignSystem.Colors.primary : Color.clear, lineWidth: 2)
            )
        }
    }
}

struct StarLevelView: View {
    let level: Int
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "star.fill")
                .foregroundColor(.yellow)
            
            Text("Lv.\(level)")
                .font(.headline)
                .foregroundColor(.white)
        }
    }
}

#Preview {
    CharacterStoreView()
}
