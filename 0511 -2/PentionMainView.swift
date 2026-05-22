//
//  PentionMainView.swift
//  0511 -2
//
//  Created by 陳昱臻 on 2026/5/14.
//

import SwiftUI

struct PentionMainView: View {
    @State private var selectedTab = 0
    @State private var isMenuExpanded = true // 控制導航列縮放
    
    // 計算屬性：用來判斷當前底部導航列要亮起哪一個 icon
    private var activeTabIndex: Int {
        if selectedTab == -1 { return 4 }
        if selectedTab == 5 { return 0 }
        return selectedTab
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // 1. 內容區域：使用 TabView 進行頁面切換
            TabView(selection: $selectedTab) {
                // --- 假的最尾頁（讓首頁繼續往左滑時顯示） ---
                PentionMessageView()
                    .tag(-1)
                
                // --- 真實頁面區段 (0~4) ---
                PentionHomeView()
                    .tag(0)
                PentionCalendarView()
                    .tag(1)
                PentionNoteView()
                    .tag(2)
                PentionTodoView()
                    .tag(3)
                PentionMessageView()
                    .tag(4)
                
                // --- 假的最首頁（讓訊息繼續往右滑時顯示） ---
                PentionHomeView()
                    .tag(5)
            }
            .tabViewStyle(.page(indexDisplayMode: .never)) // 隱藏系統預設標籤列
            .padding(.bottom, isMenuExpanded ? 80 : 0) // 依狀態動態調整留白
            // 🌟 修正：使用 iOS 17 的新版 onChange 寫法
            .onChange(of: selectedTab) { oldValue, newValue in
                if newValue == -1 {
                    // 滑到假訊息頁，延遲一點點時間後切回真訊息頁
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        selectedTab = 4
                    }
                } else if newValue == 5 {
                    // 滑到假首頁，延遲一點點時間後切回真首頁
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        selectedTab = 0
                    }
                }
            }
            
            // 2. 自定義的可伸縮控制列
            VStack(spacing: 0) {
                if isMenuExpanded {
                    HStack(spacing: 0) {
                        tabButton(index: 0, icon: "house.fill", title: "首頁")
                        tabButton(index: 1, icon: "calendar", title: "行事曆")
                        tabButton(index: 2, icon: "note.text", title: "筆記")
                        tabButton(index: 3, icon: "target", title: "目標")
                        tabButton(index: 4, icon: "message.fill", title: "訊息")
                    }
                    .padding(.vertical, 12)
                    .background(.ultraThinMaterial)
                }
                
                // 3. 縮放按鈕
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        isMenuExpanded.toggle()
                    }
                } label: {
                    Image(systemName: isMenuExpanded ? "chevron.down" : "chevron.up")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(8)
                        .background(Color.mint.opacity(0.9))
                        .foregroundStyle(.white)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .padding(.horizontal)
            .padding(.bottom, 10)
        }
    }
    
    // 自定義 Tab 按鈕樣式
    private func tabButton(index: Int, icon: String, title: String) -> some View {
        Button {
            selectedTab = index
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                Text(title).font(.caption2)
            }
            .frame(maxWidth: .infinity)
            // 使用 activeTabIndex，讓假頁面過渡期間，對應的選單 icon 仍保持亮起狀態
            .foregroundStyle(activeTabIndex == index ? .mint : .secondary)
        }
    }
}

#Preview {
    PentionMainView()
        .environmentObject(PentionAuthStore.previewSignedIn)
}
