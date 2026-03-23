import SwiftUI
import UIKit

private enum ProfileFieldEditor: String, Identifiable {
    case nickname
    case age

    var id: String { rawValue }

    var title: String {
        switch self {
        case .nickname:
            return "修改昵称"
        case .age:
            return "修改年龄"
        }
    }

    var placeholder: String {
        switch self {
        case .nickname:
            return "给自己起一个名字"
        case .age:
            return "例如 24"
        }
    }
}

struct ProfileView: View {
    @State private var nickname = ""
    @State private var gender = ""
    @State private var age = 0
    @State private var avatarURL = ""
    @State private var isLoading = false
    @State private var showImagePicker = false
    @State private var selectedImage: UIImage?
    @State private var showLogoutAlert = false
    @State private var activeEditor: ProfileFieldEditor?
    @State private var editorDraft = ""
    @State private var showGenderPicker = false
    @State private var feedbackMessage = ""
    @State private var feedbackColor = Color(hex: "0F766E")
    @State private var feedbackIsError = false

    private let apiClient = APIClient.shared

    var body: some View {
        NavigationStack {
            ZStack {
                profileBackground
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        heroCard
                        profileSection
                        preferenceSection
                        securitySection
                        logoutSection
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 16)
                    .padding(.bottom, 32)
                }

                if isLoading {
                    loadingOverlay
                }
            }
            .navigationTitle("个人中心")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("退出") {
                        showLogoutAlert = true
                    }
                    .foregroundColor(Color(hex: "7C2D12"))
                }
            }
            .onAppear {
                loadUserInfo()
            }
            .sheet(isPresented: $showImagePicker) {
                ProfilePhotoPicker(image: $selectedImage)
            }
            .sheet(item: $activeEditor) { field in
                ProfileFieldEditorSheet(
                    field: field,
                    text: $editorDraft
                ) {
                    applyEditor(field)
                }
            }
            .confirmationDialog("选择性别", isPresented: $showGenderPicker, titleVisibility: .visible) {
                Button("女生") {
                    gender = "female"
                    updateUserInfo()
                }
                Button("男生") {
                    gender = "male"
                    updateUserInfo()
                }
                Button("保留") {
                    gender = "unknown"
                    updateUserInfo()
                }
                Button("取消", role: .cancel) {}
            }
            .alert("退出登录", isPresented: $showLogoutAlert) {
                Button("取消", role: .cancel) {}
                Button("退出", role: .destructive) {
                    logout()
                }
            } message: {
                Text("本地登录状态会清除，聊天记录仍保留在账号中。")
            }
            .onChange(of: selectedImage) { _, newValue in
                if newValue != nil {
                    uploadAvatar()
                }
            }
        }
    }

    private var profileBackground: some View {
        LinearGradient(
            colors: [
                Color(hex: "FFF7F2"),
                Color(hex: "FDF1F3"),
                Color(hex: "F7EFFB")
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 16) {
                Button {
                    showImagePicker = true
                } label: {
                    ZStack(alignment: .bottomTrailing) {
                        avatarView(size: 92)

                        Circle()
                            .fill(Color.white)
                            .frame(width: 28, height: 28)
                            .overlay(
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Color(hex: "C2410C"))
                            )
                            .shadow(color: Color.black.opacity(0.08), radius: 8, y: 3)
                    }
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 8) {
                    Text(displayName)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundColor(Color(hex: "1F2937"))

                    Text(profileSummary)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color(hex: "6B7280"))
                        .lineSpacing(3)

                    HStack(spacing: 8) {
                        profileChip(icon: "person.fill", title: genderDisplay)
                        profileChip(icon: "birthday.cake.fill", title: age > 0 ? "\(age) 岁" : "年龄未设置")
                    }
                }

                Spacer(minLength: 0)
            }

            if !feedbackMessage.isEmpty {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: feedbackIsError ? "exclamationmark.triangle.fill" : "checkmark.seal.fill")
                        .foregroundColor(feedbackColor)
                    Text(feedbackMessage)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color(hex: "374151"))
                        .lineSpacing(3)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.72))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .padding(22)
        .background(
            LinearGradient(
                colors: [
                    Color(hex: "F8D8D0"),
                    Color(hex: "F2C9D4"),
                    Color(hex: "E9D3F7")
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(Color.white.opacity(0.72), lineWidth: 1)
        )
        .shadow(color: Color(hex: "D8B4A7").opacity(0.18), radius: 20, y: 10)
    }

    private var profileSection: some View {
        profileCard(title: "基本资料", subtitle: "只保留当前账号已经支持的资料项。") {
            VStack(spacing: 12) {
                editableRow(icon: "pencil.line", title: "昵称", value: displayName) {
                    editorDraft = nickname
                    activeEditor = .nickname
                }

                editableRow(icon: "figure.stand", title: "性别", value: genderDisplay) {
                    showGenderPicker = true
                }

                editableRow(icon: "calendar", title: "年龄", value: age > 0 ? "\(age) 岁" : "未设置") {
                    editorDraft = age > 0 ? "\(age)" : ""
                    activeEditor = .age
                }
            }
        }
    }

    private var preferenceSection: some View {
        profileCard(title: "资料提示", subtitle: "交互保持轻量，但把当前状态说清楚。") {
            VStack(spacing: 12) {
                infoRow(
                    icon: "photo.fill",
                    title: "头像",
                    detail: avatarURL.isEmpty ? "还没有上传头像，点上方头像即可更换。" : "头像已经同步到当前账号。"
                )

                infoRow(
                    icon: "arrow.triangle.2.circlepath",
                    title: "资料同步",
                    detail: "昵称、性别和年龄会直接更新到当前账号，下次打开仍会保留。"
                )
            }
        }
    }

    private var securitySection: some View {
        profileCard(title: "账户说明", subtitle: "不引入额外入口，只保留已存在的账号动作。") {
            VStack(spacing: 12) {
                infoRow(
                    icon: "lock.shield.fill",
                    title: "登录状态",
                    detail: "退出后只会清除本地会话，不会删除你的聊天记录。"
                )

                infoRow(
                    icon: "tray.and.arrow.down.fill",
                    title: "本地缓存",
                    detail: "网络暂时不可用时，页面会优先展示最近一次保存的资料。"
                )
            }
        }
    }

    private var logoutSection: some View {
        Button {
            showLogoutAlert = true
        } label: {
            Text("退出登录")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(Color(hex: "B91C1C"))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.white.opacity(0.86))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private var loadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.18)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(Color(hex: "C2410C"))

                Text("正在同步资料...")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(hex: "1F2937"))
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 22)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }

    private func profileCard<Content: View>(
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(Color(hex: "1F2937"))

                Text(subtitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color(hex: "6B7280"))
                    .lineSpacing(3)
            }

            content()
        }
        .padding(20)
        .background(Color.white.opacity(0.84))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.92), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.05), radius: 18, y: 6)
    }

    private func editableRow(icon: String, title: String, value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                rowIcon(icon)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color(hex: "6B7280"))

                    Text(value)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Color(hex: "111827"))
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Color(hex: "9CA3AF"))
            }
            .padding(16)
            .background(Color(hex: "FFF9F6"))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func infoRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            rowIcon(icon)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(hex: "111827"))

                Text(detail)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color(hex: "6B7280"))
                    .lineSpacing(3)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color(hex: "FFF9F6"))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func rowIcon(_ systemName: String) -> some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [Color(hex: "F6D7C8"), Color(hex: "ECD5F5")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 44, height: 44)
            .overlay(
                Image(systemName: systemName)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(Color(hex: "9A3412"))
            )
    }

    private func profileChip(icon: String, title: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundColor(Color(hex: "7C2D12"))
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.76))
        .clipShape(Capsule())
    }

    private func avatarView(size: CGFloat) -> some View {
        ZStack {
            if let image = selectedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if !avatarURL.isEmpty, let url = URL(string: avatarURL) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Circle()
                        .fill(Color.white.opacity(0.24))
                }
            } else {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.96), Color.white.opacity(0.44)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        Text(String(displayName.prefix(1)).uppercased())
                            .font(.system(size: size * 0.34, weight: .bold, design: .rounded))
                            .foregroundColor(Color(hex: "C2410C"))
                    )
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(
            Circle()
                .stroke(Color.white.opacity(0.88), lineWidth: 3)
        )
        .shadow(color: Color.black.opacity(0.10), radius: 14, y: 8)
    }

    private var displayName: String {
        let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "点击设置昵称" : trimmed
    }

    private var genderDisplay: String {
        switch gender {
        case "male":
            return "男生"
        case "female":
            return "女生"
        default:
            return "保留"
        }
    }

    private var profileSummary: String {
        if age > 0 {
            return "头像、昵称和基础资料都可以直接在这里调整，当前展示的是 \(genderDisplay) · \(age) 岁。"
        }
        return "头像、昵称和基础资料都可以直接在这里调整，先补齐资料会让个人页更完整。"
    }

    private func applyEditor(_ field: ProfileFieldEditor) -> Bool {
        switch field {
        case .nickname:
            let trimmed = editorDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                feedbackMessage = "昵称不能为空"
                feedbackColor = .red
                feedbackIsError = true
                return false
            }
            nickname = trimmed
            updateUserInfo()
            return true
        case .age:
            guard let parsedAge = Int(editorDraft), parsedAge > 0, parsedAge < 150 else {
                feedbackMessage = "年龄请输入 1 到 149 之间的数字"
                feedbackColor = .red
                feedbackIsError = true
                return false
            }
            age = parsedAge
            updateUserInfo()
            return true
        }
    }

    private func loadUserInfo() {
        isLoading = true

        apiClient.getUserInfo { result in
            DispatchQueue.main.async {
                isLoading = false

                switch result {
                case .success(let user):
                    apply(user: user)
                    feedbackMessage = ""
                    feedbackIsError = false
                case .failure:
                    nickname = UserDefaults.standard.string(forKey: "userNickname") ?? ""
                    gender = UserDefaults.standard.string(forKey: "userGender") ?? ""
                    age = UserDefaults.standard.integer(forKey: "userAge")
                    avatarURL = UserDefaults.standard.string(forKey: "userAvatar") ?? ""
                    feedbackMessage = "当前显示的是本地缓存资料。"
                    feedbackColor = Color(hex: "9A3412")
                    feedbackIsError = false
                }
            }
        }
    }

    private func updateUserInfo() {
        isLoading = true

        apiClient.updateUserInfo(
            nickname: nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : nickname.trimmingCharacters(in: .whitespacesAndNewlines),
            gender: gender.isEmpty ? nil : gender,
            age: age > 0 ? age : nil
        ) { result in
            DispatchQueue.main.async {
                isLoading = false

                switch result {
                case .success(let user):
                    apply(user: user)
                    feedbackMessage = "资料已更新"
                    feedbackColor = Color(hex: "0F766E")
                    feedbackIsError = false
                case .failure(let error):
                    feedbackMessage = error.localizedDescription
                    feedbackColor = .red
                    feedbackIsError = true
                }
            }
        }
    }

    private func apply(user: User) {
        nickname = user.nickname ?? nickname
        gender = user.gender
        age = user.age
        avatarURL = user.avatar ?? avatarURL

        UserDefaults.standard.set(user.nickname, forKey: "userNickname")
        UserDefaults.standard.set(user.gender, forKey: "userGender")
        UserDefaults.standard.set(user.age, forKey: "userAge")
        UserDefaults.standard.set(user.avatar, forKey: "userAvatar")
    }

    private func uploadAvatar() {
        guard let image = selectedImage,
              let imageData = image.jpegData(compressionQuality: 0.8) else {
            return
        }

        isLoading = true

        guard let url = URL(string: "\(APIConfig.baseURL)/api/v1/user/avatar") else {
            isLoading = false
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"

        if let authorization = AppSession.authorizationHeader() {
            request.setValue(authorization, forHTTPHeaderField: "Authorization")
        }

        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"avatar.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        request.httpBody = body

        URLSession.shared.dataTask(with: request) { data, _, _ in
            DispatchQueue.main.async {
                isLoading = false

                guard let data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let avatar = (json["data"] as? [String: Any])?["avatar"] as? String else {
                    feedbackMessage = "头像上传失败，请稍后再试"
                    feedbackColor = .red
                    feedbackIsError = true
                    return
                }

                avatarURL = avatar
                UserDefaults.standard.set(avatar, forKey: "userAvatar")
                feedbackMessage = "头像已更新"
                feedbackColor = Color(hex: "0F766E")
                feedbackIsError = false
            }
        }.resume()
    }

    private func logout() {
        UserDefaults.standard.removeObject(forKey: AppConfig.StorageKey.userID)
        UserDefaults.standard.removeObject(forKey: "userNickname")
        UserDefaults.standard.removeObject(forKey: "userGender")
        UserDefaults.standard.removeObject(forKey: "userAge")
        UserDefaults.standard.removeObject(forKey: "userAvatar")
        UserDefaults.standard.removeObject(forKey: "onboardingCompleted")
        AppSession.clearLogin(notify: true)
    }
}

private struct ProfileFieldEditorSheet: View {
    let field: ProfileFieldEditor
    @Binding var text: String
    let onSave: () -> Bool

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                Text(field == .nickname ? "修改后会同步到当前账号。" : "年龄仅支持整数。")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color(hex: "6B7280"))

                TextField(field.placeholder, text: $text)
                    .font(.system(size: 17, weight: .medium))
                    .keyboardType(field == .age ? .numberPad : .default)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)
                    .background(Color(hex: "FFF9F6"))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                Spacer()
            }
            .padding(22)
            .background(
                LinearGradient(
                    colors: [Color(hex: "FFF9F6"), Color(hex: "FDF2F8")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
            .navigationTitle(field.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if onSave() {
                            dismiss()
                        }
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}

private struct ProfilePhotoPicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let parent: ProfilePhotoPicker

        init(_ parent: ProfilePhotoPicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            parent.image = info[.originalImage] as? UIImage
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
