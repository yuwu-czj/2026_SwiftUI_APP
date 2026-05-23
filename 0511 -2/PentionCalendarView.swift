//
//  PentionCalendarView.swift
//  0511 -2
//
//  Created by 陳昱臻 on 2026/5/14.
//

import SwiftUI

// MARK: - 0. 滾動追蹤工具
struct ScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = .infinity
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = min(value, nextValue())
    }
}

// MARK: - 1. 資料模型

enum EventImportance: String, CaseIterable {
    case important = "重要"
    case normal = "普通"
    case notImportant = "不重要"
    
    var score: Int {
        switch self {
        case .important: return 1
        case .normal: return 2
        case .notImportant: return 3
        }
    }
    
    var color: Color {
        switch self {
        case .important: return .orange
        case .normal: return .green
        case .notImportant: return .gray
        }
    }
}

enum EventUrgency: String, CaseIterable {
    case urgent = "緊急"
    case normal = "一般"
    case notUrgent = "不緊急"
    
    var score: Int {
        switch self {
        case .urgent: return 1
        case .normal: return 2
        case .notUrgent: return 3
        }
    }
    
    var color: Color {
        switch self {
        case .urgent: return .red
        case .normal: return .yellow
        case .notUrgent: return .blue
        }
    }
}

enum EventStatus: String, CaseIterable {
    case pending = "待辦"
    case completed = "已完成"
    case uncompleted = "未完成"
    case cancelled = "已取消"
}

struct PentionEvent: Identifiable {
    let id = UUID()
    var title: String
    var date: Date
    var startTime: Date?
    var endTime: Date?
    var importance: EventImportance
    var urgency: EventUrgency
    var status: EventStatus = .pending
    var isGroup: Bool
    var groupName: String?
    
    var comprehensiveScore: Int {
        return importance.score + urgency.score - 1
    }
    
    var comprehensiveColor: Color {
        switch comprehensiveScore {
        case 1: return .red
        case 2: return .orange
        case 3: return .yellow
        case 4: return .mint
        case 5: return .green
        default: return .gray
        }
    }
}

struct PentionMessageSummary: Identifiable {
    let id = UUID()
    let groupName: String
    let latestMessage: String
    let time: Date
    let isUnread: Bool
}

enum ContentFilterType: String, CaseIterable {
    case all = "全部"
    case tasks = "任務"
    case messages = "訊息"
}

enum TaskSortMode: String, CaseIterable {
    case time = "依時間"
    case priority = "依重要性"
    case urgency = "依緊急性"
    case comprehensive = "綜合排序"
}

enum TaskTimeFilter: String, CaseIterable {
    case all = "全時段"
    case withTime = "有時間"
    case withoutTime = "無時間"
}

enum AllLayoutMode {
    case horizontal
    case vertical
}

struct CellDisplayItem: Identifiable {
    let id: UUID
    let title: String
    let fgColor: Color
    let bgColor: Color
    var icon: String? = nil
}

// MARK: - 2. 行事曆主畫面
struct PentionCalendarView: View {
    @State private var selectedDate = Date()
    @State private var displayDate = Date()
    @State private var isMonthMode = false
    
    @State private var isCellExpanded: Bool = false
    @State private var isScrolledDown: Bool = false
    
    @State private var contentFilter: ContentFilterType = .tasks
    @State private var taskSortMode: TaskSortMode = .time
    @State private var taskTimeFilter: TaskTimeFilter = .all
    @State private var allLayoutMode: AllLayoutMode = .vertical
    
    @State private var showPersonal = true
    @State private var showGroup = true
    
    @State private var events: [PentionEvent] = []
    @State private var messages: [PentionMessageSummary] = []
    
    private let calendar = Calendar.current
    private let daysOfWeek = ["日", "一", "二", "三", "四", "五", "六"]
    
    private var currentYear: Int {
        calendar.component(.year, from: Date())
    }
    
    // MARK: - 資料過濾邏輯
    private var selectedDayTasks: [PentionEvent] {
        let filteredTasks = tasksFor(date: selectedDate).filter { event in
            switch taskTimeFilter {
            case .all: return true
            case .withTime: return event.startTime != nil
            case .withoutTime: return event.startTime == nil
            }
        }
        
        return filteredTasks.sorted { t1, t2 in
            let hasTime1 = (t1.startTime != nil)
            let hasTime2 = (t2.startTime != nil)
            
            switch taskSortMode {
            case .time:
                if hasTime1 != hasTime2 { return hasTime1 }
                if let s1 = t1.startTime, let s2 = t2.startTime, s1 != s2 { return s1 < s2 }
                return t1.comprehensiveScore < t2.comprehensiveScore
            case .priority:
                if t1.importance.score != t2.importance.score { return t1.importance.score < t2.importance.score }
                if t1.urgency.score != t2.urgency.score { return t1.urgency.score < t2.urgency.score }
                if hasTime1 != hasTime2 { return hasTime1 }
                if let s1 = t1.startTime, let s2 = t2.startTime { return s1 < s2 }
                return false
            case .urgency:
                if t1.urgency.score != t2.urgency.score { return t1.urgency.score < t2.urgency.score }
                if t1.importance.score != t2.importance.score { return t1.importance.score < t2.importance.score }
                if hasTime1 != hasTime2 { return hasTime1 }
                if let s1 = t1.startTime, let s2 = t2.startTime { return s1 < s2 }
                return false
            case .comprehensive:
                if t1.comprehensiveScore != t2.comprehensiveScore { return t1.comprehensiveScore < t2.comprehensiveScore }
                if hasTime1 != hasTime2 { return hasTime1 }
                if let s1 = t1.startTime, let s2 = t2.startTime { return s1 < s2 }
                return false
            }
        }
    }
    
    private var selectedDayMessages: [PentionMessageSummary] {
        messagesFor(date: selectedDate).sorted { $0.time > $1.time }
    }
    
    private func tasksFor(date: Date) -> [PentionEvent] {
        events.filter { event in
            calendar.isDate(event.date, inSameDayAs: date) && (event.isGroup ? showGroup : showPersonal)
        }
    }
    
    private func messagesFor(date: Date) -> [PentionMessageSummary] {
        messages.filter { calendar.isDate($0.time, inSameDayAs: date) }
    }
    
    private func buildDisplayItems(tasks: [PentionEvent], messages: [PentionMessageSummary], filter: ContentFilterType) -> [CellDisplayItem] {
        var items: [CellDisplayItem] = []
        let today = calendar.startOfDay(for: Date())
        
        if filter == .tasks || filter == .all {
            for task in tasks {
                let isPast = calendar.startOfDay(for: task.date) < today
                
                var fg: Color = task.isGroup ? .indigo : .mint
                var bg: Color = task.isGroup ? Color.indigo.opacity(0.15) : Color.mint.opacity(0.15)
                var icon: String? = nil
                
                if task.status == .cancelled {
                    fg = .yellow
                    bg = .yellow.opacity(0.25)
                } else if task.status == .uncompleted || (isPast && task.status == .pending) {
                    fg = .red
                    bg = .red.opacity(0.15)
                    icon = "exclamationmark.triangle.fill"
                } else if task.status == .completed || isPast {
                    fg = .gray
                    bg = .gray.opacity(0.15)
                }
                
                items.append(CellDisplayItem(id: task.id, title: task.title, fgColor: fg, bgColor: bg, icon: icon))
            }
        }
        
        if filter == .messages || filter == .all {
            items += messages.map { CellDisplayItem(id: $0.id, title: $0.groupName, fgColor: .blue, bgColor: Color.blue.opacity(0.15)) }
        }
        return items
    }
    
    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ZStack {
                    Color(.systemGroupedBackground).ignoresSafeArea()
                    
                    VStack(spacing: 0) {
                        HStack(spacing: 16) {
                            FilterToggle(title: "個人待辦", isOn: $showPersonal, color: .mint)
                            FilterToggle(title: "群組待辦", isOn: $showGroup, color: .indigo)
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        
                        ScrollViewReader { proxy in
                            ScrollView {
                                VStack(spacing: 0) {
                                    
                                    // 頁面 1：行事曆區塊
                                    calendarSection(proxy: proxy)
                                        .id("Page1")
                                        .background(Color(.systemBackground))
                                        .padding(.bottom, isMonthMode ? 20 : 8)
                                        .background(
                                            GeometryReader { geo in
                                                Color.clear.preference(key: ScrollOffsetPreferenceKey.self, value: geo.frame(in: .named("ScrollArea")).minY)
                                            }
                                        )
                                    
                                    // 頁面 2：清單內容
                                    VStack(spacing: 0) {
                                        controlBar
                                            .padding(.horizontal)
                                            .padding(.vertical, 8)
                                        
                                        contentArea
                                        
                                        Color.clear.frame(height: 120) // 防擋底部透明區域
                                    }
                                    .id("Page2")
                                    .frame(minHeight: geometry.size.height, alignment: .top)
                                }
                            }
                            .coordinateSpace(name: "ScrollArea")
                            .onPreferenceChange(ScrollOffsetPreferenceKey.self) { minY in
                                let scrolled = minY < -100
                                if isScrolledDown != scrolled {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        isScrolledDown = scrolled
                                    }
                                }
                            }
                            // 懸浮按鈕
                            .overlay(alignment: .bottom) {
                                if isMonthMode {
                                    Button {
                                        withAnimation(.easeInOut) {
                                            if isScrolledDown {
                                                proxy.scrollTo("Page1", anchor: .top) // 回上方
                                            } else {
                                                proxy.scrollTo("Page2", anchor: .top) // 去下方
                                            }
                                        }
                                    } label: {
                                        Image(systemName: isScrolledDown ? "chevron.up" : "chevron.down")
                                            .font(.headline.weight(.bold))
                                            .foregroundStyle(.blue)
                                            .padding(.horizontal, 24)
                                            .padding(.vertical, 12)
                                            .background(Color(.systemBackground), in: Capsule())
                                            .shadow(color: .black.opacity(0.15), radius: 5, y: 2)
                                    }
                                    .padding(.bottom, 24)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("行事曆")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { generateMockData() }
        }
    }
    
    // MARK: - UI 區塊拆分
    private func calendarSection(proxy: ScrollViewProxy) -> some View {
        VStack(spacing: 8) {
            calendarHeaderView(proxy: proxy)
                .padding(.bottom, 8)
            
            HStack(spacing: 0) {
                ForEach(daysOfWeek, id: \.self) { day in
                    Text(day).font(.caption.bold()).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            
            if isMonthMode {
                monthGridView(proxy: proxy).transition(.move(edge: .top).combined(with: .opacity))
            } else {
                weekGridView(proxy: proxy).transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.bottom, 12)
    }
    
    private var controlBar: some View {
        VStack(spacing: 12) {
            Picker("顯示內容", selection: $contentFilter) {
                ForEach(ContentFilterType.allCases, id: \.self) { filter in Text(filter.rawValue).tag(filter) }
            }
            .pickerStyle(.segmented)
            
            HStack(spacing: 12) {
                if contentFilter == .tasks || contentFilter == .all {
                    Menu {
                        Picker("時間篩選", selection: $taskTimeFilter) {
                            ForEach(TaskTimeFilter.allCases, id: \.self) { filter in Text(filter.rawValue).tag(filter) }
                        }
                    } label: {
                        Label(taskTimeFilter.rawValue, systemImage: "clock").font(.caption.bold())
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Color.mint.opacity(0.15), in: Capsule()).foregroundStyle(.mint)
                    }
                    
                    Menu {
                        Picker("排序方式", selection: $taskSortMode) {
                            ForEach(TaskSortMode.allCases, id: \.self) { mode in Text(mode.rawValue).tag(mode) }
                        }
                    } label: {
                        Label(taskSortMode.rawValue, systemImage: "arrow.up.arrow.down").font(.caption.bold())
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Color.mint.opacity(0.15), in: Capsule()).foregroundStyle(.mint)
                    }
                }
                
                Spacer()
                
                if contentFilter == .all {
                    Button {
                        withAnimation { allLayoutMode = (allLayoutMode == .vertical) ? .horizontal : .vertical }
                    } label: {
                        Label(allLayoutMode == .vertical ? "上下排版" : "左右排版", systemImage: allLayoutMode == .vertical ? "rectangle.split.1x2" : "rectangle.split.2x1")
                            .font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Color.blue.opacity(0.15), in: Capsule()).foregroundStyle(.blue)
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    private var contentArea: some View {
        if contentFilter == .tasks {
            TaskListView(tasks: selectedDayTasks).padding()
        } else if contentFilter == .messages {
            MessageListView(messages: selectedDayMessages).padding()
        } else {
            if allLayoutMode == .horizontal {
                HStack(alignment: .top, spacing: 0) {
                    VStack(spacing: 8) {
                        Text("📌 任務清單").font(.subheadline).foregroundStyle(.secondary).padding(.top)
                        TaskListView(tasks: selectedDayTasks).padding(.horizontal, 8)
                    }
                    .frame(maxWidth: .infinity)
                    
                    Divider()
                    
                    VStack(spacing: 8) {
                        Text("💬 群組訊息").font(.subheadline).foregroundStyle(.secondary).padding(.top)
                        MessageListView(messages: selectedDayMessages).padding(.horizontal, 8)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.bottom, 20)
            } else {
                VStack(alignment: .leading, spacing: 20) {
                    Text("📌 任務清單").font(.headline).padding(.horizontal)
                    TaskListView(tasks: selectedDayTasks).padding(.horizontal)
                    
                    Divider().padding(.vertical, 8)
                    
                    Text("💬 群組訊息").font(.headline).padding(.horizontal)
                    MessageListView(messages: selectedDayMessages).padding(.horizontal)
                }
                .padding(.vertical)
            }
        }
    }
    
    // MARK: - 日曆內部實作
    private func calendarHeaderView(proxy: ScrollViewProxy) -> some View {
        HStack {
            Button(action: { changeDate(by: -1) }) { Image(systemName: "chevron.left").padding(.horizontal) }
            Spacer()
            
            // 年份與月份選擇器 (調整為 2000...2100)
            Menu {
                Picker("年份", selection: Binding(
                    get: { calendar.component(.year, from: displayDate) },
                    set: { newYear in
                        var comps = calendar.dateComponents([.year, .month, .day], from: displayDate)
                        comps.year = newYear
                        if let d = calendar.date(from: comps) { displayDate = d }
                    }
                )) {
                    ForEach(2000...2100, id: \.self) { year in
                        Text("\(String(year)) 年").tag(year)
                    }
                }
                
                Picker("月份", selection: Binding(
                    get: { calendar.component(.month, from: displayDate) },
                    set: { newMonth in
                        var comps = calendar.dateComponents([.year, .month, .day], from: displayDate)
                        comps.month = newMonth
                        if let d = calendar.date(from: comps) { displayDate = d }
                    }
                )) {
                    ForEach(1...12, id: \.self) { month in
                        Text("\(month) 月").tag(month)
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(monthYearString(from: displayDate)).font(.headline).bold()
                    Image(systemName: "chevron.up.chevron.down").font(.caption2).foregroundStyle(.gray)
                }
                .foregroundStyle(.primary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.gray.opacity(0.1), in: RoundedRectangle(cornerRadius: 6))
            }
            
            Spacer()
            Button(action: { changeDate(by: 1) }) { Image(systemName: "chevron.right").padding(.horizontal) }
            
            Button(action: {
                withAnimation(.spring()) {
                    isMonthMode.toggle()
                    if !isMonthMode { displayDate = selectedDate }
                    proxy.scrollTo("Page1", anchor: .top)
                }
            }) {
                Image(systemName: isMonthMode ? "rectangle.grid.1x2.fill" : "calendar")
                    .padding(8).background(Color.blue.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 8)).foregroundStyle(.blue)
            }
            .padding(.trailing)
        }
        .padding(.top, 8)
    }
    
    private func weekGridView(proxy: ScrollViewProxy) -> some View {
        HStack(spacing: 0) {
            let weekDates = getWeekDates(from: displayDate)
            ForEach(weekDates, id: \.self) { date in dayCell(for: date, proxy: proxy) }
        }
    }
    
    private func monthGridView(proxy: ScrollViewProxy) -> some View {
        let monthDates = getMonthDates(from: displayDate)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 1), count: 7)
        return LazyVGrid(columns: columns, spacing: 1) {
            ForEach(0..<monthDates.count, id: \.self) { index in
                if let date = monthDates[index] { dayCell(for: date, proxy: proxy) }
                else { Color(.systemBackground).frame(height: 85) }
            }
        }
        .background(Color(.systemGray5)).border(Color(.systemGray5), width: 1)
    }
    
    @ViewBuilder
    private func dayCell(for date: Date, proxy: ScrollViewProxy) -> some View {
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let isToday = calendar.isDate(date, inSameDayAs: Date())
        let dateTasks = tasksFor(date: date)
        let dateMessages = messagesFor(date: date)
        let totalCount = dateTasks.count + dateMessages.count
        
        if isMonthMode {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(calendar.component(.day, from: date))")
                    .font(.system(size: 14, weight: isSelected ? .bold : .regular))
                    .foregroundStyle(isSelected ? .white : (isToday ? .blue : .primary))
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(isSelected ? Color.blue : Color.clear))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 4)
                
                Spacer(minLength: 0)
                
                if isSelected && isCellExpanded {
                    let items = buildDisplayItems(tasks: dateTasks, messages: dateMessages, filter: contentFilter)
                    
                    ForEach(items.prefix(2)) { item in
                        HStack(spacing: 2) {
                            if let icon = item.icon {
                                Image(systemName: icon).font(.system(size: 8))
                            }
                            Text(item.title).font(.system(size: 9)).lineLimit(1)
                        }
                        .padding(.horizontal, 3).padding(.vertical, 2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(item.bgColor).foregroundStyle(item.fgColor).clipShape(RoundedRectangle(cornerRadius: 3))
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation { proxy.scrollTo("Page2", anchor: .top) }
                        }
                    }
                    
                    if items.count > 2 {
                        Text("+\(items.count - 2) 則")
                            .font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary).padding(.leading, 4)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation { proxy.scrollTo("Page2", anchor: .top) }
                            }
                    }
                    
                } else {
                    if totalCount > 0 {
                        Text("\(totalCount) 全部")
                            .font(.system(size: 9)).padding(.horizontal, 4).padding(.vertical, 2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.gray.opacity(0.15)).foregroundStyle(.primary).clipShape(RoundedRectangle(cornerRadius: 3))
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation {
                                    selectedDate = date
                                    contentFilter = .all
                                    isCellExpanded = true
                                }
                            }
                    }
                    if !dateTasks.isEmpty {
                        Text("\(dateTasks.count) 任務")
                            .font(.system(size: 9)).padding(.horizontal, 4).padding(.vertical, 2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.mint.opacity(0.15)).foregroundStyle(.mint).clipShape(RoundedRectangle(cornerRadius: 3))
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation {
                                    selectedDate = date
                                    contentFilter = .tasks
                                    isCellExpanded = true
                                }
                            }
                    }
                    if !dateMessages.isEmpty {
                        Text("\(dateMessages.count) 訊息")
                            .font(.system(size: 9)).padding(.horizontal, 4).padding(.vertical, 2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.indigo.opacity(0.15)).foregroundStyle(.indigo).clipShape(RoundedRectangle(cornerRadius: 3))
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation {
                                    selectedDate = date
                                    contentFilter = .messages
                                    isCellExpanded = true
                                }
                            }
                    }
                }
            }
            .frame(height: 85)
            .padding(.bottom, 2)
            .background(Color(.systemBackground))
            .onTapGesture {
                withAnimation {
                    selectedDate = date
                    contentFilter = .all
                    isCellExpanded = false
                }
            }
            
        } else {
            VStack(spacing: 4) {
                Text("\(calendar.component(.day, from: date))")
                    .font(.system(size: 16, weight: isSelected ? .bold : .regular))
                    .foregroundStyle(isSelected ? .white : (isToday ? .blue : .primary))
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(isSelected ? Color.blue : Color.clear))
                
                HStack(spacing: 2) {
                    if !dateTasks.isEmpty { Circle().fill(Color.mint).frame(width: 5, height: 5) }
                    if !dateMessages.isEmpty { Circle().fill(Color.indigo).frame(width: 5, height: 5) }
                }
            }
            .frame(maxWidth: .infinity).padding(.vertical, 8).background(Color(.systemBackground))
            .onTapGesture {
                withAnimation {
                    selectedDate = date
                    contentFilter = .all
                    isCellExpanded = false
                }
            }
        }
    }
    
    // MARK: - Helpers & Mock Data
    private func changeDate(by value: Int) {
        withAnimation {
            if isMonthMode { displayDate = calendar.date(byAdding: .month, value: value, to: displayDate) ?? displayDate }
            else { displayDate = calendar.date(byAdding: .weekOfYear, value: value, to: displayDate) ?? displayDate }
        }
    }
    
    private func monthYearString(from date: Date) -> String {
        let formatter = DateFormatter(); formatter.dateFormat = "yyyy年 M月"; return formatter.string(from: date)
    }
    
    private func getWeekDates(from date: Date) -> [Date] {
        var dates: [Date] = []
        let startOfWeek = calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? date
        for i in 0..<7 { if let day = calendar.date(byAdding: .day, value: i, to: startOfWeek) { dates.append(day) } }
        return dates
    }
    
    private func getMonthDates(from date: Date) -> [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: date) else { return [] }
        let startOfMonth = monthInterval.start
        let daysInMonth = calendar.range(of: .day, in: .month, for: date)?.count ?? 30
        let firstWeekday = calendar.component(.weekday, from: startOfMonth)
        var dates: [Date?] = Array(repeating: nil, count: firstWeekday - 1)
        for i in 0..<daysInMonth { if let day = calendar.date(byAdding: .day, value: i, to: startOfMonth) { dates.append(day) } }
        return dates
    }
    
    private func generateMockData() {
        let today = Date()
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        
        events = [
            PentionEvent(title: "上個月忘了交的報告", date: yesterday, startTime: nil, endTime: nil, importance: .important, urgency: .urgent, status: .uncompleted, isGroup: false),
            PentionEvent(title: "舊會議取消", date: yesterday, startTime: nil, endTime: nil, importance: .normal, urgency: .normal, status: .cancelled, isGroup: false),
            PentionEvent(title: "已經完成的作業", date: yesterday, startTime: nil, endTime: nil, importance: .notImportant, urgency: .notUrgent, status: .completed, isGroup: false),
            
            PentionEvent(title: "系統緊急維修", date: today, startTime: calendar.date(bySettingHour: 9, minute: 0, second: 0, of: today)!, endTime: calendar.date(bySettingHour: 10, minute: 0, second: 0, of: today)!, importance: .important, urgency: .urgent, isGroup: false),
            PentionEvent(title: "微積分期中考", date: today, startTime: calendar.date(bySettingHour: 10, minute: 0, second: 0, of: today)!, endTime: calendar.date(bySettingHour: 12, minute: 0, second: 0, of: today)!, importance: .important, urgency: .normal, isGroup: false),
            PentionEvent(title: "專題小組討論", date: today, startTime: calendar.date(bySettingHour: 14, minute: 30, second: 0, of: today)!, endTime: calendar.date(bySettingHour: 16, minute: 0, second: 0, of: today)!, importance: .normal, urgency: .normal, isGroup: true, groupName: "APP 開發專題組"),
            PentionEvent(title: "繳交宿舍電費", date: today, startTime: nil, endTime: nil, importance: .important, urgency: .notUrgent, isGroup: false),
            PentionEvent(title: "去超市採買零食", date: today, startTime: nil, endTime: nil, importance: .notImportant, urgency: .notUrgent, isGroup: false),
            PentionEvent(title: "買晚餐", date: today, startTime: calendar.date(bySettingHour: 18, minute: 0, second: 0, of: today)!, endTime: calendar.date(bySettingHour: 19, minute: 0, second: 0, of: today)!, importance: .notImportant, urgency: .urgent, isGroup: false)
        ]
        
        messages = [
            PentionMessageSummary(groupName: "APP 開發專題組", latestMessage: "大家記得明天帶筆電喔！", time: calendar.date(bySettingHour: 15, minute: 20, second: 0, of: today)!, isUnread: true),
            PentionMessageSummary(groupName: "公司行銷群組", latestMessage: "企劃書已經上傳到雲端了。", time: calendar.date(bySettingHour: 9, minute: 10, second: 0, of: today)!, isUnread: false)
        ]
    }
}

// MARK: - 子元件：過濾開關按鈕
struct FilterToggle: View {
    let title: String
    @Binding var isOn: Bool
    let color: Color
    
    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { isOn.toggle() }
        } label: {
            HStack {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                Text(title).font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(isOn ? .white : color)
            .padding(.vertical, 8).padding(.horizontal, 16)
            .background(isOn ? color : color.opacity(0.1), in: Capsule())
        }
    }
}

// MARK: - 子視圖：任務清單
struct TaskListView: View {
    let tasks: [PentionEvent]
    var body: some View {
        if tasks.isEmpty {
            Text("無任務").font(.subheadline).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .center).padding(.top, 20)
        } else {
            VStack(spacing: 12) {
                ForEach(tasks) { event in EventCard(event: event) }
            }
        }
    }
}

// MARK: - 子視圖：訊息清單
struct MessageListView: View {
    let messages: [PentionMessageSummary]
    var body: some View {
        if messages.isEmpty {
            Text("無訊息").font(.subheadline).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .center).padding(.top, 20)
        } else {
            VStack(spacing: 12) {
                ForEach(messages) { msg in MessageCard(message: msg) }
            }
        }
    }
}

// MARK: - 卡片 UI：任務卡片
struct EventCard: View {
    let event: PentionEvent
    @State private var isExpanded: Bool = false
    
    var isPast: Bool {
        Calendar.current.startOfDay(for: event.date) < Calendar.current.startOfDay(for: Date())
    }
    
    var cardColor: Color {
        if event.status == .cancelled { return .yellow }
        if event.status == .uncompleted || (isPast && event.status == .pending) { return .red }
        if event.status == .completed || isPast { return .gray }
        return event.comprehensiveColor
    }
    
    var statusIcon: String? {
        if event.status == .cancelled { return "xmark.circle.fill" }
        if event.status == .uncompleted || (isPast && event.status == .pending) { return "exclamationmark.triangle.fill" }
        if event.status == .completed { return "checkmark.circle.fill" }
        return nil
    }
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                VStack {
                    if let start = event.startTime, let end = event.endTime {
                        Text(start, format: .dateTime.hour().minute()).font(.subheadline.weight(.bold))
                        Text(end, format: .dateTime.hour().minute()).font(.caption2).foregroundStyle(.secondary)
                    } else {
                        Text("無定時").font(.subheadline.weight(.bold)).foregroundStyle(.secondary)
                        Text("全天").font(.caption2).foregroundStyle(.tertiary)
                    }
                }.frame(width: 50)
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(event.importance.rawValue)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(event.importance.color)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(event.importance.color.opacity(0.15), in: RoundedRectangle(cornerRadius: 4))
                        
                        Text(event.urgency.rawValue)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(event.urgency.color)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(event.urgency.color.opacity(0.15), in: RoundedRectangle(cornerRadius: 4))
                        
                        Spacer()
                        
                        if let icon = statusIcon {
                            Image(systemName: icon)
                                .foregroundStyle(cardColor)
                                .padding(.trailing, 2)
                        } else {
                            Circle()
                                .fill(cardColor)
                                .frame(width: 8, height: 8)
                                .padding(.trailing, 4)
                        }
                        
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down").font(.caption).foregroundStyle(.secondary)
                    }
                    Text(event.title).font(.subheadline.bold()).lineLimit(1)
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .onTapGesture { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { isExpanded.toggle() } }
            
            if isExpanded {
                Divider().padding(.horizontal)
                HStack(spacing: 12) {
                    if event.isGroup, let groupName = event.groupName {
                        Image(systemName: "person.2.fill").foregroundStyle(.indigo)
                        Text("群組：\(groupName)").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Image(systemName: "person.fill").foregroundStyle(.mint)
                        Text("個人行程").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("狀態: \(event.status.rawValue)").font(.caption2).foregroundStyle(cardColor)
                }
                .padding().background(Color(.systemGray6).opacity(0.5))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(cardColor.opacity(0.4), lineWidth: 1.5))
        .shadow(color: cardColor.opacity(0.15), radius: 4, y: 2)
    }
}

// MARK: - 卡片 UI：訊息摘要卡片
struct MessageCard: View {
    let message: PentionMessageSummary
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(Color.indigo.opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay(Image(systemName: "person.2.fill").foregroundStyle(.indigo))
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(message.groupName).font(.subheadline.bold()).lineLimit(1)
                    Spacer()
                    Text(message.time, format: .dateTime.hour().minute()).font(.caption2).foregroundStyle(.secondary)
                }
                Text(message.latestMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            
            if message.isUnread {
                Circle().fill(Color.red).frame(width: 8, height: 8).padding(.top, 4)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
}

#Preview {
    PentionCalendarView()
}
