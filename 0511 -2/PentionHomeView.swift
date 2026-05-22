//
//  PentionHomeView.swift
//  0511 -2
//
//  Created by 陳昱臻 on 2026/5/14.
//

import SwiftUI

// MARK: - 模擬資料模型
struct NewsItem: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let date: String
    let isFeature: Bool // 用來區分是「新功能公告」還是「一般消息」
}

struct NotificationItem: Identifiable {
    let id = UUID()
    let sender: String
    let content: String
    let time: String
    let icon: String
}

// MARK: - 主畫面視圖
struct PentionHomeView: View {
    @State private var isShowingAccount = false

    // 模擬最新消息資料
    let newsList = [
        NewsItem(title: "小圖生物躲貓貓上線啦！", description: "現在離開 APP 再回來，生物會有特殊反應喔！快去尋找牠們吧。", date: "今天", isFeature: true),
        NewsItem(title: "系統維護通知", description: "預計於本週五凌晨 2:00 進行伺服器升級。", date: "昨天", isFeature: false)
    ]
    
    // 模擬通知資料
    let notifications = [
        NotificationItem(sender: "班群", content: "Mina 上傳了新的「自然科」筆記", time: "10 分鐘前", icon: "books.vertical.fill"),
        NotificationItem(sender: "行事曆", content: "群組待辦：下午 3 點圖書館討論", time: "1 小時前", icon: "calendar.badge.exclamationmark")
    ]
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                // 底層：主要滑動內容
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        
                        // 1. 最新消息區塊 (Carousel / 橫向滑動卡片)
                        VStack(alignment: .leading, spacing: 12) {
                            Text("最新消息")
                                .font(.title2.weight(.bold))
                                .padding(.horizontal)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 16) {
                                    ForEach(newsList) { news in
                                        NewsCard(news: news)
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                        .padding(.top, 10)
                        
                        // 2. 訊息與通知區塊
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("近期通知")
                                    .font(.title2.weight(.bold))
                                Spacer()
                                Button("查看全部") {
                                    // 導向通知列表
                                }
                                .font(.subheadline)
                                .foregroundStyle(.blue)
                            }
                            .padding(.horizontal)
                            
                            VStack(spacing: 12) {
                                ForEach(notifications) { notification in
                                    NotificationRow(notification: notification)
                                }
                            }
                            .padding(.horizontal)
                        }
                        
                        // 底部留白，避免被小生物擋住內容
                        Spacer(minLength: 120)
                    }
                }
                .background(Color(.systemGroupedBackground))
                
                // 上層：常駐的小圖生物 (直接呼叫我們上一步做的模組)
                // 注意：確保你的專案裡有剛剛的 CreatureFloatingWidget 程式碼
                CreatureFloatingWidget()
                    .padding(.trailing, 16)
                    .padding(.bottom, 24)
            }
            .navigationTitle("Pention")
            .toolbar {
                // 右上角設定/個人檔案入口
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingAccount = true
                    } label: {
                        Image(systemName: "person.crop.circle")
                            .font(.title3)
                            .foregroundStyle(.primary)
                    }
                }
            }
            .sheet(isPresented: $isShowingAccount) {
                PentionAccountSheet()
            }
        }
    }
}

// MARK: - 子元件：最新消息卡片
struct NewsCard: View {
    let news: NewsItem
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(news.isFeature ? "✨ 新功能" : "📢 系統")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(news.isFeature ? Color.mint.opacity(0.2) : Color.gray.opacity(0.2))
                    .foregroundStyle(news.isFeature ? .teal : .primary)
                    .clipShape(Capsule())
                
                Spacer()
                
                Text(news.date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Text(news.title)
                .font(.headline)
                .lineLimit(1)
            
            Text(news.description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .padding()
        .frame(width: 280, height: 130, alignment: .topLeading)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 8, y: 4)
    }
}

// MARK: - 子元件：通知橫列
struct NotificationRow: View {
    let notification: NotificationItem
    
    var body: some View {
        HStack(spacing: 16) {
            Circle()
                .fill(Color.blue.opacity(0.1))
                .frame(width: 48, height: 48)
                .overlay(
                    Image(systemName: notification.icon)
                        .foregroundStyle(.blue)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(notification.sender)
                    .font(.subheadline.weight(.bold))
                Text(notification.content)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            Text(notification.time)
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct PentionAccountSheet: View {
    @EnvironmentObject private var auth: PentionAuthStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("帳號資訊") {
                    LabeledContent("顯示名稱", value: auth.currentProfile?.displayName ?? "未設定")
                    LabeledContent("Pention ID", value: auth.currentProfile?.userID ?? "未設定")
                }
                
                Section {
                    Button("登出", role: .destructive) {
                        auth.signOut()
                        dismiss()
                    }
                }
            }
            .navigationTitle("個人帳號")
            .toolbar {
                Button("完成") { dismiss() }
            }
        }
    }
}

#Preview {
    PentionHomeView()
        .environmentObject(PentionAuthStore.previewSignedIn)
}
