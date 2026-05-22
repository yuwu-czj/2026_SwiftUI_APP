//
//  PentionNoteView.swift
//  0511 -2
//
//  Created by 陳昱臻 on 2026/5/14.
//

import SwiftUI

// MARK: - 1. 資料模型與基本列舉
struct PentionSubject: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let icon: String
    let color: Color
}

enum NoteAccessLevel: String, CaseIterable {
    case `private` = "私人"
    case friends = "朋友"
    case group = "指定群組"
    case `public` = "公開"
    
    var icon: String {
        switch self {
        case .private: return "lock.fill"
        case .friends: return "person.2.fill"
        case .group: return "person.3.sequence.fill"
        case .public: return "globe.asia.australia.fill"
        }
    }
}

enum DateFilterMode: Equatable {
    case all, today, pastWeek, pastMonth
    case custom(Date)
    case range(startDate: Date, endDate: Date)
    
    var title: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd"
        switch self {
        case .all: return "全部時間"
        case .today: return "今天"
        case .pastWeek: return "過去 7 天"
        case .pastMonth: return "過去 30 天"
        case .custom(let date):
            formatter.dateFormat = "yyyy/MM/dd"
            return formatter.string(from: date)
        case .range(let start, let end):
            return "\(formatter.string(from: start)) - \(formatter.string(from: end))"
        }
    }
}

enum OwnershipFilter: String, CaseIterable {
    case all = "全部來源"
    case mine = "我的筆記 (自發)"
    case shared = "與我共用 (被授予)"
}

enum ReadingFilterMode: String, CaseIterable {
    case all = "全部筆記"
    case allReading = "📖 所有正在閱讀 (橘+紅)"
    case lastRead = "📍 最近一次閱讀 (紅)"
}

enum LayoutMode: String, CaseIterable {
    case timeline = "時間排序流"
    case compendium = "集冊排法"
}

enum ChapterSortOrder {
    case forward, backward
}

enum ImportAlertMode: Identifiable {
    case noCategory
    case categoryExists(String)
    case categoryMissing(String)
    var id: String {
        switch self {
        case .noCategory: return "noCategory"
        case .categoryExists(let name): return "exists_\(name)"
        case .categoryMissing(let name): return "missing_\(name)"
        }
    }
}

enum PinAnchorLocation: Codable, Hashable {
    case onChapter(UUID)
    case betweenChapters(after: UUID, before: UUID)
    case betweenTopics(afterTopic: String, beforeTopic: String)
}

struct PentionNote: Identifiable, Equatable {
    let id = UUID()
    var book: String
    var topic: String
    var chapter: String
    var title: String
    var content: String
    var subjectName: String
    var accessLevel: NoteAccessLevel
    var isOwner: Bool
    var timestamp: Date
    var tags: [String]
    var lastReadTime: Date?
    
    var chapterScore: Double {
        let matches = chapter.compactMap { char -> String? in
            if char.isNumber || char == "." { return String(char) }
            return " "
        }.joined().split(separator: " ")
        if let firstMatch = matches.first, let score = Double(firstMatch) { return score }
        return 0.0
    }
}

// MARK: - 2. 筆記主畫面
struct PentionNoteView: View {
    @State private var selectedSubject: String = "全部"
    @State private var showingAddNoteSheet = false
    @State private var currentLayoutMode: LayoutMode = .compendium
    @State private var chapterOrder: ChapterSortOrder = .forward
    
    @State private var allReadingAnchors: Set<PinAnchorLocation> = []
    @State private var lastReadAnchor: PinAnchorLocation? = nil
    @State private var activePinnedNoteIDs: Set<UUID> = []
    @State private var lastReadNoteID: UUID? = nil
    @State private var currentReadingFilter: ReadingFilterMode = .all
    
    // 🌟 跳轉導航狀態
    @State private var targetScrollBook: String? = nil
    @State private var currentReadingBookIndex: Int = 0
    
    @State private var allSubjects = [
        PentionSubject(name: "全部", icon: "tray.fill", color: .gray),
        PentionSubject(name: "微積分", icon: "function", color: .blue),
        PentionSubject(name: "程式設計", icon: "laptopcomputer", color: .indigo),
        PentionSubject(name: "德文", icon: "character.book.closed.fill", color: .mint)
    ]
    
    @State private var selectedDateFilter: DateFilterMode = .all
    @State private var selectedOwnershipFilter: OwnershipFilter = .all
    @State private var selectedAccessFilter: NoteAccessLevel? = nil
    
    @State private var showingAddSubjectAlert = false
    @State private var newSubjectName = ""
    @State private var showingDatePickerSheet = false
    @State private var isRangeMode = false
    @State private var customSelectedDate = Date()
    @State private var customStartDate = Date().addingTimeInterval(-86400 * 7)
    @State private var customEndDate = Date()
    
    @State private var incomingNote: PentionNote? = nil
    @State private var importAlertMode: ImportAlertMode? = nil
    @State private var showingSelectSubjectSheet = false
    
    // 🌟 展開折疊狀態庫
    @State private var bookExpandedStates: [String: Bool] = [:]
    @State private var topicExpandedStates: [String: Bool] = [:]
    @State private var chapterExpandedStates: [UUID: Bool] = [:] // 每個章節內容是否展開

    @State private var notes = [
        PentionNote(book: "微積分甲上", topic: "極限概念", chapter: "1.1", title: "數列極限", content: "理解 epsilon-delta 定義法，並熟悉極限運算...", subjectName: "微積分", accessLevel: .private, isOwner: true, timestamp: Date().addingTimeInterval(-100000), tags: ["基礎"]),
        PentionNote(book: "微積分甲上", topic: "極限概念", chapter: "1.2", title: "夾擠定理驗證", content: "章節 1 到 2 關聯極限定理整合題型解說。", subjectName: "微積分", accessLevel: .private, isOwner: true, timestamp: Date().addingTimeInterval(-86400), tags: ["練習"]),
        PentionNote(book: "微積分甲上", topic: "導數與應用", chapter: "3.1", title: "導數的定義", content: "切線斜率的定義與極限的概念...", subjectName: "微積分", accessLevel: .group, isOwner: true, timestamp: Date().addingTimeInterval(-4000), tags: ["期中考"]),
        PentionNote(book: "微積分甲上", topic: "導數與應用", chapter: "3.2", title: "連鎖律與高階導數", content: "複合函數求導法則...", subjectName: "微積分", accessLevel: .group, isOwner: true, timestamp: Date(), tags: ["公式"]),
        PentionNote(book: "iOS開發聖經", topic: "SwiftUI狀態管理", chapter: "1.0", title: "基礎狀態機制", content: "@State 和 @Binding 的差異在於...", subjectName: "程式設計", accessLevel: .public, isOwner: true, timestamp: Date().addingTimeInterval(-3600), tags: ["iOS"]),
        PentionNote(book: "新版德文 A1 自學", topic: "動詞時態", chapter: "1.0", title: "德文動詞變化表", content: "現在式與過去式的強變化規則整理。", subjectName: "德文", accessLevel: .private, isOwner: true, timestamp: Date(), tags: ["文法"])
    ]
    
    var baseFilteredNotes: [PentionNote] {
        var result = notes
        let now = Date()
        
        switch selectedDateFilter {
        case .today: result = result.filter { Calendar.current.isDateInToday($0.timestamp) }
        case .pastWeek: if let lastWeek = Calendar.current.date(byAdding: .day, value: -7, to: now) { result = result.filter { $0.timestamp >= lastWeek } }
        case .pastMonth: if let lastMonth = Calendar.current.date(byAdding: .day, value: -30, to: now) { result = result.filter { $0.timestamp >= lastMonth } }
        case .custom(let targetDate): result = result.filter { Calendar.current.isDate($0.timestamp, inSameDayAs: targetDate) }
        case .range(let startDate, let endDate):
            let startOfStartDay = Calendar.current.startOfDay(for: startDate)
            if let endOfEndDay = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: endDate) { result = result.filter { $0.timestamp >= startOfStartDay && $0.timestamp <= endOfEndDay } }
        case .all: break
        }
        
        switch selectedOwnershipFilter {
        case .mine: result = result.filter { $0.isOwner }
        case .shared: result = result.filter { !$0.isOwner }
        case .all: break
        }
        if let accessFilter = selectedAccessFilter { result = result.filter { $0.accessLevel == accessFilter } }
        
        switch currentReadingFilter {
        case .allReading: result = result.filter { activePinnedNoteIDs.contains($0.id) || lastReadNoteID == $0.id }
        case .lastRead: result = result.filter { lastReadNoteID == $0.id }
        case .all: break
        }
        return result
    }
    
    var visibleSubjects: [PentionSubject] {
        let activeSubjectNames = Set(baseFilteredNotes.map { $0.subjectName })
        return allSubjects.filter { subject in
            subject.name == "全部" || activeSubjectNames.contains(subject.name)
        }
    }
    
    var currentSubjectNotes: [PentionNote] {
        var currentNotes = baseFilteredNotes
        if selectedSubject != "全部" && selectedSubject != "閱讀紀錄" {
            currentNotes = currentNotes.filter { $0.subjectName == selectedSubject }
        }
        return currentNotes
    }
    
    var compendiumGroupedNotes: [String: [String: [PentionNote]]] {
        var grouped: [String: [String: [PentionNote]]] = [:]
        for note in currentSubjectNotes {
            grouped[note.book, default: [:]][note.topic, default: []].append(note)
        }
        var finalizedGrouped: [String: [String: [PentionNote]]] = [:]
        for (bookKey, topicDict) in grouped {
            var sortedTopicDict: [String: [PentionNote]] = [:]
            for (topicKey, noteArray) in topicDict {
                sortedTopicDict[topicKey] = noteArray.sorted(by: { lhs, rhs in
                    return chapterOrder == .forward ? lhs.chapterScore < rhs.chapterScore : lhs.chapterScore > rhs.chapterScore
                })
            }
            finalizedGrouped[bookKey] = sortedTopicDict
        }
        return finalizedGrouped
    }
    var sortedBookTitles: [String] { compendiumGroupedNotes.keys.sorted() }
    
    // 🌟 抓取當前分類下所有「正在閱讀」的書名清單 (供導航使用)
    var activeReadingBooksInCurrentSubject: [String] {
        let activeNotes = currentSubjectNotes.filter { activePinnedNoteIDs.contains($0.id) || lastReadNoteID == $0.id }
        return Array(Set(activeNotes.map { $0.book })).sorted()
    }
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                Color(.systemGroupedBackground).ignoresSafeArea()
                
                VStack(spacing: 0) {
                    subjectStrip
                    
                    if selectedSubject != "閱讀紀錄" {
                        controlMenuHeader
                        filterStrip
                            .padding(.horizontal)
                            .padding(.top, 4)
                            .padding(.bottom, 4)
                    }
                    
                    ScrollViewReader { proxy in
                        // 🌟 導航列：同類別多本閱讀跳轉
                        if currentLayoutMode == .compendium && selectedSubject != "閱讀紀錄" && activeReadingBooksInCurrentSubject.count > 0 {
                            activeBooksNavigationBar(proxy: proxy)
                        }
                        
                        ScrollView {
                            if selectedSubject == "閱讀紀錄" {
                                // 📜 閱讀歷史時間流 (獨立跳轉模式)
                                let historyNotes = notes.filter { $0.lastReadTime != nil }.sorted(by: { ($0.lastReadTime ?? Date.distantPast) > ($1.lastReadTime ?? Date.distantPast) })
                                VStack(alignment: .leading, spacing: 14) {
                                    Text("📜 所有打過圖釘的歷史軌跡 (新 → 舊)").font(.caption).foregroundStyle(.secondary).padding(.horizontal)
                                    if historyNotes.isEmpty {
                                        ContentUnavailableView("無閱讀紀錄", systemImage: "bookmark.slash", description: Text("你尚未標記任何圖釘。")).padding(.top, 40)
                                    } else {
                                        ForEach(historyNotes) { note in
                                            StandardTimeCard(note: note, subjects: allSubjects, customSubtitle: "標記時間: \(note.lastReadTime?.formatted() ?? "")", isHistoryMode: true) { newSub in
                                                if let idx = notes.firstIndex(where: { $0.id == note.id }) { notes[idx].subjectName = newSub }
                                            } onDelete: {
                                                withAnimation { notes.removeAll(where: { $0.id == note.id }) }
                                            } onJumpToBook: {
                                                jumpToOriginalBook(note: note)
                                            }
                                        }
                                    }
                                }.padding()
                                
                            } else if currentLayoutMode == .timeline {
                                // ⏱️ 一般時間流 (徹底打破書籍框架)
                                LazyVStack(spacing: 16) {
                                    ForEach(currentSubjectNotes.sorted(by: { $0.timestamp > $1.timestamp })) { note in
                                        StandardTimeCard(note: note, subjects: allSubjects, isHistoryMode: false) { newSub in
                                            if let idx = notes.firstIndex(where: { $0.id == note.id }) { notes[idx].subjectName = newSub }
                                        } onDelete: { withAnimation { notes.removeAll(where: { $0.id == note.id }) } } onJumpToBook: { }
                                    }
                                }.padding()
                                
                            } else {
                                // 📚 集冊排法
                                VStack(spacing: 20) {
                                    if sortedBookTitles.isEmpty {
                                        ContentUnavailableView("無相符的閱讀集冊", systemImage: "book.closed", description: Text("當前篩選條件下沒有對應的進度。")).padding(.top, 40)
                                    } else {
                                        ForEach(sortedBookTitles, id: \.self) { bookTitle in
                                            let isBookExpanded = Binding(get: { bookExpandedStates[bookTitle, default: true] }, set: { bookExpandedStates[bookTitle] = $0 })
                                            
                                            DisclosureGroup(isExpanded: isBookExpanded) {
                                                VStack(spacing: 24) {
                                                    let topicsInBook = compendiumGroupedNotes[bookTitle] ?? [:]
                                                    let sortedTopics = topicsInBook.keys.sorted()
                                                    
                                                    ForEach(Array(sortedTopics.enumerated()), id: \.element) { tIndex, topicName in
                                                        let notesInTopic = topicsInBook[topicName] ?? []
                                                        let topicKey = "\(bookTitle)_\(topicName)"
                                                        let isTopicExpanded = Binding(get: { topicExpandedStates[topicKey, default: true] }, set: { topicExpandedStates[topicKey] = $0 })
                                                        
                                                        VStack(spacing: 0) {
                                                            HStack {
                                                                Text(topicName).font(.subheadline.bold())
                                                                Spacer()
                                                                Image(systemName: isTopicExpanded.wrappedValue ? "chevron.up.circle.fill" : "chevron.down.circle.fill").foregroundStyle(.secondary)
                                                            }
                                                            .padding()
                                                            .background(Color.blue.opacity(0.04))
                                                            .onTapGesture { withAnimation(.snappy) { isTopicExpanded.wrappedValue.toggle() } }
                                                            
                                                            if isTopicExpanded.wrappedValue {
                                                                ForEach(Array(notesInTopic.enumerated()), id: \.element.id) { index, note in
                                                                    
                                                                    // 🌟 章節卡片
                                                                    let nodeAnchor = PinAnchorLocation.onChapter(note.id)
                                                                    let isChapExpanded = Binding(get: { chapterExpandedStates[note.id, default: true] }, set: { chapterExpandedStates[note.id] = $0 })
                                                                    
                                                                    CompendiumChapterRow(
                                                                        note: note,
                                                                        subjects: allSubjects,
                                                                        pinColor: lastReadAnchor == nodeAnchor ? .red : (allReadingAnchors.contains(nodeAnchor) ? .orange : nil),
                                                                        isExpanded: isChapExpanded
                                                                    ) {
                                                                        togglePinProgress(at: nodeAnchor, targetNoteID: note.id)
                                                                    } onMove: { newSub in
                                                                        if let idx = notes.firstIndex(where: { $0.id == note.id }) { notes[idx].subjectName = newSub }
                                                                    } onDelete: { withAnimation { notes.removeAll(where: { $0.id == note.id }) } }
                                                                    
                                                                    // 線上感應區
                                                                    if index < notesInTopic.count - 1 {
                                                                        let nextNote = notesInTopic[index + 1]
                                                                        let lineAnchor = PinAnchorLocation.betweenChapters(after: note.id, before: nextNote.id)
                                                                        LineAnchorSensorBar(anchor: lineAnchor, activeColor: lastReadAnchor == lineAnchor ? .red : (allReadingAnchors.contains(lineAnchor) ? .orange : .gray.opacity(0.3)), isThick: false) {
                                                                            togglePinProgress(at: lineAnchor, targetNoteID: nextNote.id)
                                                                        }
                                                                    }
                                                                }
                                                            }
                                                        }
                                                        .background(Color(.systemBackground))
                                                        .clipShape(RoundedRectangle(cornerRadius: 16))
                                                        .shadow(color: .black.opacity(0.03), radius: 4, y: 2)
                                                        
                                                        // 大章藍色連線
                                                        if tIndex < sortedTopics.count - 1 {
                                                            let nextTopicName = sortedTopics[tIndex + 1]
                                                            let topicLineAnchor = PinAnchorLocation.betweenTopics(afterTopic: topicName, beforeTopic: nextTopicName)
                                                            let nextFirstNote = topicsInBook[nextTopicName]?.first
                                                            LineAnchorSensorBar(anchor: topicLineAnchor, activeColor: lastReadAnchor == topicLineAnchor ? .red : (allReadingAnchors.contains(topicLineAnchor) ? .orange : .blue.opacity(0.4)), isThick: true) {
                                                                togglePinProgress(at: topicLineAnchor, targetNoteID: nextFirstNote?.id)
                                                            }
                                                            .padding(.vertical, 8)
                                                        }
                                                    }
                                                }
                                                .padding(.top, 10)
                                            } label: {
                                                HStack(spacing: 10) {
                                                    Image(systemName: "book.closed.fill").foregroundStyle(.blue)
                                                    Text(bookTitle).font(.headline).foregroundStyle(.primary)
                                                    Spacer()
                                                }
                                                .padding()
                                                .background(Color(.systemBackground))
                                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                            }
                                            .buttonStyle(.plain)
                                            .padding(.horizontal)
                                            .id(bookTitle) // 🌟 設定 Scroll ID 供導航定位
                                        }
                                    }
                                }
                                .padding(.vertical)
                            }
                        }
                        .padding(.bottom, 80)
                        // 🌟 處理跨頁跳轉的監聽器
                        .onChange(of: targetScrollBook) { _, newBook in
                            if let book = newBook {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                    withAnimation(.easeInOut(duration: 0.5)) { proxy.scrollTo(book, anchor: .top) }
                                    targetScrollBook = nil
                                }
                            }
                        }
                    }
                }
                
                // FAB
                Button { showingAddNoteSheet = true } label: {
                    Image(systemName: "square.and.pencil").font(.title2.weight(.bold)).foregroundStyle(.white).frame(width: 60, height: 60).background(Color.blue, in: Circle()).shadow(color: .blue.opacity(0.4), radius: 10, y: 5)
                }
                .padding(.trailing, 20).padding(.bottom, 20)
            }
            .navigationTitle(selectedSubject == "閱讀紀錄" ? "閱讀歷史" : "集冊筆記庫")
            .sheet(isPresented: $showingAddNoteSheet) { AddNoteView(notes: $notes, subjects: $allSubjects) }
            .sheet(isPresented: $showingDatePickerSheet) { DatePickerAssistantView(isRangeMode: $isRangeMode, customSelectedDate: $customSelectedDate, customStartDate: $customStartDate, customEndDate: $customEndDate, selectedDateFilter: $selectedDateFilter) { checkSelectedSubjectValidity() } }
            .sheet(isPresented: $showingSelectSubjectSheet) { SelectSubjectView(subjects: $allSubjects) { completeImport(into: $0); showingSelectSubjectSheet = false }.presentationDetents([.medium]) }
            
            .alert(item: $importAlertMode) { mode in
                switch mode {
                case .noCategory: return Alert(title: Text("這篇公開筆記沒有分類"), message: Text("請選擇要將它歸類到您的哪一個現有科目中。"), dismissButton: .default(Text("選擇科目")) { showingSelectSubjectSheet = true })
                case .categoryExists(let catName): return Alert(title: Text("發現相同的科目類別"), message: Text("對方這篇筆記分類為『\(catName)』..."), primaryButton: .default(Text("存入現有『\(catName)』")) { completeImport(into: catName) }, secondaryButton: .cancel(Text("自行重新歸類")) { showingSelectSubjectSheet = true })
                case .categoryMissing(let catName): return Alert(title: Text("發現新科目類別"), message: Text("對方將筆記分類為『\(catName)』..."), primaryButton: .default(Text("好，建立並加入")) { createNewSubjectAndImport(name: catName) }, secondaryButton: .cancel(Text("不要，我想改存到其他分類")) { showingSelectSubjectSheet = true })
                }
            }
        }
    }
    
    // 🌟 跨書本導航列 UI
    private func activeBooksNavigationBar(proxy: ScrollViewProxy) -> some View {
        HStack {
            Text("📖 正在閱讀")
                .font(.caption.bold())
                .foregroundStyle(.blue)
            
            Spacer()
            
            Text("\(currentReadingBookIndex + 1) / \(activeReadingBooksInCurrentSubject.count)")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            
            // 下一本按鈕
            Button {
                let list = activeReadingBooksInCurrentSubject
                currentReadingBookIndex = (currentReadingBookIndex + 1) % list.count
                withAnimation { proxy.scrollTo(list[currentReadingBookIndex], anchor: .top) }
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.blue)
            }
            
            // 列表跳轉選單
            Menu {
                ForEach(Array(activeReadingBooksInCurrentSubject.enumerated()), id: \.element) { index, bTitle in
                    Button(bTitle) {
                        currentReadingBookIndex = index
                        withAnimation { proxy.scrollTo(bTitle, anchor: .top) }
                    }
                }
            } label: {
                Image(systemName: "list.bullet.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.gray)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.blue.opacity(0.1))
        .clipShape(Capsule())
        .padding(.horizontal)
        .padding(.bottom, 4)
    }
    
    private var subjectStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                Button { withAnimation(.snappy) { selectedSubject = "閱讀紀錄" } } label: {
                    HStack(spacing: 6) { Image(systemName: "bookmark.fill"); Text("閱讀紀錄").font(.subheadline.weight(.semibold)) }
                    .padding(.horizontal, 16).padding(.vertical, 10).foregroundStyle(selectedSubject == "閱讀紀錄" ? .white : .orange)
                    .background(selectedSubject == "閱讀紀錄" ? .orange : Color(.systemBackground), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.orange.opacity(0.3), lineWidth: selectedSubject == "閱讀紀錄" ? 0 : 1))
                }
                
                ForEach(visibleSubjects) { subject in
                    Button { withAnimation(.snappy) { selectedSubject = subject.name } } label: {
                        HStack(spacing: 6) { Image(systemName: subject.icon); Text(subject.name).font(.subheadline.weight(.semibold)) }
                        .padding(.horizontal, 16).padding(.vertical, 10).foregroundStyle(selectedSubject == subject.name ? .white : subject.color)
                        .background(selectedSubject == subject.name ? subject.color : Color(.systemBackground), in: Capsule())
                        .overlay(Capsule().strokeBorder(subject.color.opacity(0.3), lineWidth: selectedSubject == subject.name ? 0 : 1))
                    }
                }
                
                Button { newSubjectName = ""; showingAddSubjectAlert = true } label: {
                    HStack(spacing: 6) { Image(systemName: "plus"); Text("新增").font(.subheadline.weight(.semibold)) }
                    .padding(.horizontal, 16).padding(.vertical, 10).foregroundStyle(.gray).background(Color(.systemBackground), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.gray.opacity(0.3), lineWidth: 1))
                }
            }.padding(.horizontal).padding(.vertical, 12)
        }.background(Color(.systemBackground)).shadow(color: .black.opacity(0.05), radius: 3, y: 3)
        .alert("新增科目", isPresented: $showingAddSubjectAlert) {
            TextField("科目名稱", text: $newSubjectName)
            Button("取消", role: .cancel) { newSubjectName = "" }
            Button("新增") { addNewSubject() }
        } message: { Text("請輸入新科目的名稱") }
    }
    
    private var controlMenuHeader: some View {
        VStack(spacing: 8) {
            HStack {
                Picker("排版樣式", selection: $currentLayoutMode) {
                    ForEach(LayoutMode.allCases, id: \.self) { mode in Text(mode.rawValue).tag(mode) }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 220)
                
                Spacer()
                
                if currentLayoutMode == .compendium {
                    Button {
                        withAnimation(.spring()) { chapterOrder = (chapterOrder == .forward) ? .backward : .forward }
                    } label: {
                        Label(chapterOrder == .forward ? "正序" : "倒序", systemImage: "arrow.up.and.down.text.horizontal")
                            .font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 6).background(Color.blue.opacity(0.1), in: Capsule())
                    }
                }
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ReadingFilterMode.allCases, id: \.self) { rMode in
                        Button { withAnimation(.snappy) { currentReadingFilter = rMode; checkSelectedSubjectValidity() } } label: {
                            Text(rMode.rawValue).font(.caption2.bold()).padding(.horizontal, 12).padding(.vertical, 6)
                                .foregroundStyle(currentReadingFilter == rMode ? .white : .primary)
                                .background(currentReadingFilter == rMode ? Color.blue : Color.gray.opacity(0.1), in: Capsule())
                        }
                    }
                }
            }.padding(.top, 4)
        }
        .padding(.horizontal).padding(.vertical, 8).background(Color(.systemBackground))
    }
    
    // 🌟 智慧進度切換與智慧摺疊觸發器
    private func togglePinProgress(at anchor: PinAnchorLocation, targetNoteID: UUID?) {
        guard let noteID = targetNoteID else { return }
        
        if lastReadAnchor == anchor {
            lastReadAnchor = nil
            lastReadNoteID = nil
        } else {
            if let oldAnchor = lastReadAnchor, let oldNoteID = lastReadNoteID {
                allReadingAnchors.insert(oldAnchor)
                activePinnedNoteIDs.insert(oldNoteID)
            }
            lastReadAnchor = anchor
            lastReadNoteID = noteID
            allReadingAnchors.remove(anchor)
            activePinnedNoteIDs.remove(noteID)
            
            if let idx = notes.firstIndex(where: { $0.id == noteID }) {
                notes[idx].lastReadTime = Date()
            }
        }
        
        // 🌟 觸發智慧折疊邏輯：前面的縮起來，後面的展開
        //applySmartCollapse(targetNoteID: noteID)
    }
    
    // 🌟 實作「前面的內容縮起來，但還是可以展開前面章節，後面的則直接顯示展開」
    private func applySmartCollapse(targetNoteID: UUID) {
        var flatNotes: [PentionNote] = []
        for book in sortedBookTitles {
            bookExpandedStates[book] = true
            let topics = compendiumGroupedNotes[book] ?? [:]
            for topic in topics.keys.sorted() {
                topicExpandedStates["\(book)_\(topic)"] = true
                flatNotes.append(contentsOf: topics[topic] ?? [])
            }
        }
        if let targetIndex = flatNotes.firstIndex(where: { $0.id == targetNoteID }) {
            for (idx, note) in flatNotes.enumerated() {
                chapterExpandedStates[note.id] = (idx >= targetIndex)
            }
        }
    }
    
    // 🌟 跳轉原書邏輯
    private func jumpToOriginalBook(note: PentionNote) {
        withAnimation {
            selectedSubject = note.subjectName
            currentLayoutMode = .compendium
            targetScrollBook = note.book
            
            // 確保書本是打開的
            bookExpandedStates[note.book] = true
            topicExpandedStates["\(note.book)_\(note.topic)"] = true
        }
    }
    
    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                Menu {
                    Button("全部時間") { withAnimation(.snappy) { selectedDateFilter = .all; checkSelectedSubjectValidity() } }
                    Button("今天") { withAnimation(.snappy) { selectedDateFilter = .today; checkSelectedSubjectValidity() } }
                    Button("過去 7 天") { withAnimation(.snappy) { selectedDateFilter = .pastWeek; checkSelectedSubjectValidity() } }
                    Button("過去 30 天") { withAnimation(.snappy) { selectedDateFilter = .pastMonth; checkSelectedSubjectValidity() } }
                    Divider()
                    Button { showingDatePickerSheet = true } label: { Label("自訂特定時間/時段...", systemImage: "calendar.badge.clock") }
                } label: { filterButtonLabel(title: selectedDateFilter.title, isActive: selectedDateFilter != .all, icon: "calendar") }
                
                Menu {
                    ForEach(OwnershipFilter.allCases, id: \.self) { filter in Button(filter.rawValue) { withAnimation(.snappy) { selectedOwnershipFilter = filter; checkSelectedSubjectValidity() } } }
                } label: { filterButtonLabel(title: selectedOwnershipFilter.rawValue, isActive: selectedOwnershipFilter != .all, icon: "person.crop.circle.badge.questionmark") }
                
                Menu {
                    Button("全部權限") { withAnimation(.snappy) { selectedAccessFilter = nil; checkSelectedSubjectValidity() } }
                    Divider()
                    ForEach(NoteAccessLevel.allCases, id: \.self) { level in Button(level.rawValue) { withAnimation(.snappy) { selectedAccessFilter = level; checkSelectedSubjectValidity() } } }
                } label: { filterButtonLabel(title: selectedAccessFilter?.rawValue ?? "全部權限", isActive: selectedAccessFilter != nil, icon: "shield") }
                
                if selectedDateFilter != .all || selectedOwnershipFilter != .all || selectedAccessFilter != nil {
                    Button { withAnimation { selectedDateFilter = .all; selectedOwnershipFilter = .all; selectedAccessFilter = nil; checkSelectedSubjectValidity() } } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.gray).font(.title3) }
                }
            }
        }
    }
    
    private func filterButtonLabel(title: String, isActive: Bool, icon: String) -> some View {
        HStack(spacing: 4) { Image(systemName: icon); Text(title); Image(systemName: "chevron.down").font(.caption2) }.font(.caption.weight(.medium)).foregroundStyle(isActive ? .blue : .primary).padding(.horizontal, 12).padding(.vertical, 8).background(isActive ? Color.blue.opacity(0.1) : Color.gray.opacity(0.1), in: Capsule()).overlay(Capsule().strokeBorder(isActive ? Color.blue.opacity(0.3) : Color.clear, lineWidth: 1))
    }
    
    private func checkSelectedSubjectValidity() {
        if selectedSubject != "閱讀紀錄" && !visibleSubjects.contains(where: { $0.name == selectedSubject }) {
            selectedSubject = "全部"
        }
    }
    
    private func completeImport(into categoryName: String) {
        guard var noteToSave = incomingNote else { return }
        noteToSave.subjectName = categoryName
        withAnimation { notes.insert(noteToSave, at: 0); selectedSubject = categoryName }
        incomingNote = nil
    }
    
    private func createNewSubjectAndImport(name: String) {
        allSubjects.append(PentionSubject(name: name, icon: "folder.badge.plus", color: .blue))
        completeImport(into: name)
    }
    
    private func addNewSubject() {
        let trimmedName = newSubjectName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, !allSubjects.contains(where: { $0.name == trimmedName }) else { return }
        allSubjects.append(PentionSubject(name: trimmedName, icon: "folder.fill", color: .blue))
        withAnimation { selectedSubject = trimmedName }
    }
}

// MARK: - 3. 線上定位感應虛線條
struct LineAnchorSensorBar: View {
    let anchor: PinAnchorLocation
    let activeColor: Color
    let isThick: Bool
    var onPinTap: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            DashedLine(color: activeColor == .gray.opacity(0.3) || activeColor == .blue.opacity(0.4) ? activeColor : activeColor, height: isThick ? 2 : 1, dash: isThick ? [6] : [4])
            Button { onPinTap() } label: {
                Image(systemName: (activeColor == .red || activeColor == .orange) ? "pin.fill" : "pin")
                    .font(.caption2)
                    .foregroundStyle(activeColor == .gray.opacity(0.3) || activeColor == .blue.opacity(0.4) ? .gray.opacity(0.5) : activeColor)
                    .scaleEffect((activeColor == .red || activeColor == .orange) ? 1.2 : 0.9)
            }.buttonStyle(.plain)
            DashedLine(color: activeColor == .gray.opacity(0.3) || activeColor == .blue.opacity(0.4) ? activeColor : activeColor, height: isThick ? 2 : 1, dash: isThick ? [6] : [4])
        }
        .padding(.horizontal, 24).frame(height: 16)
    }
}

// MARK: - 4. 🌟 集冊專用章節橫列 (支援點擊標題折疊內文)
struct CompendiumChapterRow: View {
    let note: PentionNote
    let subjects: [PentionSubject]
    let pinColor: Color?
    @Binding var isExpanded: Bool // 控制本章內文折疊
    var onPinToggle: () -> Void
    var onMove: (String) -> Void
    var onDelete: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                // 標題區域做成可點擊折疊
                Button {
                    withAnimation(.snappy) { isExpanded.toggle() }
                } label: {
                    HStack(spacing: 8) {
                        Text(note.chapter).font(.footnote.weight(.semibold)).foregroundStyle(pinColor != nil ? .white : .blue)
                            .padding(.horizontal, 10).padding(.vertical, 4).background(pinColor ?? Color.blue.opacity(0.08), in: Capsule())
                        Text(note.title).font(.headline).lineLimit(1).foregroundStyle(.primary)
                    }
                }
                
                Spacer()
                Text(note.timestamp, format: .dateTime.year().month().day()).font(.caption2).foregroundStyle(.secondary)
                Button { onPinToggle() } label: {
                    Image(systemName: pinColor != nil ? "pin.fill" : "pin").font(.subheadline).foregroundStyle(pinColor ?? .gray.opacity(0.7))
                }
            }
            
            // 🌟 若展開才顯示內文與權限
            if isExpanded {
                Text(note.content).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                
                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: note.accessLevel.icon)
                        Text(note.accessLevel.rawValue)
                    }
                    .font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                    .padding(.horizontal, 8).padding(.vertical, 4).background(Color.gray.opacity(0.15), in: Capsule())
                    
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: note.isOwner ? "person.fill" : "person.2.badge.gearshape.fill")
                        Text(note.isOwner ? "我的筆記" : "由他人授予")
                    }
                    .font(.caption2.weight(.medium)).foregroundStyle(note.isOwner ? .green : .orange)
                }
                .padding(.top, 4)
            }
        }
        .padding().background(pinColor != nil ? pinColor!.opacity(0.04) : Color(.systemBackground))
    }
}

// MARK: - 5. 🌟 時間流卡片視圖 (支援跳轉功能)
struct StandardTimeCard: View {
    let note: PentionNote
    let subjects: [PentionSubject]
    var customSubtitle: String? = nil
    var isHistoryMode: Bool = false
    var onMove: (String) -> Void
    var onDelete: () -> Void
    var onJumpToBook: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(note.title).font(.headline)
                    Text("\(note.book) · \(note.topic) · \(note.chapter)").font(.caption).foregroundStyle(.blue)
                    if let sub = customSubtitle { Text(sub).font(.caption2.bold()).foregroundStyle(.orange) }
                }
                Spacer()
                
                VStack(alignment: .trailing, spacing: 6) {
                    Text(note.timestamp, format: .dateTime.month().day().hour().minute()).font(.caption2).foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        Image(systemName: note.accessLevel.icon)
                        Text(note.accessLevel.rawValue)
                    }
                    .font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                    .padding(.horizontal, 8).padding(.vertical, 4).background(Color.gray.opacity(0.15), in: Capsule())
                }
            }
            Text(note.content).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
            
            // 🌟 閱讀紀錄模式下專屬跳轉按鈕
            if isHistoryMode {
                Divider()
                Button { onJumpToBook() } label: {
                    HStack {
                        Spacer()
                        Image(systemName: "arrow.turn.up.forward.ipad.fill")
                        Text("跳轉至原書位置")
                        Spacer()
                    }
                    .font(.caption.bold())
                    .foregroundStyle(.blue)
                    .padding(.vertical, 6)
                    .background(Color.blue.opacity(0.1), in: Capsule())
                }
            }
        }
        .padding().background(Color(.systemBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
}

// MARK: - 6. 嚴格防呆審查表單 (為空不得存入)
struct AddNoteView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var notes: [PentionNote]
    @Binding var subjects: [PentionSubject]
    
    @State private var bookInput = ""
    @State private var topicInput = ""
    @State private var chapterInput = ""
    @State private var title = ""
    @State private var content = ""
    @State private var selectedSubject = ""
    @State private var accessLevel: NoteAccessLevel = .private
    
    var isFormInvalid: Bool {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        selectedSubject.isEmpty ||
        content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("書籍框架歸類 (選填)") {
                    TextField("大標題書名", text: $bookInput)
                    TextField("大章主題名稱", text: $topicInput)
                    TextField("章節名稱與編碼", text: $chapterInput)
                }
                Section("必填筆記內文 (關鍵欄位)") {
                    TextField("筆記標題 (必填)", text: $title)
                    Picker("選擇科目類別 (必填)", selection: $selectedSubject) {
                        ForEach(subjects.filter { $0.name != "全部" }, id: \.name) { subject in Text(subject.name).tag(subject.name) }
                    }
                    TextEditor(text: $content).frame(minHeight: 120)
                }
                Section("設定存取權限") {
                    Picker("誰可以看見/共編？", selection: $accessLevel) {
                        ForEach(NoteAccessLevel.allCases, id: \.self) { level in
                            HStack { Image(systemName: level.icon); Text(level.rawValue) }.tag(level)
                        }
                    }.pickerStyle(.navigationLink)
                }
            }
            .navigationTitle("新增結構化筆記")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        let new = PentionNote(book: bookInput.isEmpty ? "未指定書本" : bookInput, topic: topicInput.isEmpty ? "未指定主題" : topicInput, chapter: chapterInput.isEmpty ? "1.0" : chapterInput, title: title, content: content, subjectName: selectedSubject, accessLevel: accessLevel, isOwner: true, timestamp: Date(), tags: [])
                        notes.insert(new, at: 0)
                        dismiss()
                    }
                    .disabled(isFormInvalid)
                }
            }
            .onAppear { if selectedSubject.isEmpty { selectedSubject = subjects.first(where: { $0.name != "全部" })?.name ?? "" } }
        }
    }
}

// MARK: - 7. 虛線繪製器
struct DashedLine: View {
    var color: Color
    var height: CGFloat = 1
    var dash: [CGFloat] = [4]
    var body: some View {
        Line().stroke(style: StrokeStyle(lineWidth: height, lineCap: .round, dash: dash)).frame(height: height).foregroundStyle(color)
    }
    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path(); path.move(to: CGPoint(x: rect.minX, y: rect.midY)); path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY)); return path
        }
    }
}

// MARK: - 8. 輔助視窗模組
struct DatePickerAssistantView: View {
    @Binding var isRangeMode: Bool
    @Binding var customSelectedDate: Date
    @Binding var customStartDate: Date
    @Binding var customEndDate: Date
    @Binding var selectedDateFilter: DateFilterMode
    var onApply: () -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack {
                Picker("模式", selection: $isRangeMode) { Text("單日").tag(false); Text("區間").tag(true) }.pickerStyle(.segmented).padding()
                Form {
                    if !isRangeMode { DatePicker("日期", selection: $customSelectedDate, displayedComponents: .date).datePickerStyle(.graphical) }
                    else { DatePicker("開始", selection: $customStartDate, displayedComponents: .date); DatePicker("結束", selection: $customEndDate, displayedComponents: .date) }
                }
                Button("套用") {
                    selectedDateFilter = isRangeMode ? .range(startDate: customStartDate, endDate: customEndDate) : .custom(customSelectedDate)
                    onApply(); dismiss()
                }.padding()
            }
        }
    }
}

struct SelectSubjectView: View {
    @Binding var subjects: [PentionSubject]
    var onSelect: (String) -> Void
    var body: some View { Text("選擇分類") }
}

#Preview {
    PentionNoteView()
}
