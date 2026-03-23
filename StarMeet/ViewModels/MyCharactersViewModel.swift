import Foundation
import Combine

class MyCharactersViewModel: ObservableObject {
    @Published var myCharacters: [AICharacter] = []
    @Published var isLoading = false
    @Published var error: String?
    
    private let gachaManager = GachaManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        // 订阅 GachaManager 的变化
        gachaManager.$ownedCharacters
            .receive(on: DispatchQueue.main)
            .sink { [weak self] characters in
                // 将 UserCharacter 转换为 AICharacter
                self?.myCharacters = characters.compactMap { userChar -> AICharacter? in
                    // 优先使用 character 关联对象
                    if let char = userChar.character {
                        return char
                    }
                    // 如果没有关联对象，创建基本对象
                    return AICharacter(
                        character_id: userChar.character_id,
                        name: "角色",
                        gender: "female",
                        avatar: nil,
                        is_public: false,
                        is_favorited: userChar.is_favorite
                    )
                }
            }
            .store(in: &cancellables)
        
        gachaManager.$isLoading
            .receive(on: DispatchQueue.main)
            .assign(to: &$isLoading)
        
        gachaManager.$error
            .receive(on: DispatchQueue.main)
            .assign(to: &$error)
    }
    
    func loadMyCharacters() {
        gachaManager.loadOwnedCharacters()
    }
}
