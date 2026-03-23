import SwiftUI
import PhotosUI

// MARK: - 图片选择器
struct ImagePickerView: View {
    @Binding var selectedImages: [UIImage]
    @Binding var isPresented: Bool
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var isLoading = false

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // 图片网格
                if selectedImages.isEmpty {
                    emptyState
                } else {
                    imageGrid
                }

                // 提示
                Text("最多选择 9 张图片")
                    .font(DesignSystem.Typography.caption1)
                    .foregroundColor(DesignSystem.Colors.textTertiary)
            }
            .navigationTitle("选择图片")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        isPresented = false
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    if isLoading {
                        ProgressView()
                    } else {
                        Button("完成") {
                            isPresented = false
                        }
                        .disabled(selectedImages.isEmpty)
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            PhotosPicker(selection: $selectedItems, maxSelectionCount: 9, matching: .images) {
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(DesignSystem.Colors.primary.opacity(0.1))
                            .frame(width: 80, height: 80)

                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 32))
                            .foregroundColor(DesignSystem.Colors.primary)
                    }

                    Text("点击选择图片")
                        .font(DesignSystem.Typography.subheadline)
                        .foregroundColor(DesignSystem.Colors.textSecondary)
                }
            }
            .onChange(of: selectedItems) { newValue in
                if let first = newValue.first {
                    loadImage(from: first)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var imageGrid: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 8),
                GridItem(.flexible(), spacing: 8),
                GridItem(.flexible(), spacing: 8)
            ], spacing: 8) {
                ForEach(Array(selectedImages.enumerated()), id: \.offset) { index, image in
                    ZStack(alignment: .topTrailing) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 100, height: 100)
                            .clipped()
                            .cornerRadius(8)

                        // 删除按钮
                        Button(action: {
                            selectedImages.remove(at: index)
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 20))
                                .foregroundColor(.white)
                                .background(Circle().fill(Color.black.opacity(0.5)))
                        }
                        .offset(x: 4, y: -4)
                    }
                }

                // 添加更多按钮
                if selectedImages.count < 9 {
                    PhotosPicker(selection: $selectedItems, maxSelectionCount: 9 - selectedImages.count, matching: .images) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [5]))
                                .foregroundColor(DesignSystem.Colors.border)
                                .frame(width: 100, height: 100)

                            Image(systemName: "plus")
                                .font(.system(size: 24))
                                .foregroundColor(DesignSystem.Colors.textSecondary)
                        }
                    }
                    .onChange(of: selectedItems) { newValue in
                        if let first = newValue.first {
                            loadMoreImages(from: first)
                        }
                    }
                }
            }
            .padding()
        }
    }

    private func loadImage(from item: PhotosPickerItem?) {
        guard let item = item else { return }
        isLoading = true

        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                await MainActor.run {
                    selectedImages.append(image)
                    selectedItems = []
                    isLoading = false
                }
            }
        }
    }

    private func loadMoreImages(from item: PhotosPickerItem?) {
        guard let item = item else { return }
        isLoading = true

        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                await MainActor.run {
                    if selectedImages.count < 9 {
                        selectedImages.append(image)
                    }
                    selectedItems = []
                    isLoading = false
                }
            }
        }
    }
}

// MARK: - 图片消息气泡
struct ImageMessageBubble: View {
    let images: [UIImage]
    let isUser: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            if images.count == 1 {
                singleImageView(images[0])
            } else {
                multipleImagesView
            }
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func singleImageView(_ image: UIImage) -> some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFill()
            .frame(maxWidth: 200, maxHeight: 200)
            .clipped()
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isUser ? DesignSystem.Colors.primary.opacity(0.3) : Color.clear, lineWidth: 2)
            )
    }

    private var multipleImagesView: some View {
        let columns = images.count <= 4 ? 2 : 3

        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: columns), spacing: 4) {
            ForEach(Array(images.prefix(9).enumerated()), id: \.offset) { _, image in
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 100)
                    .clipped()
            }
        }
        .frame(maxWidth: 220)
        .cornerRadius(16)
    }
}

// MARK: - 图片预览视图
struct ImagePreviewView: View {
    let images: [UIImage]
    let startIndex: Int
    @Environment(\.dismiss) private var dismiss
    @State private var currentIndex: Int = 0
    @State private var scale: CGFloat = 1.0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            TabView(selection: $currentIndex) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, image in
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .scaleEffect(scale)
                        .gesture(
                            MagnificationGesture()
                                .onChanged { value in
                                    scale = value
                                }
                                .onEnded { _ in
                                    withAnimation {
                                        scale = 1.0
                                    }
                                }
                        )
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .automatic))

            // 关闭按钮
            VStack {
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.white)
                            .padding()
                    }
                }
                Spacer()
            }

            // 页码指示
            if images.count > 1 {
                VStack {
                    Spacer()
                    Text("\(currentIndex + 1) / \(images.count)")
                        .font(DesignSystem.Typography.caption1)
                        .foregroundColor(.white)
                        .padding(.bottom, 40)
                }
            }
        }
    }
}

// MARK: - 快捷图片选择
struct QuickImagePicker: View {
    let onSelect: (UIImage) -> Void

    private let quickImages = [
        "emoji1": "😀", "emoji2": "😂", "emoji3": "😍", "emoji4": "🤔",
        "emoji5": "😴", "emoji6": "😭", "emoji7": "🥰", "emoji8": "😘",
        "emoji9": "❤️", "emoji10": "🔥", "emoji11": "✨", "emoji12": "🌸"
    ]

    var body: some View {
        VStack(spacing: 12) {
            // 拖动手柄
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.gray.opacity(0.3))
                .frame(width: 40, height: 4)
                .padding(.top, 8)

            Text("快捷表情")
                .font(DesignSystem.Typography.subheadline)
                .foregroundColor(DesignSystem.Colors.textSecondary)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
                ForEach(Array(quickImages.keys), id: \.self) { key in
                    Button(action: {
                        // 创建包含emoji的图片
                        if let image = createEmojiImage(quickImages[key] ?? "") {
                            onSelect(image)
                        }
                    }) {
                        Text(quickImages[key] ?? "")
                            .font(.system(size: 32))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                }
            }
            .padding(.horizontal)
        }
        .frame(height: 200)
        .background(DesignSystem.Colors.background)
    }

    private func createEmojiImage(_ emoji: String) -> UIImage? {
        let size = CGSize(width: 100, height: 100)
        let renderer = UIGraphicsImageRenderer(size: size)

        return renderer.image { context in
            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.alignment = .center

            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 60),
                .paragraphStyle: paragraphStyle
            ]

            let text = emoji as NSString
            let textSize = text.size(withAttributes: attributes)
            let textRect = CGRect(
                x: (size.width - textSize.width) / 2,
                y: (size.height - textSize.height) / 2,
                width: textSize.width,
                height: textSize.height
            )

            text.draw(in: textRect, withAttributes: attributes)
        }
    }
}

