import SwiftUI

struct PentionHomeView: View {
    @State private var isShowingAccount = false
    
    let newsList = [
        NewsItem(title: "小圖生物躲貓貓上線啦！", description: "現在離開 APP 再回來，生物會有特殊反應喔！", date: "今天", isFeature: true),
        NewsItem(title: "系統維護通知", description: "預計於本週五凌晨 2:00 進行伺服器升級。", date: "昨天", isFeature: false)
    ]
    
    let notifications = [
        NotificationItem(sender: "班群", content: "Mina 上傳了新的「自然科」筆記", time: "10 分鐘前", icon: "books.vertical.fill"),
        NotificationItem(sender: "行事曆", content: "群組待辦：下午 3 點圖書館討論", time: "1 小時前", icon: "calendar.badge.exclamationmark")
    ]
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            // 底層：主要滑動內容
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // 1. 最新消息
                    VStack(alignment: .leading, spacing: 12) {
                        Text("最新消息").font(.title2.weight(.bold)).padding(.horizontal)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                ForEach(newsList) { news in NewsCard(news: news) }
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding(.top, 10)
                    
                    // 2. 近期通知
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("近期通知").font(.title2.weight(.bold))
                            Spacer()
                            NavigationLink(destination: NotificationDetailView()) {
                                Text("查看全部").font(.subheadline).foregroundStyle(.blue)
                            }
                        }
                        .padding(.horizontal)
                        
                        VStack(spacing: 12) {
                            ForEach(notifications) { notification in
                                NavigationLink(destination: NotificationDetailView()) {
                                    NotificationRow(notification: notification)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    Spacer(minLength: 120)
                }
            }
            .background(Color(.systemGroupedBackground))
            
            // 🌟 上層：小圖生物模組
            // 請確認你專案中已經有 CreatureFloatingWidget 的定義
            CreatureFloatingWidget()
                .padding(.trailing, 16)
                .padding(.bottom, 24)
        }
        .navigationTitle("Pention")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { isShowingAccount = true } label: {
                    Image(systemName: "person.crop.circle").font(.title3).foregroundStyle(.primary)
                }
            }
        }
        .sheet(isPresented: $isShowingAccount) {
            PentionAccountSheet()
        }
    }
}

// MARK: - 資料模型
struct NewsItem: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let date: String
    let isFeature: Bool
}

struct NotificationItem: Identifiable {
    let id = UUID()
    let sender: String
    let content: String
    let time: String
    let icon: String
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
                Text(news.date).font(.caption).foregroundStyle(.secondary)
            }
            Text(news.title).font(.headline).lineLimit(1)
            Text(news.description).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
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
                .overlay(Image(systemName: notification.icon).foregroundStyle(.blue))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(notification.sender).font(.subheadline.weight(.bold))
                Text(notification.content).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            Text(notification.time).font(.caption2).foregroundStyle(.tertiary)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - 個人帳號彈出視窗
struct PentionAccountSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("帳號設定") {
                    Text("顯示名稱: 使用者")
                    Text("Email: user@example.com")
                }
                
                Section {
                    Button("登出", role: .destructive) {
                        // 在此處加入你的登出邏輯
                        dismiss()
                    }
                }
            }
            .navigationTitle("個人帳號")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}

struct NotificationDetailView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        // 這裡不需要 ZStack 整個包住，直接用 NavigationStack 內的視圖即可
        List {
            Text("這是通知的詳細內容...")
        }
        .navigationTitle("詳細資訊")
        .navigationBarTitleDisplayMode(.inline)
        // 🌟 這裡加入右下角返回按鈕
        .overlay(alignment: .bottomTrailing) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title2.weight(.bold))
                    .padding()
                    .background(Circle().fill(Color.mint).shadow(radius: 5))
                    .foregroundStyle(.white)
            }
            .padding(20)
        }
    }
}

#Preview {
    PentionHomeView()
        .environmentObject(PentionAuthStore.previewSignedIn)
}
