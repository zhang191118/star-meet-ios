import SwiftUI
import UIKit

struct GiftItem: Identifiable {
    let id: String
    let name: String
    let price: Int64
    let currencyType: String
    let icon: String
    let effectType: String
    
    var currency: CurrencyType {
        CurrencyType(rawValue: currencyType) ?? .star
    }
}

struct GiftPanelView: View {
    @Binding var isPresented: Bool
    let onGiftSelected: (GiftItem) -> Void
    @State private var selectedGift: GiftItem?
    
    private let gifts: [GiftItem] = [
        GiftItem(id: "1", name: "小心心", price: 1, currencyType: "star", icon: "heart.fill", effectType: "floatingHeart"),
        GiftItem(id: "2", name: "玫瑰花", price: 9, currencyType: "star", icon: "rose.fill", effectType: "roseRain"),
        GiftItem(id: "3", name: "钻戒", price: 99, currencyType: "moon", icon: "sparkles", effectType: "sparkle"),
        GiftItem(id: "4", name: "跑车", price: 199, currencyType: "moon", icon: "car.fill", effectType: "carFleet"),
        GiftItem(id: "5", name: "城堡", price: 520, currencyType: "moon", icon: "building.2.fill", effectType: "castle"),
        GiftItem(id: "6", name: "火箭", price: 1314, currencyType: "sun", icon: "rocket.fill", effectType: "rocket"),
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("送礼物")
                    .font(.headline)
                    .foregroundColor(.white)
                
                Spacer()
                
                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .padding()
            
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    ForEach(gifts) { gift in
                        giftCell(gift)
                    }
                }
                .padding()
            }
            
            if let selected = selectedGift {
                Button(action: {
                    onGiftSelected(selected)
                    isPresented = false
                }) {
                    HStack {
                        Image(systemName: selected.currency.icon)
                        Text("赠送 \(selected.name)")
                        Text("(\(selected.price) \(selected.currency.displayName))")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.pink)
                    .cornerRadius(12)
                }
                .padding()
            }
        }
        .frame(height: 400)
        .background(Color(red: 0.12, green: 0.11, blue: 0.29))
    }
    
    private func giftCell(_ gift: GiftItem) -> some View {
        Button(action: { selectedGift = gift }) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(selectedGift?.id == gift.id ? Color.pink : Color.white.opacity(0.1))
                        .frame(width: 60, height: 60)
                    
                    Image(systemName: gift.icon)
                        .font(.system(size: 28))
                        .foregroundColor(.white)
                }
                
                Text(gift.name)
                    .font(.caption)
                    .foregroundColor(.white)
                
                Text("\(gift.price)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(gift.currency.color)
            }
        }
    }
}

struct GiftAnimationView: View {
    let gift: GiftItem
    @Binding var isPresented: Bool
    @State private var animationProgress: CGFloat = 0
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .onTapGesture {
                    isPresented = false
                }
            
            effectView
            
            VStack {
                Spacer()
                
                Text("送给 \(gift.name)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding()
                    .background(Capsule().fill(.ultraThinMaterial))
                    .padding(.bottom, 100)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                isPresented = false
            }
        }
    }
    
    @ViewBuilder
    private var effectView: some View {
        switch gift.effectType {
        case "floatingHeart": floatingHeartEffect
        case "roseRain": roseRainEffect
        case "sparkle": sparkleEffect
        case "carFleet": carFleetEffect
        case "castle": castleEffect
        case "rocket": rocketEffect
        default: EmptyView()
        }
    }
    
    private var floatingHeartEffect: some View {
        ZStack {
            ForEach(0..<20, id: \.self) { index in
                Image(systemName: "heart.fill")
                    .font(.system(size: CGFloat.random(in: 20...40)))
                    .foregroundColor(.pink.opacity(Double.random(in: 0.5...1)))
                    .position(
                        x: CGFloat.random(in: 0...UIScreen.main.bounds.width),
                        y: -50 + animationProgress * UIScreen.main.bounds.height
                    )
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 3)) {
                animationProgress = 1.2
            }
        }
    }
    
    private var roseRainEffect: some View {
        ZStack {
            ForEach(0..<30, id: \.self) { index in
                Image(systemName: "rose.fill")
                    .font(.system(size: CGFloat.random(in: 15...30)))
                    .foregroundColor(.red.opacity(Double.random(in: 0.6...1)))
                    .rotationEffect(.degrees(Double.random(in: -30...30)))
                    .position(
                        x: CGFloat.random(in: 0...UIScreen.main.bounds.width),
                        y: -50 + animationProgress * UIScreen.main.bounds.height
                    )
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 3)) {
                animationProgress = 1.2
            }
        }
    }
    
    private var sparkleEffect: some View {
        ZStack {
            ForEach(0..<50, id: \.self) { index in
                Circle()
                    .fill(Color.yellow)
                    .frame(width: CGFloat.random(in: 5...15), height: CGFloat.random(in: 5...15))
                    .position(
                        x: CGFloat.random(in: 0...UIScreen.main.bounds.width),
                        y: CGFloat.random(in: 0...UIScreen.main.bounds.height)
                    )
                    .opacity(animationProgress)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5)) {
                animationProgress = 1
            }
        }
    }
    
    private var carFleetEffect: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { index in
                Image(systemName: "car.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.red)
                    .offset(x: -200 + animationProgress * (UIScreen.main.bounds.width + 400))
                    .offset(y: CGFloat(index) * 50 - 100)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2)) {
                animationProgress = 1
            }
        }
    }
    
    private var castleEffect: some View {
        VStack {
            Image(systemName: "building.2.fill")
                .font(.system(size: 100))
                .foregroundColor(.yellow)
                .scaleEffect(animationProgress)
            
            Text("城堡")
                .font(.largeTitle)
                .foregroundColor(.yellow)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                animationProgress = 1
            }
        }
    }
    
    private var rocketEffect: some View {
        ZStack {
            Image(systemName: "rocket.fill")
                .font(.system(size: 80))
                .foregroundColor(.orange)
                .offset(y: -200 + animationProgress * 200)
            
            ForEach(0..<20, id: \.self) { index in
                Circle()
                    .fill(.orange)
                    .frame(width: 10, height: 10)
                    .offset(y: -250 + animationProgress * 150 + CGFloat(index) * 10)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2)) {
                animationProgress = 1
            }
        }
    }
}
