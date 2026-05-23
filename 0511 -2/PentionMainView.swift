import SwiftUI

struct PentionMainView: View {
    @State private var selectedTab = 0
    @State private var isMenuExpanded = true
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // 1. TabView 作為主要內容切換器
            TabView(selection: $selectedTab) {
                // 將每個頁面個別包入 NavigationStack，確保內部的導航連結能正常運作
                NavigationStack { PentionHomeView() }.tag(0)
                NavigationStack { PentionCalendarView() }.tag(1)
                NavigationStack { PentionNoteView() }.tag(2)
                NavigationStack { PentionTodoView() }.tag(3)
                NavigationStack { PentionMessageView() }.tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .padding(.bottom, 80) // 為底部自定義控制列預留空間
            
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
    
    private func tabButton(index: Int, icon: String, title: String) -> some View {
        Button {
            selectedTab = index
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                Text(title).font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(selectedTab == index ? .mint : .secondary)
        }
    }
}

#Preview {
    PentionMainView()
        .environmentObject(PentionAuthStore.previewSignedIn)
}
