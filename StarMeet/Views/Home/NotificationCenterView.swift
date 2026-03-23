import SwiftUI

struct NotificationCenterView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("今天")) {
                    NotificationRow(title: "系统通知", content: "您的会员已到期，请及时续费", time: "10:30", icon: "bell.fill", iconColor: .orange)
                    NotificationRow(title: "角色更新", content: "你关注的角色「季夏」更新了背景故事", time: "09:15", icon: "person.badge.plus", iconColor: .blue)
                }
                
                Section(header: Text("昨天")) {
                    NotificationRow(title: "亲密度提升", content: "与「知知」的亲密度达到了 50", time: "昨天 22:10", icon: "heart.fill", iconColor: .pink)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("通知中心")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct NotificationRow: View {
    let title: String
    let content: String
    let time: String
    let icon: String
    let iconColor: Color
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(iconColor)
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(.headline)
                    Spacer()
                    Text(time)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Text(content)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
    }
}
