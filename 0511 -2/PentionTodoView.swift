//
//  PentionTodoView.swift
//  0511 -2
//
//  Created by 陳昱臻 on 2026/5/14.
//

import SwiftUI

// MARK: - 列舉
enum TodoGroupType: String, CaseIterable, Identifiable {
    case personal = "個人任務"
    case team = "團體任務"
    case social = "休閒社交"
    var id: String { rawValue }
}

enum TodoCategory: String, CaseIterable, Identifiable {
    case competition = "競賽"
    case club = "社團"
    case certificate = "檢定考"
    case service = "服務"
    case study = "課業"
    case work = "工作"
    case visit = "參訪"
    case meeting = "會議"
    case series = "系列活動"
    case lecture = "聽講"
    case custom = "新增項目"
    var id: String { rawValue }
}

enum Weekday: String, CaseIterable, Identifiable {
    case monday = "一", tuesday = "二", wednesday = "三", thursday = "四",
         friday = "五", saturday = "六", sunday = "日"
    var id: String { rawValue }
}

// MARK: - 資料模型
struct PentionTodo: Identifiable {
    let id = UUID()
    var title: String
    var detail: String
    var groupType: TodoGroupType
    var category: TodoCategory
    var customCategoryName: String = ""
    var createdAt: Date = Date()
    var hasStartDate: Bool = false
    var startDate: Date?
    var dueDate: Date?
    var repeatDays: [Weekday] = []
    var isDone: Bool = false
    var completedAt: Date?
}

// MARK: - 主畫面
struct PentionTodoView: View {
    @State private var selectedType: TodoGroupType = .personal
    @State private var todos: [PentionTodo] = [
        PentionTodo(
            title: "準備檢定考",
            detail: "每天練習英文",
            groupType: .personal,
            category: .certificate,
            dueDate: Date().addingTimeInterval(86400 * 5),
            repeatDays: [.monday, .wednesday, .friday]
        ),
        PentionTodo(
            title: "社團會議",
            detail: "討論活動流程",
            groupType: .team,
            category: .club,
            dueDate: Date().addingTimeInterval(86400 * 2)
        )
    ]
    @State private var historyTodos: [PentionTodo] = []
    @State private var showingAddView = false
    @State private var editingTodo: PentionTodo?
    
    var filteredTodos: [PentionTodo] {
        todos.filter { $0.groupType == selectedType && !$0.isDone }
    }
    
    var groupStats: (total: Int, completed: Int, progress: Double) {
        let active = todos.filter { $0.groupType == selectedType }.count
        let completed = historyTodos.filter { $0.groupType == selectedType }.count
        let total = active + completed
        let progress = total == 0 ? 0 : Double(completed) / Double(total)
        return (total, completed, progress)
    }
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    typeSwitcher
                    ScrollView {
                        VStack(spacing: 16) {
                            progressHeader
                            if filteredTodos.isEmpty {
                                ContentUnavailableView(
                                    "目前沒有任務",
                                    systemImage: "sparkles",
                                    description: Text("可以好好休息一下")
                                )
                                .padding(.top, 50)
                            } else {
                                ForEach(filteredTodos) { todo in
                                    TodoRow(todo: todo) {
                                        completeTodo(todo)
                                    }
                                    .contextMenu { contextMenuFor(todo) }
                                }
                            }
                        }
                        .padding()
                        .padding(.bottom, 100)
                    }
                }
                
                Button {
                    showingAddView = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                        .frame(width: 60, height: 60)
                        .background(Color.mint)
                        .clipShape(Circle())
                        .shadow(radius: 8)
                }
                .padding()
            }
            .navigationTitle("Pention 任務")
            .sheet(isPresented: $showingAddView) {
                AddTodoView(todos: $todos)
            }
            .sheet(item: $editingTodo) { todo in
                EditTodoView(todo: todo, todos: $todos, historyTodos: $historyTodos)
            }
            .toolbar {
                NavigationLink {
                    HistoryView(historyTodos: $historyTodos, allTodos: $todos)
                } label: {
                    Image(systemName: "clock.arrow.circlepath")
                }
            }
        }
    }
    
    // MARK: - 分類切換
    var typeSwitcher: some View {
        HStack(spacing: 0) {
            ForEach(TodoGroupType.allCases) { type in
                Button {
                    withAnimation {
                        selectedType = type
                    }
                } label: {
                    VStack(spacing: 8) {
                        Text(type.rawValue)
                            .font(.headline)
                            .foregroundStyle(selectedType == type ? .primary : .secondary)
                        Rectangle()
                            .fill(selectedType == type ? Color.mint : Color.clear)
                            .frame(height: 3)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .background(Color(.systemBackground))
                }
            }
        }
    }
    
    // MARK: - 進度條
    var progressHeader: some View {
        let stats = groupStats
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("完成進度")
                    .font(.headline)
                Spacer()
                Text("\(stats.completed)/\(stats.total)")
                    .foregroundStyle(.mint)
            }
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.gray.opacity(0.2))
                    Capsule()
                        .fill(Color.mint)
                        .frame(width: geo.size.width * stats.progress)
                }
            }
            .frame(height: 10)
            .contentShape(Rectangle())
            .onTapGesture {
                print("點擊展開 \(selectedType.rawValue) 的完成紀錄")
                // 未來可改成開 sheet 顯示詳細完成紀錄
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - 右鍵選單
    @ViewBuilder
    func contextMenuFor(_ todo: PentionTodo) -> some View {
        Button("編輯") { editingTodo = todo }
        Button("刪除", role: .destructive) { deleteTodo(todo) }
        
        if todo.isDone {
            Button("取消完成") { moveBackToActive(todo) }
        } else {
            Button("標記完成") { completeTodo(todo) }
        }
        
        Menu("移動到") {
            ForEach(TodoGroupType.allCases.filter { $0 != todo.groupType }) { type in
                Button(type.rawValue) { moveTodoToGroup(todo, type) }
            }
        }
    }
    
    // MARK: - 功能
    func completeTodo(_ todo: PentionTodo) {
        if let index = todos.firstIndex(where: { $0.id == todo.id }) {
            var completedTodo = todos[index]
            completedTodo.isDone = true
            completedTodo.completedAt = Date()
            withAnimation(.spring()) {
                historyTodos.insert(completedTodo, at: 0)
                todos.remove(at: index)
            }
        }
    }
    
    func deleteTodo(_ todo: PentionTodo) {
        if let index = todos.firstIndex(where: { $0.id == todo.id }) {
            todos.remove(at: index)
        } else if let index = historyTodos.firstIndex(where: { $0.id == todo.id }) {
            historyTodos.remove(at: index)
        }
    }
    
    func moveBackToActive(_ todo: PentionTodo) {
        if let index = historyTodos.firstIndex(where: { $0.id == todo.id }) {
            var activeTodo = historyTodos[index]
            activeTodo.isDone = false
            activeTodo.completedAt = nil
            withAnimation {
                todos.insert(activeTodo, at: 0)
                historyTodos.remove(at: index)
            }
        }
    }
    
    func moveTodoToGroup(_ todo: PentionTodo, _ newGroup: TodoGroupType) {
        if let index = todos.firstIndex(where: { $0.id == todo.id }) {
            todos[index].groupType = newGroup
        } else if let index = historyTodos.firstIndex(where: { $0.id == todo.id }) {
            historyTodos[index].groupType = newGroup
        }
    }
}

// MARK: - 任務卡片
struct TodoRow: View {
    let todo: PentionTodo
    let onComplete: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Button(action: onComplete) {
                    Image(systemName: todo.isDone ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(.mint)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text(todo.title).font(.headline)
                    if !todo.detail.isEmpty {
                        Text(todo.detail).font(.subheadline).foregroundStyle(.secondary)
                    }
                    HStack {
                        Label(todo.groupType.rawValue, systemImage: "folder")
                        Label(
                            todo.category == .custom ? todo.customCategoryName : todo.category.rawValue,
                            systemImage: "tag"
                        )
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    
                    if let dueDate = todo.dueDate {
                        Label(
                            "截止：\(dueDate.formatted(date: .abbreviated, time: .shortened))",
                            systemImage: "calendar"
                        )
                        .font(.caption)
                        .foregroundStyle(.orange)
                    }
                }
                Spacer()
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
    }
}

// MARK: - 新增任務（保持原樣）
struct AddTodoView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var todos: [PentionTodo]
    
    @State private var title = ""
    @State private var detail = ""
    @State private var groupType: TodoGroupType = .personal
    @State private var category: TodoCategory = .study
    @State private var customCategoryName = ""
    @State private var hasStartDate = false
    @State private var startDate = Date()
    @State private var hasDueDate = true
    @State private var dueDate = Date()
    @State private var selectedDays: [Weekday] = []
    
    var body: some View {
        NavigationStack {
            Form {
                Section("任務") {
                    TextField("標題", text: $title)
                    TextField("詳細內容", text: $detail)
                }
                Section("主分類") {
                    Picker("類型", selection: $groupType) {
                        ForEach(TodoGroupType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section("項目分類") {
                    Picker("分類", selection: $category) {
                        ForEach(TodoCategory.allCases) { cat in
                            Text(cat.rawValue).tag(cat)
                        }
                    }
                    if category == .custom {
                        TextField("輸入自訂分類", text: $customCategoryName)
                    }
                }
                // 其他日期與星期選擇保持原樣...
                Section("開始日期") {
                    Toggle("設定開始日期", isOn: $hasStartDate)
                    if hasStartDate {
                        DatePicker("開始日期", selection: $startDate, displayedComponents: [.date, .hourAndMinute])
                    }
                }
                Section("截止日期") {
                    Toggle("設定截止日期", isOn: $hasDueDate)
                    if hasDueDate {
                        DatePicker("截止日期", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
                    }
                }
                Section("星期循環") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7)) {
                        ForEach(Weekday.allCases) { day in
                            Button {
                                toggleDay(day)
                            } label: {
                                Text(day.rawValue)
                                    .font(.headline)
                                    .frame(width: 38, height: 38)
                                    .background(selectedDays.contains(day) ? Color.mint : Color.gray.opacity(0.2))
                                    .foregroundStyle(selectedDays.contains(day) ? .white : .primary)
                                    .clipShape(Circle())
                            }
                        }
                    }
                }
            }
            .navigationTitle("新增任務")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("新增") {
                        let todo = PentionTodo(
                            title: title,
                            detail: detail,
                            groupType: groupType,
                            category: category,
                            customCategoryName: customCategoryName,
                            hasStartDate: hasStartDate,
                            startDate: hasStartDate ? startDate : nil,
                            dueDate: hasDueDate ? dueDate : nil,
                            repeatDays: selectedDays
                        )
                        todos.insert(todo, at: 0)
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }
    
    func toggleDay(_ day: Weekday) {
        if selectedDays.contains(day) {
            selectedDays.removeAll { $0 == day }
        } else {
            selectedDays.append(day)
        }
    }
}

// MARK: - 編輯任務
struct EditTodoView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var todos: [PentionTodo]
    @Binding var historyTodos: [PentionTodo]
    let originalTodo: PentionTodo
    
    @State private var editedTodo: PentionTodo
    
    init(todo: PentionTodo, todos: Binding<[PentionTodo]>, historyTodos: Binding<[PentionTodo]>) {
        self.originalTodo = todo
        self._todos = todos
        self._historyTodos = historyTodos
        self._editedTodo = State(initialValue: todo)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                // 可複製 AddTodoView 的表單內容...
                Section("任務") {
                    TextField("標題", text: $editedTodo.title)
                    TextField("詳細內容", text: $editedTodo.detail)
                }
                // ...（其餘表單可依需求補齊）
            }
            .navigationTitle("編輯任務")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        if let index = todos.firstIndex(where: { $0.id == originalTodo.id }) {
                            todos[index] = editedTodo
                        } else if let index = historyTodos.firstIndex(where: { $0.id == originalTodo.id }) {
                            historyTodos[index] = editedTodo
                        }
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 歷史紀錄
struct HistoryView: View {
    @Binding var historyTodos: [PentionTodo]
    @Binding var allTodos: [PentionTodo]
    
    var body: some View {
        List {
            Section {
                let completed = historyTodos.count
                let total = allTodos.count + completed
                Text("總完成率：\(completed)/\(total) (\(total == 0 ? 0 : Int(Double(completed)/Double(total) * 100))%)")
                    .font(.headline)
            }
            
            ForEach(TodoCategory.allCases) { category in
                let count = historyTodos.filter { $0.category == category }.count
                if count > 0 {
                    DisclosureGroup("\(category.rawValue) (\(count) 個)") {
                        ForEach(historyTodos.filter { $0.category == category }) { todo in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(todo.title)
                                    Text(todo.groupType.rawValue).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("取消完成", role: .destructive) {
                                    moveBack(todo)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("歷史紀錄")
    }
    
    func moveBack(_ todo: PentionTodo) {
        if let index = historyTodos.firstIndex(where: { $0.id == todo.id }) {
            var active = historyTodos[index]
            active.isDone = false
            active.completedAt = nil
            allTodos.insert(active, at: 0)
            historyTodos.remove(at: index)
        }
    }
}

// MARK: - Preview
#Preview {
    PentionTodoView()
}
