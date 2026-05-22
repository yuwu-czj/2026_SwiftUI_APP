//
//  PentionMessageView.swift
//  0511 -2
//
//  Created by 陳昱臻 on 2026/5/14.
//

import SwiftUI

// MARK: - 1. 訊息與群組資料模型
struct PentionChatGroup: Identifiable {
    let id = UUID()
    let name: String
    let icon: String
    let color: Color
}

struct PentionChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let sender: String
    let timestamp: Date
    let isCurrentUser: Bool
}

// MARK: - 2. 訊息主畫面
struct PentionMessageView: View {
    
    @State private var selectedGroup: PentionChatGroup? = nil
    @State private var isCalendarExpanded: Bool = false
    @State private var selectedDate: Date = Date()
    @State private var inputText: String = ""
    
    // 計算屬性：自動過濾出符合選擇日期的訊息
    private var filteredMessages: [PentionChatMessage] {
        messages.filter { msg in
            Calendar.current.isDate(msg.timestamp, inSameDayAs: selectedDate)
        }
    }
    
    // 模擬：使用者的所有群組
    let myGroups = [
        PentionChatGroup(name: "微積分期中救濟會", icon: "function", color: .blue),
        PentionChatGroup(name: "專題開發小組", icon: "laptopcomputer", color: .indigo),
        PentionChatGroup(name: "班群", icon: "person.3.fill", color: .mint)
    ]
    
    // 模擬：假訊息產生器
    @State private var messages: [PentionChatMessage] = [
        PentionChatMessage(text: "大家今天下午要在圖書館討論嗎？", sender: "Mina", timestamp: Date(), isCurrentUser: false),
        PentionChatMessage(text: "好啊，我帶我剛整理的筆記過去！", sender: "我", timestamp: Date(), isCurrentUser: true),
        PentionChatMessage(text: "昨天讀書會內容...", sender: "Mina", timestamp: Date().addingTimeInterval(-86400), isCurrentUser: false)
    ]
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let group = selectedGroup {
                    // 模式二：已選擇群組，顯示「上方行事曆 + 下方訊息」
                    chatDetailMode(for: group)
                } else {
                    // 模式一：還沒選擇群組，顯示「群組列表」
                    groupSelectionMode
                }
            }
            .onAppear { self.selectedDate = Date() }
            .navigationTitle(selectedGroup == nil ? "訊息群組" : "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // 如果在聊天室內，左上角顯示「返回」按鈕
                if selectedGroup != nil {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            withAnimation {
                                selectedGroup = nil
                                isCalendarExpanded = false
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                Text("群組")
                            }
                        }
                    }
                    // 新增：右上角「回到今天」按鈕
                    ToolbarItem(placement: .topBarTrailing) {
                        if !Calendar.current.isDateInToday(selectedDate) {
                            Button {
                                withAnimation { selectedDate = Date() }
                            } label: {
                                Image(systemName: "clock.arrow.circlepath")
                            }
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - 模式一：群組列表
    private var groupSelectionMode: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(myGroups) { group in
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            selectedGroup = group
                        }
                    } label: {
                        HStack(spacing: 16) {
                            Circle()
                                .fill(group.color.opacity(0.15))
                                .frame(width: 56, height: 56)
                                .overlay(
                                    Image(systemName: group.icon)
                                        .font(.title2)
                                        .foregroundStyle(group.color)
                                )
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(group.name)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text("點擊進入聊天室與行事曆...")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.tertiary)
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .background(Color(.systemGroupedBackground))
    }
    
    // MARK: - 模式二：聊天與行事曆複合介面
    @ViewBuilder
    private func chatDetailMode(for group: PentionChatGroup) -> some View {
        ZStack(alignment: .top) {
            Color(.systemGroupedBackground).ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 1. 伸縮式行事曆頂部區塊
                calendarHeader(for: group)
                    .zIndex(1)
                
                // 2. 聊天訊息列表
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            Text(selectedDate, format: .dateTime.month().day().weekday())
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.gray.opacity(0.2), in: Capsule())
                                .padding(.top)
                            
                            if filteredMessages.isEmpty {
                                ContentUnavailableView("該日期無訊息", systemImage: "bubble.left.and.bubble.right", description: Text("這一天沒有任何對話喔！"))
                                    .padding(.top, 50)
                            } else {
                                ForEach(filteredMessages) { msg in
                                    ChatBubble(message: msg).id(msg.id)
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 20)
                    }
                    .onChange(of: filteredMessages.count) { _, _ in
                        if let last = filteredMessages.last {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
                
                // 3. 輸入框區塊
                messageInputBar
            }
        }
    }
    
    // MARK: - 子元件：行事曆標題列
    private func calendarHeader(for group: PentionChatGroup) -> some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    isCalendarExpanded.toggle()
                }
            } label: {
                HStack {
                    Image(systemName: group.icon).foregroundStyle(group.color)
                    Text(group.name).font(.headline).foregroundStyle(.primary)
                    Spacer()
                    HStack(spacing: 4) {
                        Text(selectedDate, format: .dateTime.month().day())
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.blue)
                        Image(systemName: isCalendarExpanded ? "chevron.up" : "calendar")
                            .foregroundStyle(.blue)
                    }
                }
                .padding()
                .background(Color(.systemBackground))
            }
            
            if isCalendarExpanded {
                Divider()
                DatePicker("選擇日期", selection: $selectedDate, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .padding(.horizontal)
                    .background(Color(.systemBackground))
                    .id(isCalendarExpanded) // 防止動畫崩潰
                    .onChange(of: selectedDate) { _, _ in
                        withAnimation { isCalendarExpanded = false }
                    }
            }
            
            Rectangle()
                .fill(Color(.systemGray5))
                .frame(height: 1)
                .shadow(color: .black.opacity(0.1), radius: 3, y: 3)
        }
    }
    
    // MARK: - 子元件：訊息輸入框
    private var messageInputBar: some View {
        HStack(spacing: 12) {
            Button {
                // 上傳附件邏輯
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.gray)
            }
            
            TextField("輸入訊息...", text: $inputText)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color(.systemGray6), in: Capsule())
            
            Button {
                if !inputText.isEmpty {
                    let newMsg = PentionChatMessage(text: inputText, sender: "我", timestamp: selectedDate, isCurrentUser: true)
                    withAnimation {
                        messages.append(newMsg)
                        inputText = ""
                    }
                }
            } label: {
                Image(systemName: "paperplane.fill")
                    .font(.title2)
                    .foregroundStyle(inputText.isEmpty ? .gray : .blue)
            }
            .disabled(inputText.isEmpty)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(Color(.systemBackground))
    }
}

// MARK: - 3. 子元件：訊息對話泡泡
struct ChatBubble: View {
    let message: PentionChatMessage
    
    var body: some View {
        HStack {
            if message.isCurrentUser { Spacer(minLength: 40) }
            
            VStack(alignment: message.isCurrentUser ? .trailing : .leading, spacing: 4) {
                if !message.isCurrentUser {
                    Text(message.sender)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .padding(.leading, 4)
                }
                
                Text(message.text)
                    .font(.subheadline)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(message.isCurrentUser ? Color.blue : Color(.secondarySystemBackground))
                    .foregroundStyle(message.isCurrentUser ? .white : .primary)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                
                Text(message.timestamp, format: .dateTime.hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            
            if !message.isCurrentUser { Spacer(minLength: 40) }
        }
    }
}

#Preview {
    PentionMessageView()
}
