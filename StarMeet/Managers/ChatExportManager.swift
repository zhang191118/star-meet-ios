import Foundation
import UIKit

// MARK: - Chat Export Manager
class ChatExportManager {
    static let shared = ChatExportManager()

    private init() {}

    // MARK: - Export Chat History
    func exportChat(
        messages: [Message],
        characterName: String,
        format: ExportFormat,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        switch format {
        case .txt:
            exportAsText(messages: messages, characterName: characterName, completion: completion)
        case .pdf:
            exportAsPDF(messages: messages, characterName: characterName, completion: completion)
        }
    }

    // MARK: - Export as Text
    private func exportAsText(
        messages: [Message],
        characterName: String,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        var content = "与 \(characterName) 的对话\n"
        content += "=" .padding(toLength: 30, withPad: "=", startingAt: 0) + "\n"
        content += "导出时间: \(formatDate(Date()))\n\n"

        for message in messages {
            let role = message.role == "user" ? "我" : characterName
            let time = formatDate(Date(timeIntervalSince1970: TimeInterval(message.created_at)))
            content += "[\(time)] \(role): \(message.content)\n\n"
        }

        // Save to file
        let fileName = "\(characterName)_\(Int(Date().timeIntervalSince1970)).txt"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        do {
            try content.write(to: tempURL, atomically: true, encoding: .utf8)
            completion(.success(tempURL))
        } catch {
            completion(.failure(error))
        }
    }

    // MARK: - Export as PDF
    private func exportAsPDF(
        messages: [Message],
        characterName: String,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        let pageWidth: CGFloat = 595.2 // A4 width in points
        let pageHeight: CGFloat = 841.8 // A4 height in points
        let margin: CGFloat = 50

        let pdfMetaData = [
            kCGPDFContextCreator: "星遇",
            kCGPDFContextAuthor: "StarMeet",
            kCGPDFContextTitle: "与 \(characterName) 的对话"
        ]

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]

        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)

        let data = renderer.pdfData { context in
            context.beginPage()

            var yPosition: CGFloat = margin

            // Title
            let titleAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 18),
                .foregroundColor: UIColor.black
            ]

            let title = "与 \(characterName) 的对话"
            title.draw(at: CGPoint(x: margin, y: yPosition), withAttributes: titleAttributes)
            yPosition += 30

            // Date
            let dateAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12),
                .foregroundColor: UIColor.gray
            ]

            let dateString = "导出时间: \(formatDate(Date()))"
            dateString.draw(at: CGPoint(x: margin, y: yPosition), withAttributes: dateAttributes)
            yPosition += 40

            // Messages
            let messageAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12),
                .foregroundColor: UIColor.darkText
            ]

            let messageFont = UIFont.systemFont(ofSize: 12)

            for message in messages {
                let role = message.role == "user" ? "我" : characterName
                let time = formatDate(Date(timeIntervalSince1970: TimeInterval(message.created_at)))
                let header = "[\(time)] \(role):"

                // Check if we need a new page
                let headerHeight: CGFloat = 20
                let messageHeight = message.content.height(
                    withConstrainedWidth: pageWidth - (margin * 2),
                    font: messageFont
                )

                if yPosition + headerHeight + messageHeight > pageHeight - margin {
                    context.beginPage()
                    yPosition = margin
                }

                // Draw header
                header.draw(at: CGPoint(x: margin, y: yPosition), withAttributes: [
                    .font: UIFont.boldSystemFont(ofSize: 11),
                    .foregroundColor: UIColor.darkGray
                ])
                yPosition += headerHeight

                // Draw message content
                let contentRect = CGRect(
                    x: margin,
                    y: yPosition,
                    width: pageWidth - (margin * 2),
                    height: messageHeight
                )
                message.content.draw(in: contentRect, withAttributes: messageAttributes)
                yPosition += messageHeight + 15
            }
        }

        // Save to file
        let fileName = "\(characterName)_\(Int(Date().timeIntervalSince1970)).pdf"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        do {
            try data.write(to: tempURL)
            completion(.success(tempURL))
        } catch {
            completion(.failure(error))
        }
    }

    // MARK: - Helper
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: date)
    }
}

// MARK: - Export Format
enum ExportFormat: String, CaseIterable {
    case txt = "文本"
    case pdf = "PDF"

    var icon: String {
        switch self {
        case .txt: return "doc.text"
        case .pdf: return "doc.richtext"
        }
    }
}

// MARK: - String Extension
extension String {
    func height(withConstrainedWidth width: CGFloat, font: UIFont) -> CGFloat {
        let constraintRect = CGSize(width: width, height: .greatestFiniteMagnitude)
        let boundingBox = self.boundingRect(
            with: constraintRect,
            options: .usesLineFragmentOrigin,
            attributes: [.font: font],
            context: nil
        )
        return ceil(boundingBox.height)
    }
}
