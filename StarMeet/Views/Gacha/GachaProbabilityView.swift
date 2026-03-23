import SwiftUI

struct GachaProbabilityView: View {
    @Environment(\.dismiss) private var dismiss

    let pool: GachaPool?

    private var probabilities: [(star: String, rate: Double, color: Color)] {
        let ssrRate = pool?.ssr_rate ?? 0.01
        let srRate = pool?.sr_rate ?? 0.04
        let rRate = pool?.r_rate ?? 0.15
        let totalConfiguredRate = ssrRate + srRate + rRate
        let nRate = max(0, 1 - totalConfiguredRate)

        return [
            ("SSR", ssrRate * 100, Color(hex: "FFD700")),
            ("SR", srRate * 100, Color(hex: "C0C0C0")),
            ("R", rRate * 100, Color(hex: "CD7F32")),
            ("N", nRate * 100, Color(hex: "808080")),
        ]
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                DesignSystem.Colors.night
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // 标题
                        VStack(spacing: 8) {
                            Image(systemName: "chart.bar.doc.horizontal")
                                .font(.system(size: 50))
                                .foregroundColor(DesignSystem.Colors.primary)
                            
                            Text("抽卡概率公示")
                                .font(.title2.bold())
                                .foregroundColor(.white)
                            
                            Text(pool?.name ?? "当前卡池")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.6))
                        }
                        .padding(.top, 20)
                        
                        // 概率卡片
                        VStack(spacing: 16) {
                            ForEach(probabilities, id: \.star) { item in
                                probabilityCard(star: item.star, rate: item.rate, color: item.color)
                            }
                        }
                        .padding(.horizontal)
                        
                        // 说明
                        VStack(alignment: .leading, spacing: 12) {
                            Text("概率说明")
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(probabilities, id: \.star) { item in
                                    probabilityNote(icon: "star.fill", text: "\(item.star) 角色：概率 \(String(format: "%.2f%%", item.rate))")
                                }
                            }
                        }
                        .padding()
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(16)
                        .padding(.horizontal)
                        
                        // 保底说明
                        VStack(alignment: .leading, spacing: 12) {
                            Text("保底机制")
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            Text("每\(pool?.n_guarantee ?? 80)抽必出SSR角色\n保底不继承至下期卡池")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.7))
                        }
                        .padding()
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(16)
                        .padding(.horizontal)
                        
                        Spacer(minLength: 40)
                    }
                }
            }
            .navigationTitle("概率公示")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func probabilityCard(star: String, rate: Double, color: Color) -> some View {
        HStack {
            // 星级标签
            Text(star)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(color)
                .frame(width: 50)
            
            // 进度条
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.1))
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color.opacity(0.3))
                        .frame(width: geometry.size.width * (rate / 100))
                }
            }
            .frame(height: 20)
            
            // 概率文字
            Text(String(format: "%.1f%%", rate))
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 60, alignment: .trailing)
        }
        .padding()
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }
    
    private func probabilityNote(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(DesignSystem.Colors.primary)
                .frame(width: 20)
            Text(text)
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.7))
        }
    }
}
