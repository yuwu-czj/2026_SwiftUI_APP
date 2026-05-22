//
//  PentionTodoView.swift
//  0511 -2
//
//  Created by 陳昱臻 on 2026/5/14.
//

import SwiftUI

// MARK: - 1. 待辦事項資料模型
enum TodoType: String, CaseIterable {
    case daily = "每日待辦"
    case event = "長期待辦" // 對應你原本的事件目標
}

struct PentionTodo: Identifiable {
    let id = UUID()
    var title: String
    var detail: String
    var type: TodoType
    var deadline: Date?
    var isDone: Bool
}

// MARK: - 2. 待辦事項主畫面
struct PentionTodoView: View {
    @State private var selectedType: TodoType = .daily
    @State private var showingAddTodo = false
    
    // 模擬：待辦清單資料庫
    @State private var todos: [PentionTodo] = [
        PentionTodo(title: "背 20 個英文單字", detail: "使用單字卡，並用片語造句一次", type: .daily, deadline: nil, isDone: false),
        PentionTodo(title: "解 3 題微積分", detail: "範圍：連鎖律", type: .daily, deadline: nil, isDone: true),
        PentionTodo(title: "完成自然科月複習", detail: "整理生物與化學錯題", type: .event, deadline: Date().addingTimeInterval(86400 * 3), isDone: false),
        PentionTodo(title: "更新 Pention APP UI", detail: "完成待辦事項頁面排版", type: .event, deadline: Date(), isDone: false)
    ]
    
    // 根據選擇的類型與完成狀態排序
    var filteredTodos: [PentionTodo] {
        todos.filter { $0.type == selectedType }
             .sorted {
                 // 未完成的排在前面
                 if $0.isDone == $1.isDone { return false }
                 return !$0.isDone && $1.isDone
             }
    }
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                Color(.systemGroupedBackground).ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // 1. 頂部：切換 每日/長期 的按鈕
                    typeSwitcher
                    
                    // 2. 待辦事項列表
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            // 進度條與鼓勵語
                            progressHeader
                            
                            if filteredTodos.isEmpty {
                                ContentUnavailableView("全部完成囉！", systemImage: "sparkles", description: Text("目前沒有待辦事項，好好休息一下吧。"))
                                    .padding(.top, 40)
                            } else {
                                ForEach(filteredTodos) { todo in
                                    TodoRow(todo: todo) {
                                        toggleTodo(todo)
                                    }
                                }
                            }
                        }
                        .padding()
                        .padding(.bottom, 80) // 留空間給浮動按鈕
                    }
                }
                
                // 3. 懸浮新增按鈕 (FAB)
                Button {
                    showingAddTodo = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 60, height: 60)
                        .background(Color.mint, in: Circle()) // 使用清爽的薄荷綠
                        .shadow(color: .mint.opacity(0.4), radius: 10, y: 5)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 20)
            }
            .navigationTitle("目標與待辦")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingAddTodo) {
                AddTodoView(todos: $todos, currentType: selectedType)
            }
        }
    }
    
    // MARK: - 子元件：類型切換器
    private var typeSwitcher: some View {
        HStack(spacing: 0) {
            ForEach(TodoType.allCases, id: \.self) { type in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedType = type
                    }
                } label: {
                    VStack(spacing: 8) {
                        Text(type.rawValue)
                            .font(.headline)
                            .foregroundStyle(selectedType == type ? .primary : .secondary)
                        
                        // 底層滑動指示條
                        Rectangle()
                            .fill(selectedType == type ? Color.mint : Color.clear)
                            .frame(height: 3)
                    }
                    .frame(maxWidth: .infinity)
                    .background(Color(.systemBackground))
                }
            }
        }
        .shadow(color: .black.opacity(0.05), radius: 2, y: 2)
    }
    
    // MARK: - 子元件：進度摘要
    private var progressHeader: some View {
        let currentTypeTodos = todos.filter { $0.type == selectedType }
        let completedCount = currentTypeTodos.filter { $0.isDone }.count
        let totalCount = currentTypeTodos.count
        let progress = totalCount > 0 ? Double(completedCount) / Double(totalCount) : 0.0
        
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(progress == 1.0 ? "太棒了！目標達成 🎉" : "繼續保持喔！")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(completedCount) / \(totalCount)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.mint)
            }
            
            // 進度條
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.gray.opacity(0.2))
                        .frame(height: 8)
                    Capsule().fill(Color.mint)
                        .frame(width: geometry.size.width * CGFloat(progress), height: 8)
                        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: progress)
                }
            }
            .frame(height: 8)
        }
        .padding()
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - 邏輯：切換完成狀態
    private func toggleTodo(_ targetTodo: PentionTodo) {
        if let index = todos.firstIndex(where: { $0.id == targetTodo.id }) {
            // 加上彈簧動畫，讓打勾的瞬間有回饋感
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                todos[index].isDone.toggle()
            }
        }
    }
}

// MARK: - 3. 子元件：待辦事項清單列
struct TodoRow: View {
    let todo: PentionTodo
    let onToggle: () -> Void
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // 打勾按鈕
            Button(action: onToggle) {
                Image(systemName: todo.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(todo.isDone ? .mint : .gray.opacity(0.5))
                    // 點擊時的放大縮小特效
                    .scaleEffect(todo.isDone ? 1.1 : 1.0)
            }
            .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 6) {
                Text(todo.title)
                    .font(.headline)
                    .strikethrough(todo.isDone, color: .secondary)
                    .foregroundStyle(todo.isDone ? .secondary : .primary)
                
                if !todo.detail.isEmpty {
                    Text(todo.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                if let deadline = todo.deadline {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar.badge.exclamationmark")
                        Text("期限: \(deadline, format: .dateTime.month().day().hour().minute())")
                    }
                    .font(.caption2)
                    if let deadline = todo.deadline {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar.badge.exclamationmark")
                            Text("期限: \(deadline, format: .dateTime.month().day().hour().minute())")
                        }
                        .font(.caption2)
                        .foregroundStyle(todo.isDone ? Color.gray : Color.orange) // ✨ 這裡修正了
                    }
                }
            }
            Spacer()
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        // 淡淡的陰影增加立體感
        .shadow(color: .black.opacity(0.03), radius: 5, y: 2)
        // 完成時整張卡片稍微透明一點
        .opacity(todo.isDone ? 0.6 : 1.0)
    }
}

// MARK: - 4. 子元件：新增待辦表單
struct AddTodoView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var todos: [PentionTodo]
    var currentType: TodoType
    
    @State private var title = ""
    @State private var detail = ""
    @State private var type: TodoType = .daily
    @State private var hasDeadline = false
    @State private var deadline = Date()
    
    var body: some View {
        NavigationStack {
            Form {
                Section("目標內容") {
                    TextField("輸入標題", text: $title)
                    TextField("補充細節 (選填)", text: $detail)
                }
                
                Section("屬性") {
                    Picker("類型", selection: $type) {
                        ForEach(TodoType.allCases, id: \.self) { t in
                            Text(t.rawValue).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    if type == .event {
                        Toggle("設定期限", isOn: $hasDeadline)
                        if hasDeadline {
                            DatePicker("選擇日期與時間", selection: $deadline, displayedComponents: [.date, .hourAndMinute])
                        }
                    }
                }
            }
            .navigationTitle("新增待辦")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                type = currentType // 預設選擇當下停留的頁籤
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("新增") {
                        let newTodo = PentionTodo(
                            title: title,
                            detail: detail,
                            type: type,
                            deadline: (type == .event && hasDeadline) ? deadline : nil,
                            isDone: false
                        )
                        todos.insert(newTodo, at: 0)
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }
}

#Preview {
    PentionTodoView()
}
