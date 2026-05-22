//
//  CreatureModule.swift.swift
//  0511 -2
//
//  Created by 陳昱臻 on 2026/5/14.
//

import SwiftUI
import Combine

// MARK: - 1. 生物資料模型 (Model)
struct PentionCreature {
    var name: String
    var baseColor: Color
    var accentColor: Color
    var mood: Mood
    
    // 定義生物的心情與對應表情
    enum Mood {
        case normal, happy, surprised, hiding
        
        var emoji: String {
            switch self {
            case .normal: return "✨"
            case .happy: return "🥰"
            case .surprised: return "😲"
            case .hiding: return "🫣"
            }
        }
    }
}

// MARK: - 2. 生物互動邏輯控制 (ViewModel)
class CreatureManager: ObservableObject {
    @Published var creature: PentionCreature
    @Published var currentMessage: String = "我會幫你留意最新消息喔！"
    @Published var isInteracting: Bool = false
    
    // 模擬：你要輪播的群組或個人感受訊息
    private var newsFeed: [String] = [
        "今天天氣真不錯！🌞",
        "Mina 剛在「班群」傳了新筆記喔！📝",
        "距離下一個待辦事項還有 30 分鐘 ⏱️",
        "辛苦了，喝口水休息一下吧 ☕️"
    ]
    private var feedIndex = 0
    private var timer: Timer?
    
    init() {
        // 預設一隻生物
        self.creature = PentionCreature(name: "筆記芽", baseColor: .mint, accentColor: .teal, mood: .normal)
        startCarousel()
    }
    
    // 啟動輪播機制 (你提到1分鐘，這裡為了測試先設定為 5 秒)
    func startCarousel() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            guard let self = self, !self.isInteracting else { return }
            self.feedIndex = (self.feedIndex + 1) % self.newsFeed.count
            
            withAnimation(.easeInOut) {
                self.currentMessage = self.newsFeed[self.feedIndex]
                self.creature.mood = .normal
            }
        }
    }
    
    // 玩家觸碰生物的互動邏輯（躲貓貓/彩蛋）
    func handleTapInteraction() {
        isInteracting = true
        timer?.invalidate() // 暫停輪播
        
        // 觸發互動反應
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            creature.mood = .surprised
            currentMessage = "呀！被你發現了！ \(creature.mood.emoji)"
        }
        
        // 3秒後切換為開心，然後恢復正常輪播
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation {
                self.creature.mood = .happy
                self.currentMessage = "今天也要一起努力喔！ \(self.creature.mood.emoji)"
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                self.isInteracting = false
                self.startCarousel() // 重新啟動輪播
            }
        }
    }
    
    // 隨機生成新生物
    func randomizeCreature() {
        let colors: [Color] = [.mint, .pink, .orange, .cyan, .purple, .yellow]
        let names = ["筆記芽", "單字雲", "公式兔", "星塵菇"]
        
        withAnimation {
            creature.baseColor = colors.randomElement() ?? .mint
            creature.accentColor = colors.randomElement() ?? .teal
            creature.name = names.randomElement() ?? "小圖生物"
            creature.mood = .happy
        }
    }
}

// MARK: - 3. 生物視覺 UI (View)
struct PentionCreatureView: View {
    var creature: PentionCreature
    @State private var isBreathing = false
    
    var body: some View {
        ZStack {
            // 背景光暈
            Circle()
                .fill(creature.baseColor.opacity(0.3))
                .frame(width: 100, height: 100)
                .scaleEffect(isBreathing ? 1.05 : 0.95)
            
            // 生物主體
            Capsule()
                .fill(creature.baseColor)
                .frame(width: 70, height: 80)
                .overlay(
                    Capsule().stroke(Color.white.opacity(0.6), lineWidth: 3)
                )
                .shadow(color: creature.baseColor.opacity(0.5), radius: 10, y: 5)
            
            // 眼睛
            HStack(spacing: 16) {
                Circle().fill(.black).frame(width: 8, height: 8)
                Circle().fill(.black).frame(width: 8, height: 8)
            }
            .offset(y: -10)
            
            // 表情符號 (依心情變化)
            Text(creature.mood.emoji)
                .font(.title3)
                .offset(y: 15)
                .scaleEffect(isBreathing ? 1.1 : 1.0)
            
            // 裝飾配件
            Capsule()
                .fill(creature.accentColor)
                .frame(width: 20, height: 8)
                .offset(x: -25, y: -30)
                .rotationEffect(.degrees(-30))
            Capsule()
                .fill(creature.accentColor)
                .frame(width: 20, height: 8)
                .offset(x: 25, y: -30)
                .rotationEffect(.degrees(30))
        }
        // 呼吸動畫
        .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: isBreathing)
        .onAppear { isBreathing = true }
    }
}

// MARK: - 4. 浮動對話框模組 (整合對話與生物)
struct CreatureFloatingWidget: View {
    @StateObject private var manager = CreatureManager()
    
    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            
            // 對話泡泡
            Text(manager.currentMessage)
                .font(.subheadline.weight(.medium))
                .padding(12)
                .frame(maxWidth: 200, alignment: .leading)
                .background(
                    .regularMaterial,
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
                .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
                // 加入一點對話框的彈跳動畫
                .transition(.scale.combined(with: .opacity))
                .id(manager.currentMessage) // 當訊息改變時觸發動畫
            
            // 生物本體
            VStack(spacing: 8) {
                Text(manager.creature.name)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                
                PentionCreatureView(creature: manager.creature)
                    // 點擊觸發互動
                    .onTapGesture {
                        manager.handleTapInteraction()
                    }
            }
        }
        .padding()
    }
}

// MARK: - 測試專用畫面 (Preview)
struct CreatureTestView: View {
    var body: some View {
        ZStack {
            // 模擬 App 背景
            Color(.systemGroupedBackground).ignoresSafeArea()
            
            VStack {
                Spacer()
                
                Text("點擊下方生物試試看互動！")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                
                // 顯示我們的模組
                CreatureFloatingWidget()
            }
        }
    }
}

#Preview {
    CreatureTestView()
}
