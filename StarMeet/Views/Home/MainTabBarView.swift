import SwiftUI

struct MainTabBarView: View {
    @State private var selectedTab = 0
    @State private var isLoggedIn: Bool = true

    init() {
        #if DEBUG
        _selectedTab = State(initialValue: DebugLaunchOptions.current.initialTabIndex ?? 0)
        #endif
    }

    var body: some View {
        Group {
            if !isLoggedIn {
                LoginView(isLoggedIn: $isLoggedIn)
            } else {
                TabViewContent(selectedTab: $selectedTab)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.9), value: isLoggedIn)
        .onAppear {
            checkLoginStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: .userDidLogout)) { _ in
            isLoggedIn = false
        }
        .onReceive(NotificationCenter.default.publisher(for: .userDidLogin)) { _ in
            isLoggedIn = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .navigateToDiscoveryTab)) { _ in
            selectedTab = 1
        }
    }

    private func checkLoginStatus() {
        isLoggedIn = AppSession.isLoggedIn
    }
}

struct TabViewContent: View {
    @Binding var selectedTab: Int
    @State private var showCreateSheet = false

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [
                    Color(hex: "171320"),
                    Color(hex: "21182C"),
                    Color(hex: "18141F")
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            TabView(selection: $selectedTab) {
                HomeView()
                    .tabItem {
                        Label("訊息", systemImage: selectedTab == 0 ? "message.fill" : "message")
                    }
                    .tag(0)

                CharacterListView()
                    .tabItem {
                        Label("探索", systemImage: selectedTab == 1 ? "heart.fill" : "heart")
                    }
                    .tag(1)

                MemoryView()
                    .tabItem {
                        Label("記憶", systemImage: selectedTab == 2 ? "brain.head.profile.fill" : "brain.head.profile")
                    }
                    .tag(2)

                SettingsView()
                    .tabItem {
                        Label("我的", systemImage: selectedTab == 3 ? "person.fill" : "person")
                    }
                    .tag(3)
            }
            .tabViewStyle(.automatic)
            .tint(DesignSystem.Colors.primary)
            .toolbarBackground(Color(hex: "1A1623").opacity(0.95), for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarColorScheme(.dark, for: .tabBar)
            .onChange(of: selectedTab) { _ in
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }

            if selectedTab != 3 {
                VStack(spacing: 10) {
                    Text("建立角色")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white.opacity(0.92))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.2))
                        .clipShape(Capsule())

                    Button(action: { showCreateSheet = true }) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color(hex: "F2C6CF"), Color(hex: "EAB8C4"), Color(hex: "ECCFAF")],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 58, height: 58)
                                .shadow(color: Color(hex: "E7AAB8").opacity(0.22), radius: 12, y: 6)

                            Image(systemName: "plus")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                    .accessibilityLabel("建立角色")
                }
                .padding(.bottom, 16)
                .transition(.scale.combined(with: .opacity))
                .sheet(isPresented: $showCreateSheet) {
                    CharacterEditorView(viewModel: CharacterListViewModel())
                }
            }
        }
    }
}
