//
//  PentionCalendarView.swift
//  0511 -2
//
//  Created by 陳昱臻 on 2026/5/14.
//

import SwiftUI

// MARK: - 1. 行事曆資料模型
enum EventPriority: String {
    case urgent = "緊急"
    case important = "重要"
    case normal = "普通"
    
    var color: Color {
        switch self {
        case .urgent: return .red
        case .important: return .yellow
        case .normal: return .blue
        }
    }
}

struct PentionEvent: Identifiable {
    let id = UUID()
    var title: String
    var startTime: Date
    var endTime: Date
    var priority: EventPriority
    var isGroup: Bool // true 代表群組行程，false 代表個人行程
    var groupName: String? // 如果是群組行程，顯示群組名稱
}

// MARK: - 2. 行事曆主畫面
struct PentionCalendarView: View {
    // 狀態控制
    @State private var selectedDate = Date()
    @State private var showPersonal = true
    @State private var showGroup = true
    
    // 模擬資料 (幫你先寫好測試用的假行程)
    @State private var events: [PentionEvent] = [
        PentionEvent(title: "準備微積分期中考", startTime: Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: Date())!, endTime: Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date())!, priority: .important, isGroup: false),
        PentionEvent(title: "專題小組討論", startTime: Calendar.current.date(bySettingHour: 14, minute: 30, second: 0, of: Date())!, endTime: Calendar.current.date(bySettingHour: 16, minute: 0, second: 0, of: Date())!, priority: .urgent, isGroup: true, groupName: "專題群組"),
        PentionEvent(title: "去圖書館還書", startTime: Calendar.current.date(bySettingHour: 16, minute: 30, second: 0, of: Date())!, endTime: Calendar.current.date(bySettingHour: 17, minute: 0, second: 0, of: Date())!, priority: .normal, isGroup: false)
    ]
    
    // 過濾後的行程列表
    var filteredEvents: [PentionEvent] {
        events.filter { event in
            if event.isGroup {
                return showGroup
            } else {
                return showPersonal
            }
        }.sorted { $0.startTime < $1.startTime }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()
                
                VStack(spacing: 0) {
                    
                    // 頂部：個人與群組過濾開關
                    HStack(spacing: 16) {
                        FilterToggle(title: "個人待辦", isOn: $showPersonal, color: .mint)
                        FilterToggle(title: "群組待辦", isOn: $showGroup, color: .indigo)
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    
                    // 簡易橫向日期選擇器 (視覺裝飾用，未來可替換成完整月曆)
                    WeekStripView(selectedDate: $selectedDate)
                        .background(Color(.systemBackground))
                        .padding(.bottom, 8)
                    
                    // 底部：行程列表與聊天室預覽
                    ScrollView {
                        VStack(spacing: 16) {
                            if filteredEvents.isEmpty {
                                ContentUnavailableView("今天沒有行程", systemImage: "calendar.badge.moon", description: Text("享受空閒時間，或是點擊右上角新增待辦事項！"))
                                    .padding(.top, 40)
                            } else {
                                ForEach(filteredEvents) { event in
                                    EventCard(event: event)
                                }
                            }
                            
                            // 預留：你提到的「點擊日期顯示當日訊息在下方」功能區塊
                            Divider().padding(.vertical)
                            
                            VStack(alignment: .leading) {
                                Text("💬 5/14 群組訊息摘要")
                                    .font(.headline)
                                    .foregroundStyle(.secondary)
                                
                                // 未來這裡可以放你的群組聊天室組件
                                Text("點擊進入群組聊天室查看全部內容...")
                                    .font(.subheadline)
                                    .foregroundStyle(.blue)
                                    .padding()
                                    .frame(maxWidth: .infinity)
                                    .background(Color.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("行事曆")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { /* 新增行程邏輯 */ }) {
                        Image(systemName: "plus")
                            .font(.headline)
                    }
                }
            }
        }
    }
}

// MARK: - 3. 子元件：過濾開關按鈕
struct FilterToggle: View {
    let title: String
    @Binding var isOn: Bool
    let color: Color
    
    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                isOn.toggle()
            }
        } label: {
            HStack {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(isOn ? .white : color)
            .padding(.vertical, 8)
            .padding(.horizontal, 16)
            .background(isOn ? color : color.opacity(0.1), in: Capsule())
        }
    }
}

// MARK: - 4. 子元件：行程卡片設計
struct EventCard: View {
    let event: PentionEvent
    
    var body: some View {
        HStack(spacing: 16) {
            // 左側時間軸
            VStack {
                Text(event.startTime, format: .dateTime.hour().minute())
                    .font(.subheadline.weight(.bold))
                Text(event.endTime, format: .dateTime.hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 50)
            
            // 右側卡片內容
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    // 輕重緩急標籤
                    Text(event.priority.rawValue)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(event.priority.color)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(event.priority.color.opacity(0.15), in: RoundedRectangle(cornerRadius: 4))
                    
                    Spacer()
                    
                    // 個人/群組標示
                    if event.isGroup, let groupName = event.groupName {
                        Label(groupName, systemImage: "person.2.fill")
                            .font(.caption2)
                            .foregroundStyle(.indigo)
                    } else {
                        Label("個人", systemImage: "person.fill")
                            .font(.caption2)
                            .foregroundStyle(.mint)
                    }
                }
                
                Text(event.title)
                    .font(.headline)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            // 左側加上優先級顏色的飾條
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(event.priority.color.opacity(0.3), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
        }
    }
}

// MARK: - 5. 子元件：簡易橫向日期條
struct WeekStripView: View {
    @Binding var selectedDate: Date
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                // 這裡簡化生成最近 7 天的日期
                ForEach(0..<7) { offset in
                    let date = Calendar.current.date(byAdding: .day, value: offset - 3, to: Date())!
                    let isSelected = Calendar.current.isDate(date, inSameDayAs: selectedDate)
                    
                    VStack(spacing: 8) {
                        Text(date, format: .dateTime.weekday())
                            .font(.caption)
                            .foregroundStyle(isSelected ? .white : .secondary)
                        Text(date, format: .dateTime.day())
                            .font(.headline)
                            .foregroundStyle(isSelected ? .white : .primary)
                    }
                    .padding(.vertical, 10)
                    .frame(width: 50)
                    .background(isSelected ? Color.blue : Color.clear, in: RoundedRectangle(cornerRadius: 12))
                    .onTapGesture {
                        withAnimation { selectedDate = date }
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
    }
}

#Preview {
    PentionCalendarView()
}
