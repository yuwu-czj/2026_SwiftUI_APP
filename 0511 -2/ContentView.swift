//
//  ContentView.swift
//  test0506
//
//  Created by 陳昱臻 on 2026/5/6.
//

import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit

struct StudySubject: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var icon: String
    var tint: Color
    var categories: [String]
}

struct MemoNote: Identifiable {
    let id = UUID()
    var subject: String
    var category: String
    var title: String
    var body: String
    var tags: [String]
    var updatedAt: Date
    var shareMode: String
    var sharedGroups: [String]
    var questions: [QuestionThread]
    var attachments: [MediaAttachment]
    var scheduledAt: Date?

    var shareURL: String {
        "https://study-memo.app/note/\(id.uuidString.prefix(8))"
    }
}

enum CalendarViewMode: String, CaseIterable {
    case month = "月曆"
    case week = "週曆"
}

enum SettingsSection: String, Identifiable {
    case profile = "個人資訊"
    case account = "Firebase 登入"
    case language = "語言"
    case friends = "朋友名單"

    var id: String { rawValue }
}

enum GoalKind: String, CaseIterable, Identifiable {
    case daily = "每日目標"
    case event = "事件目標"

    var id: String { rawValue }
}

enum EventGoalScope: String, CaseIterable, Identifiable {
    case achievement = "成就"
    case month = "月目標"
    case week = "週目標"

    var id: String { rawValue }
}

struct StudyGoal: Identifiable {
    let id = UUID()
    var kind: GoalKind
    var title: String
    var detail: String
    var time: Date
    var eventScope: EventGoalScope?
    var weekCheckDay: Int?
    var isDone: Bool
}

struct MediaAttachment: Identifiable {
    let id = UUID()
    var kind: MediaKind
    var name: String
    var imageData: Data?
}

enum MediaKind: Equatable {
    case photo
    case audio
    case file
}

struct QuestionThread: Identifiable {
    let id = UUID()
    var asker: String
    var question: String
    var replies: [Reply]
}

struct Reply: Identifiable {
    let id = UUID()
    var author: String
    var text: String
}

struct StudyCreature {
    var name: String
    var species: String
    var mood: String
    var color: Color
    var accent: Color
    var accessory: String
}

struct SMSMessage: Identifiable {
    let id = UUID()
    var sender: String
    var target: String
    var text: String
    var time: Date
}

struct ContentView: View {
    private let firebaseClient = FirebaseRealtimeClient()

    @State private var subjects: [StudySubject] = [
        StudySubject(name: "數學", icon: "function", tint: .blue, categories: ["私人", "朋友", "公開", "問答區"]),
        StudySubject(name: "自然", icon: "leaf.fill", tint: .green, categories: ["私人", "朋友", "公開", "問答區"]),
        StudySubject(name: "英文", icon: "textformat.abc", tint: .orange, categories: ["私人", "朋友", "公開", "問答區"]),
        StudySubject(name: "歷史", icon: "clock.fill", tint: .purple, categories: ["私人", "朋友", "公開", "問答區"]),
        StudySubject(name: "地理", icon: "map.fill", tint: .teal, categories: ["私人", "朋友", "公開", "問答區"])
    ]

    @State private var notes: [MemoNote] = [
        MemoNote(
            subject: "數學",
            category: "私人",
            title: "二次函數重點",
            body: "頂點式 y = a(x-h)^2 + k，可以從圖形判斷開口、頂點與對稱軸。",
            tags: ["考前", "公式"],
            updatedAt: .now,
            shareMode: "群組",
            sharedGroups: ["班群"],
            questions: [
                QuestionThread(asker: "Mina", question: "如果 a 是負數，圖形會怎樣？", replies: [Reply(author: "我", text: "會向下開口，頂點會是最高點。")])
            ],
            attachments: [],
            scheduledAt: Calendar.current.date(byAdding: .hour, value: 2, to: .now)
        ),
        MemoNote(
            subject: "自然",
            category: "公開",
            title: "細胞構造",
            body: "細胞膜控制物質進出，粒線體負責產生能量，細胞核保存遺傳資料。",
            tags: ["圖解"],
            updatedAt: .now,
            shareMode: "所有人",
            sharedGroups: [],
            questions: [],
            attachments: [],
            scheduledAt: Calendar.current.date(byAdding: .day, value: 1, to: .now)
        ),
        MemoNote(
            subject: "英文",
            category: "朋友",
            title: "片語整理",
            body: "look up 查詢，look after 照顧，look forward to 期待。",
            tags: ["單字"],
            updatedAt: .now,
            shareMode: "群組",
            sharedGroups: ["讀書會", "班群"],
            questions: [],
            attachments: [],
            scheduledAt: Calendar.current.date(byAdding: .day, value: 3, to: .now)
        )
    ]

    @State private var selectedSubject = "數學"
    @State private var selectedCategory = "私人"
    @State private var selectedNoteID: UUID?
    @State private var draftTitle = ""
    @State private var draftBody = ""
    @State private var draftTags = ""
    @State private var newSubjectName = ""
    @State private var newCategoryName = ""
    @State private var shareMode = "所有人"
    @State private var selectedGroups: Set<String> = ["班群"]
    @State private var notification: String?
    @State private var authUsername = ""
    @State private var authPassword = ""
    @State private var currentUser: FirebaseAuthUser?
    @State private var authStatus = "尚未登入"
    @State private var isAuthLoading = false
    @State private var creature = StudyCreature(name: "MemoMori", species: "筆記芽", mood: "專注", color: .mint, accent: .pink, accessory: "sparkles")
    @State private var draftAttachments: [MediaAttachment] = []
    @State private var isScheduled = false
    @State private var scheduledAt = Date()
    @State private var calendarMode: CalendarViewMode = .month
    @State private var calendarFocusDate = Date()
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var isAudioImporterPresented = false
    @State private var isFileImporterPresented = false
    @State private var questionDraft = ""
    @State private var replyDraft = ""
    @State private var replyTargetID: UUID?
    @State private var isConnected = true
    @State private var smsTarget = "班群"
    @State private var smsDraft = ""
    @State private var isCreatureSMSMode = true
    @State private var isFloatingCreatureEnabled = true
    @State private var latestCreatureLine = "我會幫你把簡訊變成對話框。"
    @State private var smsMessages: [SMSMessage] = [
        SMSMessage(sender: "Mina", target: "我", text: "剛剛看了你的二次函數筆記，頂點式很清楚！", time: .now),
        SMSMessage(sender: "我", target: "班群", text: "我把考前公式筆記開成群組共享了。", time: .now)
    ]
    @State private var isAddTodoPresented = false
    @State private var isAddNotePresented = false
    @State private var newTodoTitle = ""
    @State private var newTodoDetail = ""
    @State private var newTodoSubject = "數學"
    @State private var newTodoDate = Date()
    @State private var activeSettingsSection: SettingsSection?
    @State private var profileName = "訪客"
    @State private var profileSchool = ""
    @State private var selectedLanguage = "繁體中文"
    @State private var friends: [String] = ["Mina", "班群", "讀書會"]
    @State private var newFriendName = ""
    @State private var completedTodoIDs: Set<UUID> = []
    @State private var selectedGoalKind: GoalKind = .daily
    @State private var isAddGoalPresented = false
    @State private var goalTitle = ""
    @State private var goalDetail = ""
    @State private var goalTime = Date()
    @State private var eventGoalScope: EventGoalScope = .achievement
    @State private var weekCheckDay = 2
    @State private var goals: [StudyGoal] = [
        StudyGoal(kind: .daily, title: "背 20 個英文單字", detail: "用片語造句一次", time: Date(), eventScope: nil, weekCheckDay: nil, isDone: false),
        StudyGoal(kind: .event, title: "完成自然月複習", detail: "整理生物與化學錯題", time: Date(), eventScope: .month, weekCheckDay: nil, isDone: false)
    ]
   

    private let shareModes = ["所有人", "群組", "私人"]
    private let groupOptions = ["班群", "讀書會", "自然小組", "英文小隊", "家人"]
    private let languageOptions = ["繁體中文", "English", "日本語", "한국어"]
    private let noteFilterOptions = ["所有筆記", "問答區", "私人", "朋友", "公開"]
    private let weekdays = [(1, "星期日"), (2, "星期一"), (3, "星期二"), (4, "星期三"), (5, "星期四"), (6, "星期五"), (7, "星期六")]

    private var currentSubject: StudySubject? {
        subjects.first { $0.name == selectedSubject }
    }

    private var categoriesForSelectedSubject: [String] {
        currentSubject?.categories ?? []
    }

    private var filteredNotes: [MemoNote] {
        notes.filter { $0.subject == selectedSubject && $0.category == selectedCategory }
    }

    private var selectedSubjectNotes: [MemoNote] {
        notes.filter { $0.subject == selectedSubject }
    }

    private var visibleNotesForSelectedFilter: [MemoNote] {
        selectedSubjectNotes.filter { note in
            switch selectedCategory {
            case "問答區":
                return note.category == "問答區" || note.questions.isEmpty == false
            case "私人":
                return note.category == "私人" || note.shareMode == "私人"
            case "朋友":
                return note.category == "朋友" || note.shareMode == "群組"
            case "公開":
                return note.category == "公開" || note.shareMode == "所有人"
            default:
                return true
            }
        }
    }

    private var selectedNote: MemoNote? {
        notes.first { $0.id == selectedNoteID }
    }

    private var chatContacts: [String] {
        let messageNames = smsMessages.flatMap { [$0.sender, $0.target] }
        let names = friends + groupOptions + messageNames
        return Array(Set(names.filter { $0 != "我" && $0 != currentSenderName })).sorted()
    }

    private var currentSenderName: String {
        currentUser?.username ?? "訪客"
    }

    private var isAuthFormDisabled: Bool {
        isAuthLoading ||
        authUsername.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        authPassword.count < 6
    }

    var body: some View {
        TabView {
            NavigationStack {
                rootSurface(title: "首頁") {
                    homePage
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        homeSettingsMenu
                    }
                }
            }
            .tabItem {
                Label("首頁", systemImage: "house.fill")
            }

            NavigationStack {
                calendarPage
                    .navigationTitle("行事曆")
                    .toolbarTitleDisplayMode(.inline)
            }
            .tabItem {
                Label("行事曆", systemImage: "calendar")
            }

            NavigationStack {
                notesRootPage
            }
            .tabItem {
                Label("筆記", systemImage: "note.text")
            }

            NavigationStack {
                goalsRootPage
            }
            .tabItem {
                Label("目標", systemImage: "target")
            }
        }
        .onAppear {
            syncSelection()
            newTodoSubject = selectedSubject
            latestCreatureLine = firebaseClient.isConfigured ? "Firebase 已連線，訊息會同步。" : "找不到 Firebase 設定檔。"
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            loadPhotoAttachment(from: newItem)
        }
        .fileImporter(isPresented: $isAudioImporterPresented, allowedContentTypes: [.mp3, .audio]) { result in
            handleAudioImport(result)
        }
        .fileImporter(isPresented: $isFileImporterPresented, allowedContentTypes: [.item]) { result in
            handleFileImport(result)
        }
        .sheet(isPresented: $isAddTodoPresented) {
            addTodoSheet
        }
        .sheet(isPresented: $isAddNotePresented) {
            addNoteSheet
        }
        .sheet(isPresented: $isAddGoalPresented) {
            addGoalSheet
        }
        .sheet(item: $activeSettingsSection) { section in
            settingsSheet(for: section)
        }
        .overlay(alignment: .top) {
            if let notification {
                SMSBanner(message: notification)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if isFloatingCreatureEnabled {
                FloatingCreatureBubble(creature: creature, message: latestCreatureLine, isActive: isCreatureSMSMode)
                    .padding(.trailing, 14)
                    .padding(.bottom, 64)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .task {
            await firebaseMessageLoop()
        }
    }

    private func rootSurface<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        ZStack {
            LinearGradient(colors: [Color(.systemBackground), Color(.secondarySystemBackground)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            ScrollView {
                content()
                    .padding(16)
                    .padding(.bottom, 96)
            }
        }
        .navigationTitle(title)
        .toolbarTitleDisplayMode(.inline)
    }

    private var homePage: some View {
        VStack(spacing: 18) {
            latestNewsPanel
            todayTodoPanel
            creaturePanel
        }
    }

    private var homeSettingsMenu: some View {
        Menu {
            Button {
                activeSettingsSection = .profile
            } label: {
                Label("個人資訊", systemImage: "person.crop.circle")
            }

            Button {
                activeSettingsSection = .account
            } label: {
                Label("Firebase 登入", systemImage: "person.badge.key.fill")
            }

            Button {
                activeSettingsSection = .language
            } label: {
                Label("語言", systemImage: "globe")
            }

            Button {
                activeSettingsSection = .friends
            } label: {
                Label("朋友名單", systemImage: "person.2.fill")
            }
        } label: {
            Image(systemName: "gearshape.fill")
                .font(.headline)
                .foregroundStyle(.primary)
        }
        .accessibilityLabel("設定")
    }

    @ViewBuilder
    private func settingsSheet(for section: SettingsSection) -> some View {
        NavigationStack {
            Form {
                switch section {
                case .profile:
                    Section("個人資訊") {
                        TextField("顯示名稱", text: $profileName)
                        TextField("學校 / 班級", text: $profileSchool)
                        Text("目前顯示：\(profileName)")
                            .foregroundStyle(.secondary)
                    }
                case .account:
                    Section("Firebase 登入") {
                        if let currentUser {
                            LabeledContent("目前帳號", value: currentUser.username)
                            Text("已連到 Firebase Auth。")
                                .foregroundStyle(.secondary)
                            Button("登出") {
                                self.currentUser = nil
                                authStatus = "已登出"
                                activeSettingsSection = nil
                                showNotification("已登出")
                            }
                        } else {
                            TextField("自訂用戶名稱", text: $authUsername)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                            SecureField("密碼", text: $authPassword)
                            Button("登入") {
                                authenticate(isRegistering: false)
                                activeSettingsSection = nil
                            }
                            .disabled(isAuthFormDisabled)
                            Button("註冊") {
                                authenticate(isRegistering: true)
                                activeSettingsSection = nil
                            }
                            .disabled(isAuthFormDisabled)
                            Text("使用 Firebase Email/Password 模式登入；用戶名稱會轉成 app 內部 email。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                case .language:
                    Section("語言") {
                        Picker("介面語言", selection: $selectedLanguage) {
                            ForEach(languageOptions, id: \.self) { language in
                                Text(language)
                            }
                        }
                    }
                case .friends:
                    Section("新增朋友") {
                        HStack {
                            TextField("朋友名稱", text: $newFriendName)
                            Button("加入") {
                                addFriend()
                            }
                            .disabled(newFriendName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }

                    Section("朋友名單") {
                        ForEach(friends, id: \.self) { friend in
                            Label(friend, systemImage: "person.crop.circle.fill")
                        }
                    }
                }
            }
            .navigationTitle(section.rawValue)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        activeSettingsSection = nil
                    }
                }
            }
        }
    }

    private var latestNewsPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("最新消息", systemImage: "megaphone.fill")
                .font(.headline)

            ForEach(notes.sorted { $0.updatedAt > $1.updatedAt }.prefix(3)) { note in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "sparkle")
                        .foregroundStyle(categoryColor(subject: note.subject, category: note.category))
                        .frame(width: 30, height: 30)
                        .background(categoryColor(subject: note.subject, category: note.category).opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(note.title)
                            .font(.subheadline.weight(.bold))
                        Text("\(note.subject) / \(note.category) · \(note.shareMode)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(10)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var todayTodoPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("今日待辦事項", systemImage: "checklist")
                    .font(.headline)
                Spacer()
                Button {
                    prepareNewTodo()
                    isAddTodoPresented = true
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("新增待辦事項")
            }

            let todayNotes = scheduledNotes(on: Date())
            if todayNotes.isEmpty {
                ContentUnavailableView("今天還沒有待辦", systemImage: "calendar.badge.plus", description: Text("可到行事曆右下角新增待辦事項。"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            } else {
                ForEach(todayNotes) { note in
                    HStack(spacing: 10) {
                        Button {
                            toggleTodoCompletion(note.id)
                        } label: {
                            Image(systemName: completedTodoIDs.contains(note.id) ? "checkmark.square.fill" : "square")
                                .font(.title3)
                                .foregroundStyle(completedTodoIDs.contains(note.id) ? .green : .secondary)
                        }
                        .accessibilityLabel(completedTodoIDs.contains(note.id) ? "標記未完成" : "標記完成")

                        CalendarNotePill(note: note, color: categoryColor(subject: note.subject, category: note.category))
                    }
                }
            }

            let dailyGoals = goals.filter { $0.kind == .daily }
            if dailyGoals.isEmpty == false {
                Divider()
                ForEach(dailyGoals) { goal in
                    HStack(spacing: 10) {
                        Button {
                            toggleGoalCompletion(goal.id)
                        } label: {
                            Image(systemName: goal.isDone ? "checkmark.square.fill" : "square")
                                .font(.title3)
                                .foregroundStyle(goal.isDone ? .green : .secondary)
                        }
                        .accessibilityLabel(goal.isDone ? "標記未完成" : "標記完成")

                        VStack(alignment: .leading, spacing: 4) {
                            Text(goal.title)
                                .font(.subheadline.weight(.bold))
                                .strikethrough(goal.isDone)
                            Text(goal.time, format: .dateTime.hour().minute())
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(10)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var calendarPage: some View {
            ZStack(alignment: .bottomTrailing) {
                rootSurface(title: "行事曆") {
                    VStack(spacing: 18) {
                        calendarPanel
                    }
                }
                .toolbar {
                    // 👇 1. 把 placement 從 .topBarTrailing 改成 .topBarLeading
                    ToolbarItem(placement: .topBarLeading) {
                        NavigationLink {
                            chatContactsPage
                        } label: {
                            HStack(spacing: 4) {
                                // 👇 2. 把箭頭換成對話框 icon，在左邊視覺上會比較合理
                                Image(systemName: "bubble.left.and.bubble.right.fill")
                                Text("聊天")
                            }
                            .font(.subheadline.weight(.semibold))
                        }
                        .accessibilityLabel("進入聊天介面")
                    }
                }

            Button {
                prepareNewTodo()
                isAddTodoPresented = true
            } label: {
                Image(systemName: "plus")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 58, height: 58)
                    .background(.blue, in: Circle())
                    .shadow(color: .black.opacity(0.22), radius: 14, y: 8)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 92)
            .accessibilityLabel("新增待辦事項")
        }
    }

    private var chatContactsPage: some View {
        rootSurface(title: "聊天") {
            VStack(spacing: 18) {
                contactListPanel
            }
        }
    }

    private var contactListPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("通訊錄", systemImage: "person.crop.rectangle.stack.fill")
                    .font(.headline)
                Spacer()
                Text(isConnected ? "ONLINE" : "OFFLINE")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(isConnected ? .green : .secondary)
            }

            ForEach(chatContacts, id: \.self) { contact in
                NavigationLink {
                    chatConversationPage(contact: contact)
                } label: {
                    HStack(spacing: 12) {
                        Circle()
                            .fill(contactColor(contact).opacity(0.18))
                            .frame(width: 46, height: 46)
                            .overlay(
                                Text(String(contact.prefix(1)))
                                    .font(.headline.weight(.bold))
                                    .foregroundStyle(contactColor(contact))
                            )

                        VStack(alignment: .leading, spacing: 4) {
                            Text(contact)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.primary)
                            Text(latestMessagePreview(for: contact))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private func chatConversationPage(contact: String) -> some View {
        rootSurface(title: contact) {
            VStack(spacing: 14) {
                let messages = chatMessages(for: contact)

                if messages.isEmpty {
                    ContentUnavailableView("還沒有聊天記錄", systemImage: "bubble.left.and.bubble.right", description: Text("傳出第一則訊息後，對話會顯示在這裡。"))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                } else {
                    ForEach(messages) { message in
                        ChatBubbleRow(message: message, isMine: message.sender == currentSenderName || message.sender == "我")
                    }
                }

                HStack(spacing: 10) {
                    TextField("傳訊息給 \(contact)", text: $smsDraft)
                        .textFieldStyle(.roundedBorder)
                    Button {
                        sendSMS(to: contact)
                    } label: {
                        Image(systemName: "paperplane.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!isConnected || smsDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(12)
                .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .onAppear {
            smsTarget = contact
        }
    }

    private var notesPage: some View {
        VStack(spacing: 18) {
            subjectOnlyPanel
            noteFilterPanel
            if selectedCategory == "問答區" {
                qaPanel
            }
            noteList
        }
    }

    private var notesRootPage: some View {
        ZStack(alignment: .bottomTrailing) {
            LinearGradient(colors: [Color(.systemBackground), Color(.secondarySystemBackground)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            ScrollView {
                notesPage
                    .padding(16)
                    .padding(.bottom, 112)
            }

            Button {
                prepareNewNote()
                isAddNotePresented = true
            } label: {
                Image(systemName: "plus")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 58, height: 58)
                    .background((currentSubject?.tint ?? .blue), in: Circle())
                    .shadow(color: .black.opacity(0.22), radius: 14, y: 8)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 92)
            .accessibilityLabel("新增筆記")
        }
        .navigationTitle("筆記")
        .toolbarTitleDisplayMode(.inline)
    }

    private var subjectOnlyPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("科目", systemImage: "books.vertical.fill")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(subjects) { subject in
                        Button {
                            selectedSubject = subject.name
                            selectedCategory = "所有筆記"
                            selectNote(notes.first { $0.subject == subject.name })
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: subject.icon)
                                Text(subject.name)
                                    .fontWeight(.semibold)
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 42)
                            .foregroundStyle(selectedSubject == subject.name ? .white : subject.tint)
                            .background(selectedSubject == subject.name ? subject.tint : subject.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var noteFilterPanel: some View {
        HStack(spacing: 8) {
            ForEach(noteFilterOptions, id: \.self) { option in
                Button {
                    selectedCategory = option
                    selectNote(visibleNotesForSelectedFilter.first)
                } label: {
                    Text(option)
                        .font(.caption.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 38)
                }
                .buttonStyle(.bordered)
                .tint(selectedCategory == option ? (currentSubject?.tint ?? .blue) : .gray)
            }
        }
        .padding(12)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var goalsRootPage: some View {
        ZStack(alignment: .bottomTrailing) {
            LinearGradient(colors: [Color(.systemBackground), Color(.secondarySystemBackground)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 18) {
                    goalKindSwitcher
                    goalListPanel
                }
                .padding(16)
                .padding(.bottom, 112)
            }

            Button {
                prepareNewGoal()
                isAddGoalPresented = true
            } label: {
                Image(systemName: "plus")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 58, height: 58)
                    .background(.green, in: Circle())
                    .shadow(color: .black.opacity(0.22), radius: 14, y: 8)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 92)
            .accessibilityLabel("新增目標")
        }
        .navigationTitle("目標")
        .toolbarTitleDisplayMode(.inline)
    }

    private var goalKindSwitcher: some View {
        HStack(spacing: 10) {
            ForEach(GoalKind.allCases) { kind in
                Button {
                    selectedGoalKind = kind
                } label: {
                    Text(kind.rawValue)
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(selectedGoalKind == kind ? .green : .gray)
            }
        }
        .padding(12)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var goalListPanel: some View {
        let visibleGoals = goals.filter { $0.kind == selectedGoalKind }
        return VStack(alignment: .leading, spacing: 12) {
            Label(selectedGoalKind.rawValue, systemImage: selectedGoalKind == .daily ? "sun.max.fill" : "flag.checkered")
                .font(.headline)

            if visibleGoals.isEmpty {
                ContentUnavailableView("還沒有目標", systemImage: "target", description: Text("點右下角加號新增\(selectedGoalKind.rawValue)。"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            } else {
                ForEach(visibleGoals) { goal in
                    GoalRow(goal: goal, weekDayName: weekDayName(goal.weekCheckDay)) {
                        toggleGoalCompletion(goal.id)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var subjectOptionPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("科目筆記", systemImage: "books.vertical.fill")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(subjects) { subject in
                        Button {
                            selectSubject(subject.name, option: selectedCategory)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: subject.icon)
                                Text(subject.name)
                                    .fontWeight(.semibold)
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 42)
                            .foregroundStyle(selectedSubject == subject.name ? .white : subject.tint)
                            .background(selectedSubject == subject.name ? subject.tint : subject.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
            }

            HStack(spacing: 8) {
                ForEach(["私人", "朋友", "公開", "問答區"], id: \.self) { option in
                    Button {
                        selectSubject(selectedSubject, option: option)
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: noteFunctionIcon(for: option))
                                .font(.subheadline.weight(.bold))
                            Text(option)
                                .font(.caption.weight(.bold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 54)
                    }
                    .buttonStyle(.bordered)
                    .tint(selectedCategory == option ? (currentSubject?.tint ?? .blue) : .gray)
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    @ViewBuilder
    private var selectedNotesFunctionPage: some View {
        switch selectedCategory {
        case "朋友":
            friendNotesPanel
        case "公開":
            publicNotesPanel
        case "問答區":
            questionAreaPanel
        default:
            privateNotesPanel
        }
    }

    private var privateNotesPanel: some View {
        VStack(spacing: 18) {
            noteUploadPanel
            noteList
        }
    }

    private var noteUploadPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("上傳筆記", systemImage: "square.and.arrow.up.fill")
                    .font(.headline)
                Spacer()
                Picker("分享", selection: $shareMode) {
                    Text("私人").tag("私人")
                    Text("朋友").tag("群組")
                    Text("公開").tag("所有人")
                }
                .pickerStyle(.menu)
                .onChange(of: shareMode) { _, _ in
                    updateShareSettings()
                }
            }

            editorPanel
            mediaPanel
            sharingPanel
        }
    }

    private var friendNotesPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("\(selectedSubject) / 朋友傳來的筆記", systemImage: "person.2.fill")
                .font(.headline)

            let friendNotes = notes.filter { note in
                note.subject == selectedSubject && (note.category == "朋友" || note.shareMode == "群組")
            }

            if friendNotes.isEmpty {
                ContentUnavailableView("還沒有朋友傳來的筆記", systemImage: "tray", description: Text("朋友分享給你的筆記會出現在這裡。"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            } else {
                ForEach(friendNotes) { note in
                    Button {
                        selectNote(note)
                    } label: {
                        NoteRow(note: note, isSelected: selectedNoteID == note.id)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var publicNotesPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("所有公開筆記", systemImage: "globe.asia.australia.fill")
                .font(.headline)

            let publicNotes = notes.filter { $0.shareMode == "所有人" || $0.category == "公開" }

            if publicNotes.isEmpty {
                ContentUnavailableView("目前沒有公開筆記", systemImage: "globe", description: Text("公開分享的筆記會集中顯示在這裡。"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            } else {
                ForEach(publicNotes) { note in
                    Button {
                        selectNote(note)
                    } label: {
                        NoteRow(note: note, isSelected: selectedNoteID == note.id)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var questionAreaPanel: some View {
        VStack(spacing: 18) {
            qaPanel
            VStack(alignment: .leading, spacing: 12) {
                Label("\(selectedSubject) 問答筆記", systemImage: "questionmark.bubble.fill")
                    .font(.headline)

                let questionNotes = notes.filter { $0.subject == selectedSubject && ($0.category == "問答區" || $0.questions.isEmpty == false) }
                if questionNotes.isEmpty {
                    Text("選擇一則筆記或先建立筆記後，就可以在上方發送問題。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(questionNotes) { note in
                        Button {
                            selectNote(note)
                        } label: {
                            NoteRow(note: note, isSelected: selectedNoteID == note.id)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
        }
    }

    private func noteFunctionIcon(for option: String) -> String {
        switch option {
        case "朋友":
            return "person.2.fill"
        case "公開":
            return "globe.asia.australia.fill"
        case "問答區":
            return "questionmark.bubble.fill"
        default:
            return "lock.fill"
        }
    }

    private var addTodoSheet: some View {
        NavigationStack {
            Form {
                Section("待辦事項") {
                    TextField("標題", text: $newTodoTitle)
                    TextField("內容", text: $newTodoDetail, axis: .vertical)
                    DatePicker("日期與時間", selection: $newTodoDate, displayedComponents: [.date, .hourAndMinute])
                }

                Section("科目") {
                    Picker("科目", selection: $newTodoSubject) {
                        ForEach(subjects) { subject in
                            Text(subject.name).tag(subject.name)
                        }
                    }
                }
            }
            .navigationTitle("新增待辦事項")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        isAddTodoPresented = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("新增") {
                        addTodo()
                    }
                    .disabled(newTodoTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private var addNoteSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    editorPanel
                    scheduleEditorPanel
                    mediaPanel
                    sharingPanel
                }
                .padding(16)
            }
            .navigationTitle("新增筆記")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") {
                        isAddNotePresented = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        if draftTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false &&
                            draftBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
                            saveNote()
                        }
                        isAddNotePresented = false
                    }
                }
            }
        }
    }

    private var addGoalSheet: some View {
        NavigationStack {
            Form {
                Section(selectedGoalKind.rawValue) {
                    TextField("目標名稱", text: $goalTitle)
                    TextField("內容", text: $goalDetail, axis: .vertical)
                }

                if selectedGoalKind == .daily {
                    Section("每天提醒") {
                        DatePicker("時間", selection: $goalTime, displayedComponents: [.hourAndMinute])
                    }
                } else {
                    Section("事件類型") {
                        Picker("類型", selection: $eventGoalScope) {
                            ForEach(EventGoalScope.allCases) { scope in
                                Text(scope.rawValue)
                            }
                        }
                    }

                    if eventGoalScope == .week {
                        Section("週目標確認日") {
                            Picker("確認日", selection: $weekCheckDay) {
                                ForEach(weekdays, id: \.0) { day in
                                    Text(day.1).tag(day.0)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("新增\(selectedGoalKind.rawValue)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        isAddGoalPresented = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("新增") {
                        addGoal()
                    }
                    .disabled(goalTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("整理、共享、互相問答")
                        .font(.title2.weight(.bold))
                    Text("每份筆記都有連結，可開放所有人或指定群組。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    isConnected.toggle()
                    showNotification(isConnected ? "已連線，可以互相簡訊" : "已切換為離線模式")
                } label: {
                    Image(systemName: isConnected ? "antenna.radiowaves.left.and.right" : "wifi.slash")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(isConnected ? .green : .gray, in: RoundedRectangle(cornerRadius: 8))
                }
                .accessibilityLabel(isConnected ? "目前已連線" : "目前離線")
            }

            HStack {
                TextField("新增科目", text: $newSubjectName)
                    .textFieldStyle(.roundedBorder)
                Button {
                    addSubject()
                } label: {
                    Label("新增", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .disabled(newSubjectName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var authPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Firebase 登入", systemImage: "person.crop.circle.badge.checkmark")
                    .font(.headline)
                Spacer()
                Text(currentUser?.username ?? authStatus)
                    .font(.caption.weight(.bold))
                    .foregroundColor(currentUser == nil ? Color.secondary : Color.green)
            }

            if currentUser == nil {
                TextField("自訂用戶名稱", text: $authUsername)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)

                SecureField("密碼", text: $authPassword)
                    .textFieldStyle(.roundedBorder)

                HStack {
                    Button {
                        authenticate(isRegistering: false)
                    } label: {
                        Label("登入", systemImage: "person.fill.checkmark")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isAuthFormDisabled)

                    Button {
                        authenticate(isRegistering: true)
                    } label: {
                        Label("註冊", systemImage: "person.badge.plus")
                    }
                    .buttonStyle(.bordered)
                    .disabled(isAuthFormDisabled)
                }

                HStack {
                    Button {
                        showProviderNotice("Google")
                    } label: {
                        Label("Google", systemImage: "g.circle.fill")
                    }
                    .buttonStyle(.bordered)

                    Button {
                        showProviderNotice("Apple")
                    } label: {
                        Label("Apple", systemImage: "apple.logo")
                    }
                    .buttonStyle(.bordered)
                }

                Text("Google / Apple 需先在 Firebase Console 啟用 provider，iOS 專案再加入對應 Sign-In SDK 與 capability。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                HStack {
                    Label("已連到 Firebase Auth", systemImage: "checkmark.seal.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.green)
                    Spacer()
                    Button("登出") {
                        currentUser = nil
                        authStatus = "已登出"
                        showNotification("已登出")
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var subjectStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(subjects) { subject in
                    Button {
                        selectedSubject = subject.name
                        selectedCategory = subject.categories.first ?? "未分類"
                        selectNote(notes.first { $0.subject == subject.name && $0.category == selectedCategory })
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: subject.icon)
                            Text(subject.name)
                                .fontWeight(.semibold)
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 44)
                        .foregroundStyle(selectedSubject == subject.name ? .white : subject.tint)
                        .background(selectedSubject == subject.name ? subject.tint : subject.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }

    private var categoryPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("科目分類", systemImage: "folder.fill")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(categoriesForSelectedSubject, id: \.self) { category in
                        Button {
                            selectedCategory = category
                            selectNote(notes.first { $0.subject == selectedSubject && $0.category == category })
                        } label: {
                            Text(category)
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 12)
                                .frame(height: 38)
                                .foregroundStyle(selectedCategory == category ? .white : .primary)
                                .background(selectedCategory == category ? .indigo : Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
            }

            HStack {
                TextField("新增這科的分類", text: $newCategoryName)
                    .textFieldStyle(.roundedBorder)
                Button {
                    addCategory()
                } label: {
                    Image(systemName: "folder.badge.plus")
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("新增分類")
                .disabled(newCategoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var editorPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("\(selectedSubject) / \(selectedCategory)", systemImage: "square.and.pencil")
                    .font(.headline)
                Spacer()
                Button {
                    clearDraft()
                } label: {
                    Image(systemName: "doc.badge.plus")
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("建立新筆記")
            }

            TextField("標題", text: $draftTitle)
                .font(.title3.weight(.semibold))
                .textFieldStyle(.roundedBorder)

            TextEditor(text: $draftBody)
                .frame(minHeight: 150)
                .padding(8)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))

            TextField("標籤，用逗號分隔", text: $draftTags)
                .textFieldStyle(.roundedBorder)

            HStack {
                Button {
                    saveNote()
                } label: {
                    Label("儲存備忘錄", systemImage: "tray.and.arrow.down.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(draftTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || draftBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button {
                    summarizeNote()
                } label: {
                    Label("整理重點", systemImage: "wand.and.stars")
                }
                .buttonStyle(.bordered)
                .disabled(draftBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var scheduleEditorPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("加入行事曆", systemImage: "calendar.badge.clock")
                    .font(.headline)
                Spacer()
                Toggle("排程", isOn: $isScheduled)
                    .labelsHidden()
                    .onChange(of: isScheduled) { _, _ in
                        updateSchedule()
                    }
            }

            DatePicker("日期與時間", selection: $scheduledAt, displayedComponents: [.date, .hourAndMinute])
                .datePickerStyle(.compact)
                .disabled(!isScheduled)
                .onChange(of: scheduledAt) { _, _ in
                    updateSchedule()
                }

            HStack(spacing: 8) {
                Circle()
                    .fill(categoryColor(subject: selectedSubject, category: selectedCategory))
                    .frame(width: 12, height: 12)
                Text("\(selectedCategory) 類別顏色")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    isScheduled = true
                    scheduledAt = Date()
                    updateSchedule()
                } label: {
                    Label("設為現在", systemImage: "clock.arrow.circlepath")
                }
                .font(.caption)
                .buttonStyle(.bordered)
            }

            Text(isScheduled ? "這份筆記會出現在月曆與週曆中。" : "開啟排程後，這份筆記會記錄日期與時間。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var calendarPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("筆記行事曆", systemImage: "calendar")
                    .font(.headline)
                Spacer()
                Picker("檢視", selection: $calendarMode) {
                    ForEach(CalendarViewMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 142)
            }

            HStack {
                Button {
                    moveCalendar(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(.bordered)

                Text(calendarTitle)
                    .font(.subheadline.weight(.bold))
                    .frame(maxWidth: .infinity)

                Button {
                    moveCalendar(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                }
                .buttonStyle(.bordered)
            }

            if calendarMode == .month {
                monthCalendarGrid
            } else {
                weekCalendarList
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var monthCalendarGrid: some View {
        let days = daysInVisibleMonth()
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(["日", "一", "二", "三", "四", "五", "六"], id: \.self) { day in
                    Text(day)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 26)
                        .background(Color(.secondarySystemBackground).opacity(0.65))
                        .border(Color.secondary.opacity(0.18), width: 0.5)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 0) {
                ForEach(days, id: \.self) { day in
                    CalendarDayCell(
                        date: day,
                        isCurrentMonth: Calendar.current.isDate(day, equalTo: calendarFocusDate, toGranularity: .month),
                        notes: scheduledNotes(on: day),
                        colorProvider: { subject, category in
                            categoryColor(subject: subject, category: category)
                        }
                    )
                }
            }
        }
    }

    private var weekCalendarList: some View {
        VStack(spacing: 8) {
            ForEach(daysInVisibleWeek(), id: \.self) { day in
                let dayNotes = scheduledNotes(on: day)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(day, format: .dateTime.weekday(.wide).month().day())
                            .font(.subheadline.weight(.bold))
                        Spacer()
                        Text("\(dayNotes.count) 則")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }

                    if dayNotes.isEmpty {
                        Text("沒有排程筆記")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(dayNotes) { note in
                            CalendarNotePill(note: note, color: categoryColor(subject: note.subject, category: note.category))
                        }
                    }
                }
                .padding(10)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    private var mediaPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("照片與 MP3", systemImage: "paperclip")
                .font(.headline)

            HStack {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label("上傳照片", systemImage: "photo.on.rectangle.angled")
                }
                .buttonStyle(.borderedProminent)

                Button {
                    isAudioImporterPresented = true
                } label: {
                    Label("上傳 MP3", systemImage: "waveform")
                }
                .buttonStyle(.bordered)

                Button {
                    isFileImporterPresented = true
                } label: {
                    Label("上傳檔案", systemImage: "doc.badge.plus")
                }
                .buttonStyle(.bordered)
            }

            if draftAttachments.isEmpty {
                Text("照片會顯示縮圖，MP3 與檔案會加入附件列。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 10)], spacing: 10) {
                    ForEach(draftAttachments) { attachment in
                        AttachmentTile(attachment: attachment) {
                            removeAttachment(attachment.id)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var sharingPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("筆記網址與共享設定", systemImage: "link")
                .font(.headline)

            if let selectedNote {
                HStack(spacing: 10) {
                    Text(selectedNote.shareURL)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .padding(.horizontal, 10)
                        .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))

                    Button {
                        showNotification("已複製筆記網址")
                    } label: {
                        Image(systemName: "doc.on.doc.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("複製網址")
                }
            } else {
                Text("儲存或選擇筆記後，這裡會產生專屬網址。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Picker("共享方式", selection: $shareMode) {
                ForEach(shareModes, id: \.self) { mode in
                    Text(mode)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: shareMode) { _, _ in
                updateShareSettings()
            }

            if shareMode == "群組" {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
                    ForEach(groupOptions, id: \.self) { group in
                        Button {
                            toggleGroup(group)
                        } label: {
                            Label(group, systemImage: selectedGroups.contains(group) ? "checkmark.circle.fill" : "circle")
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(selectedGroups.contains(group) ? .green : .gray)
                    }
                }
            }

            HStack {
                Text("目前：\(shareSummary)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    shareSelectedNote()
                } label: {
                    Label("送出共享", systemImage: "arrow.up.message.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedNoteID == nil)
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var qaPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("問題與回覆", systemImage: "questionmark.bubble.fill")
                .font(.headline)

            HStack {
                TextField("對這份筆記提問", text: $questionDraft)
                    .textFieldStyle(.roundedBorder)
                Button {
                    addQuestion()
                } label: {
                    Image(systemName: "plus.message.fill")
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("新增問題")
                .disabled(selectedNoteID == nil || questionDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            if let selectedNote, selectedNote.questions.isEmpty == false {
                ForEach(selectedNote.questions) { thread in
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(thread.asker)：\(thread.question)")
                            .font(.subheadline.weight(.semibold))
                        ForEach(thread.replies) { reply in
                            Text("\(reply.author)：\(reply.text)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.leading, 10)
                        }

                        if replyTargetID == thread.id {
                            HStack {
                                TextField("輸入回覆", text: $replyDraft)
                                    .textFieldStyle(.roundedBorder)
                                Button("回覆") {
                                    addReply(to: thread.id)
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(replyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            }
                        } else {
                            Button {
                                replyTargetID = thread.id
                                replyDraft = ""
                            } label: {
                                Label("回覆", systemImage: "arrowshape.turn.up.left.fill")
                            }
                            .font(.caption)
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding(12)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
                }
            } else {
                Text("還沒有問題。共享後，同學可以在這裡針對筆記留言。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var connectedSMSPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("連線簡訊", systemImage: "message.fill")
                    .font(.headline)
                Spacer()
                Toggle("生物模式", isOn: $isCreatureSMSMode)
                    .font(.caption.weight(.semibold))
                    .labelsHidden()
                Image(systemName: isCreatureSMSMode ? "bubble.left.and.bubble.right.fill" : "bubble.left")
                    .foregroundStyle(isCreatureSMSMode ? .pink : .secondary)
                Text(isConnected ? "ONLINE" : "OFFLINE")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(isConnected ? .green : .secondary)
            }

            Toggle("常駐浮動生物", isOn: $isFloatingCreatureEnabled)
                .font(.subheadline)

            Text("iOS 不允許一般 app 在離開畫面後覆蓋顯示 UI；這裡會在 app 內常駐，切回 app 後仍保持顯示。")
                .font(.caption)
                .foregroundStyle(.secondary)

            Picker("收件對象", selection: $smsTarget) {
                ForEach(["所有人"] + groupOptions, id: \.self) { target in
                    Text(target)
                }
            }
            .pickerStyle(.menu)

            HStack {
                TextField("傳一則簡訊給大家", text: $smsDraft)
                    .textFieldStyle(.roundedBorder)
                Button {
                    sendSMS()
                } label: {
                    Image(systemName: "paperplane.fill")
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("傳送簡訊")
                .disabled(!isConnected || smsDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            ForEach(smsMessages.prefix(4)) { message in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: message.sender == "我" ? "person.crop.circle.fill" : "person.2.circle.fill")
                        .foregroundStyle(message.sender == "我" ? .blue : .green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(message.sender) → \(message.target)")
                            .font(.caption.weight(.bold))
                        Text(message.text)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(10)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var creaturePanel: some View {
        HStack(spacing: 16) {
            AnimatedCreatureView(creature: creature)
                .frame(width: 110, height: 110)

            VStack(alignment: .leading, spacing: 8) {
                Text(creature.name)
                    .font(.headline)
                Text("\(creature.species) · \(creature.mood)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button {
                    generateCreature()
                } label: {
                    Label("產生小圖生物", systemImage: "dice.fill")
                }
                .buttonStyle(.borderedProminent)
            }
            Spacer()
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var noteList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(selectedSubject) / \(selectedCategory) 筆記")
                .font(.headline)

            if visibleNotesForSelectedFilter.isEmpty {
                ContentUnavailableView("這裡還沒有筆記", systemImage: "note.text.badge.plus", description: Text("點右下角加號新增筆記、照片、音訊或檔案。"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            } else {
                ForEach(visibleNotesForSelectedFilter) { note in
                    Button {
                        selectNote(note)
                    } label: {
                        NoteRow(note: note, isSelected: selectedNoteID == note.id)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var shareSummary: String {
        if shareMode == "所有人" {
            return "所有人可用網址查看"
        }
        if shareMode == "私人" {
            return "只有自己可查看"
        }
        return selectedGroups.isEmpty ? "尚未選擇群組" : selectedGroups.sorted().joined(separator: "、")
    }

    private var calendarTitle: String {
        if calendarMode == .month {
            return calendarFocusDate.formatted(.dateTime.year().month(.wide))
        }
        let days = daysInVisibleWeek()
        guard let first = days.first, let last = days.last else {
            return calendarFocusDate.formatted(.dateTime.month().day())
        }
        return "\(first.formatted(.dateTime.month().day())) - \(last.formatted(.dateTime.month().day()))"
    }

    private func latestMessagePreview(for contact: String) -> String {
        guard let message = smsMessages.first(where: { $0.sender == contact || $0.target == contact }) else {
            return "點一下選擇這位聯絡人"
        }
        return message.text
    }

    private func chatMessages(for contact: String) -> [SMSMessage] {
        smsMessages
            .filter { message in
                message.sender == contact ||
                message.target == contact ||
                (message.sender == currentSenderName && message.target == contact)
            }
            .sorted { $0.time < $1.time }
    }

    private func contactColor(_ contact: String) -> Color {
        let palette: [Color] = [.blue, .green, .orange, .purple, .teal, .pink, .indigo]
        let index = abs(contact.unicodeScalars.map { Int($0.value) }.reduce(0, +)) % palette.count
        return palette[index]
    }

    private func weekDayName(_ value: Int?) -> String {
        guard let value else { return "" }
        return weekdays.first { $0.0 == value }?.1 ?? ""
    }

    private func syncSelection() {
        if let subject = currentSubject, subject.categories.contains(selectedCategory) == false {
            selectedCategory = subject.categories.first ?? "未分類"
        }
        if selectedNoteID == nil {
            selectNote(filteredNotes.first)
        }
    }

    private func selectSubject(_ subjectName: String, option: String) {
        selectedSubject = subjectName
        selectedCategory = option
        switch option {
        case "私人":
            shareMode = "私人"
        case "公開":
            shareMode = "所有人"
        case "朋友":
            shareMode = "群組"
            selectedGroups = ["班群"]
        default:
            break
        }
        selectNote(notes.first { $0.subject == subjectName && $0.category == option })
    }

    private func prepareNewTodo() {
        newTodoTitle = ""
        newTodoDetail = ""
        newTodoSubject = selectedSubject
        newTodoDate = Date()
    }

    private func addTodo() {
        let title = newTodoTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let detail = newTodoDetail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }

        let note = MemoNote(
            subject: newTodoSubject,
            category: "私人",
            title: title,
            body: detail.isEmpty ? "待辦事項" : detail,
            tags: ["待辦"],
            updatedAt: .now,
            shareMode: "私人",
            sharedGroups: [],
            questions: [],
            attachments: [],
            scheduledAt: newTodoDate
        )
        notes.insert(note, at: 0)
        selectedSubject = newTodoSubject
        selectedCategory = "私人"
        selectNote(note)
        calendarFocusDate = newTodoDate
        isAddTodoPresented = false
        showNotification("已新增待辦事項")
    }

    private func toggleTodoCompletion(_ id: UUID) {
        if completedTodoIDs.contains(id) {
            completedTodoIDs.remove(id)
        } else {
            completedTodoIDs.insert(id)
        }
    }

    private func prepareNewGoal() {
        goalTitle = ""
        goalDetail = ""
        goalTime = Date()
        eventGoalScope = .achievement
        weekCheckDay = 2
    }

    private func addGoal() {
        let title = goalTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let detail = goalDetail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }

        goals.insert(
            StudyGoal(
                kind: selectedGoalKind,
                title: title,
                detail: detail,
                time: goalTime,
                eventScope: selectedGoalKind == .event ? eventGoalScope : nil,
                weekCheckDay: selectedGoalKind == .event && eventGoalScope == .week ? weekCheckDay : nil,
                isDone: false
            ),
            at: 0
        )
        isAddGoalPresented = false
        showNotification("已新增\(selectedGoalKind.rawValue)")
    }

    private func toggleGoalCompletion(_ id: UUID) {
        guard let index = goals.firstIndex(where: { $0.id == id }) else { return }
        goals[index].isDone.toggle()
    }

    private func addFriend() {
        let trimmed = newFriendName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, friends.contains(trimmed) == false else { return }
        friends.append(trimmed)
        smsTarget = trimmed
        newFriendName = ""
        showNotification("已新增朋友：\(trimmed)")
    }

    private func addSubject() {
        let trimmed = newSubjectName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, subjects.contains(where: { $0.name == trimmed }) == false else { return }
        let colors: [Color] = [.cyan, .pink, .brown, .indigo, .red]
        let icons = ["book.closed.fill", "pencil.and.outline", "brain.head.profile", "atom", "paintpalette.fill"]
        subjects.append(StudySubject(name: trimmed, icon: icons.randomElement() ?? "book.fill", tint: colors.randomElement() ?? .blue, categories: ["私人", "朋友", "公開", "問答區"]))
        selectedSubject = trimmed
        selectedCategory = "私人"
        newSubjectName = ""
        clearDraft()
        showNotification("已新增「\(trimmed)」科目")
    }

    private func addCategory() {
        let trimmed = newCategoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = subjects.firstIndex(where: { $0.name == selectedSubject }) else { return }
        guard subjects[index].categories.contains(trimmed) == false else { return }
        subjects[index].categories.append(trimmed)
        selectedCategory = trimmed
        newCategoryName = ""
        clearDraft()
        showNotification("已新增「\(selectedSubject) / \(trimmed)」分類")
    }

    private func clearDraft() {
        selectedNoteID = nil
        draftTitle = ""
        draftBody = ""
        draftTags = ""
        draftAttachments = []
        isScheduled = false
        scheduledAt = Date()
        shareMode = "所有人"
        selectedGroups = []
        questionDraft = ""
        replyDraft = ""
        replyTargetID = nil
    }

    private func selectNote(_ note: MemoNote?) {
        selectedNoteID = note?.id
        draftTitle = note?.title ?? ""
        draftBody = note?.body ?? ""
        draftTags = note?.tags.joined(separator: ", ") ?? ""
        draftAttachments = note?.attachments ?? []
        isScheduled = note?.scheduledAt != nil
        scheduledAt = note?.scheduledAt ?? Date()
        shareMode = note?.shareMode ?? "所有人"
        selectedGroups = Set(note?.sharedGroups ?? [])
        questionDraft = ""
        replyDraft = ""
        replyTargetID = nil
    }

    private func saveNote() {
        let tags = draftTags
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if let selectedNoteID, let index = notes.firstIndex(where: { $0.id == selectedNoteID }) {
            notes[index].subject = selectedSubject
            notes[index].category = selectedCategory
            notes[index].title = draftTitle
            notes[index].body = draftBody
            notes[index].tags = tags
            notes[index].attachments = draftAttachments
            notes[index].scheduledAt = isScheduled ? scheduledAt : nil
            notes[index].shareMode = shareMode
            notes[index].sharedGroups = shareMode == "群組" ? selectedGroups.sorted() : []
            notes[index].updatedAt = .now
            showNotification("「\(draftTitle)」已更新")
        } else {
            let note = MemoNote(
                subject: selectedSubject,
                category: selectedCategory,
                title: draftTitle,
                body: draftBody,
                tags: tags,
                updatedAt: .now,
                shareMode: shareMode,
                sharedGroups: shareMode == "群組" ? selectedGroups.sorted() : [],
                questions: [],
                attachments: draftAttachments,
                scheduledAt: isScheduled ? scheduledAt : nil
            )
            notes.insert(note, at: 0)
            selectNote(note)
            showNotification("已儲存新備忘錄並產生網址")
        }
    }

    private func summarizeNote() {
        let firstSentence = draftBody
            .split(whereSeparator: { "。.!?\n".contains($0) })
            .first
            .map(String.init) ?? draftBody
        draftBody = "重點：\(firstSentence)\n\n\(draftBody)"
        showNotification("已替你整理一段重點")
    }

    private func updateShareSettings() {
        guard let selectedNoteID, let index = notes.firstIndex(where: { $0.id == selectedNoteID }) else { return }
        notes[index].shareMode = shareMode
        notes[index].sharedGroups = shareMode == "群組" ? selectedGroups.sorted() : []
        notes[index].updatedAt = .now
    }

    private func toggleGroup(_ group: String) {
        if selectedGroups.contains(group) {
            selectedGroups.remove(group)
        } else {
            selectedGroups.insert(group)
        }
        updateShareSettings()
    }

    private func shareSelectedNote() {
        guard let selectedNoteID, let index = notes.firstIndex(where: { $0.id == selectedNoteID }) else { return }
        notes[index].shareMode = shareMode
        notes[index].sharedGroups = shareMode == "群組" ? selectedGroups.sorted() : []
        notes[index].attachments = draftAttachments
        notes[index].updatedAt = .now

        let target = shareMode == "所有人" ? "所有人" : shareSummary
        let sharedText = "「\(notes[index].title)」已共享：\(notes[index].shareURL)"
        smsMessages.insert(SMSMessage(sender: "系統", target: target, text: sharedText, time: .now), at: 0)
        latestCreatureLine = sharedText
        Task {
            await firebaseClient.pushSharedNote(id: notes[index].id.uuidString, title: notes[index].title, url: notes[index].shareURL, target: target)
            await firebaseClient.pushSMS(sender: "系統", target: target, text: sharedText)
        }
        showNotification("已共享「\(notes[index].title)」給\(target)")
    }

    private func authenticate(isRegistering: Bool) {
        let username = authUsername.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !username.isEmpty, authPassword.count >= 6 else {
            showNotification("請輸入用戶名稱與至少 6 字元密碼")
            return
        }

        isAuthLoading = true
        authStatus = isRegistering ? "註冊中..." : "登入中..."
        Task {
            do {
                let user = isRegistering
                    ? try await firebaseClient.register(username: username, password: authPassword)
                    : try await firebaseClient.signIn(username: username, password: authPassword)
                await MainActor.run {
                    currentUser = user
                    authPassword = ""
                    authStatus = "已登入"
                    latestCreatureLine = "\(user.username) 已登入，訊息會用你的名字送出。"
                    isAuthLoading = false
                    showNotification(isRegistering ? "註冊成功：\(user.username)" : "登入成功：\(user.username)")
                }
            } catch {
                await MainActor.run {
                    authStatus = error.localizedDescription
                    isAuthLoading = false
                    showNotification(error.localizedDescription)
                }
            }
        }
    }

    private func showProviderNotice(_ provider: String) {
        showNotification("\(provider) 登入需要在 Firebase Console 啟用 provider")
        latestCreatureLine = "\(provider) 登入入口已保留，下一步要加入 provider SDK 與 Firebase Console 設定。"
    }

    private func addQuestion() {
        guard let selectedNoteID, let index = notes.firstIndex(where: { $0.id == selectedNoteID }) else { return }
        let question = questionDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        notes[index].questions.insert(QuestionThread(asker: currentSenderName, question: question, replies: []), at: 0)
        Task {
            await firebaseClient.pushQuestion(noteID: notes[index].id.uuidString, asker: currentSenderName, question: question)
        }
        questionDraft = ""
        showNotification("已新增問題")
    }

    private func addReply(to threadID: UUID) {
        guard let selectedNoteID, let noteIndex = notes.firstIndex(where: { $0.id == selectedNoteID }) else { return }
        guard let threadIndex = notes[noteIndex].questions.firstIndex(where: { $0.id == threadID }) else { return }
        let reply = replyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !reply.isEmpty else { return }
        notes[noteIndex].questions[threadIndex].replies.append(Reply(author: currentSenderName, text: reply))
        Task {
            await firebaseClient.pushReply(noteID: notes[noteIndex].id.uuidString, questionID: threadID.uuidString, author: currentSenderName, text: reply)
        }
        replyDraft = ""
        replyTargetID = nil
        showNotification("已送出回覆")
    }

    private func sendSMS() {
        let text = smsDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isConnected, !text.isEmpty else { return }
        smsMessages.insert(SMSMessage(sender: currentSenderName, target: smsTarget, text: text, time: .now), at: 0)
        if isCreatureSMSMode {
            latestCreatureLine = text
        }
        Task {
            await firebaseClient.pushSMS(sender: currentSenderName, target: smsTarget, text: text)
        }
        smsDraft = ""
        showNotification("已傳送簡訊給\(smsTarget)")
    }

    private func sendSMS(to contact: String) {
        smsTarget = contact
        sendSMS()
    }

    private func firebaseMessageLoop() async {
        guard firebaseClient.isConfigured else { return }

        await refreshFirebaseMessages()
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(4))
            await refreshFirebaseMessages()
        }
    }

    private func refreshFirebaseMessages() async {
        let remoteMessages = await firebaseClient.fetchSMSMessages()
        guard remoteMessages.isEmpty == false else { return }

        await MainActor.run {
            var seen = Set<String>()
            let merged = (remoteMessages + smsMessages).filter { message in
                let key = "\(message.sender)|\(message.target)|\(message.text)"
                if seen.contains(key) {
                    return false
                }
                seen.insert(key)
                return true
            }
            smsMessages = Array(merged.prefix(20))
            if isCreatureSMSMode, let newest = smsMessages.first {
                latestCreatureLine = newest.text
            }
        }
    }

    private func loadPhotoAttachment(from item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self) {
                await MainActor.run {
                    draftAttachments.append(MediaAttachment(kind: .photo, name: "照片 \(draftAttachments.filter { $0.kind == .photo }.count + 1)", imageData: data))
                    saveAttachmentsToSelectedNote()
                    selectedPhotoItem = nil
                    showNotification("已加入照片附件")
                }
            }
        }
    }

    private func handleAudioImport(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else {
            showNotification("MP3 上傳失敗")
            return
        }
        draftAttachments.append(MediaAttachment(kind: .audio, name: url.lastPathComponent, imageData: nil))
        saveAttachmentsToSelectedNote()
        showNotification("已加入 MP3：\(url.lastPathComponent)")
    }

    private func handleFileImport(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else {
            showNotification("檔案上傳失敗")
            return
        }
        draftAttachments.append(MediaAttachment(kind: .file, name: url.lastPathComponent, imageData: nil))
        saveAttachmentsToSelectedNote()
        showNotification("已加入檔案：\(url.lastPathComponent)")
    }

    private func removeAttachment(_ id: UUID) {
        draftAttachments.removeAll { $0.id == id }
        saveAttachmentsToSelectedNote()
        showNotification("已移除附件")
    }

    private func saveAttachmentsToSelectedNote() {
        guard let selectedNoteID, let index = notes.firstIndex(where: { $0.id == selectedNoteID }) else { return }
        notes[index].attachments = draftAttachments
        notes[index].updatedAt = .now
    }

    private func prepareNewNote() {
        selectedCategory = "私人"
        clearDraft()
        shareMode = "私人"
    }

    private func updateSchedule() {
        guard let selectedNoteID, let index = notes.firstIndex(where: { $0.id == selectedNoteID }) else { return }
        notes[index].scheduledAt = isScheduled ? scheduledAt : nil
        notes[index].updatedAt = .now
    }

    private func moveCalendar(by value: Int) {
        let component: Calendar.Component = calendarMode == .month ? .month : .weekOfYear
        calendarFocusDate = Calendar.current.date(byAdding: component, value: value, to: calendarFocusDate) ?? calendarFocusDate
    }

    private func scheduledNotes(on date: Date) -> [MemoNote] {
        notes
            .filter { note in
                guard let scheduledAt = note.scheduledAt else { return false }
                return Calendar.current.isDate(scheduledAt, inSameDayAs: date)
            }
            .sorted { ($0.scheduledAt ?? .distantFuture) < ($1.scheduledAt ?? .distantFuture) }
    }

    private func daysInVisibleWeek() -> [Date] {
        let calendar = Calendar.current
        let interval = calendar.dateInterval(of: .weekOfYear, for: calendarFocusDate)
        let start = interval?.start ?? calendarFocusDate
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private func daysInVisibleMonth() -> [Date] {
        let calendar = Calendar.current
        guard
            let monthInterval = calendar.dateInterval(of: .month, for: calendarFocusDate),
            let firstWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.start)
        else {
            return []
        }

        let monthEnd = calendar.date(byAdding: .second, value: -1, to: monthInterval.end) ?? monthInterval.end
        let lastWeekEnd = calendar.dateInterval(of: .weekOfMonth, for: monthEnd)?.end ?? monthInterval.end
        var days: [Date] = []
        var current = firstWeek.start

        while current < lastWeekEnd {
            days.append(current)
            current = calendar.date(byAdding: .day, value: 1, to: current) ?? lastWeekEnd
        }
        return days
    }

    private func categoryColor(subject: String, category: String) -> Color {
        let palette: [Color] = [.blue, .green, .orange, .purple, .teal, .pink, .indigo, .red, .cyan]
        let key = "\(subject)-\(category)"
        let index = abs(key.unicodeScalars.map { Int($0.value) }.reduce(0, +)) % palette.count
        return palette[index]
    }

    private func generateCreature() {
        let names = ["MemoMori", "QuizBibi", "NoteNunu", "InkKoko", "PageLili"]
        let species = ["筆記芽", "公式兔", "單字雲", "星塵菇", "索引寶"]
        let moods = ["專注", "開心", "醒腦", "衝刺", "靈感滿格"]
        let colors: [Color] = [.mint, .cyan, .yellow, .pink, .orange, .green]
        let accents: [Color] = [.indigo, .purple, .red, .blue, .teal]
        let accessories = ["sparkles", "graduationcap.fill", "bookmark.fill", "bolt.fill", "heart.fill"]

        creature = StudyCreature(
            name: names.randomElement() ?? "MemoMori",
            species: species.randomElement() ?? "筆記芽",
            mood: moods.randomElement() ?? "專注",
            color: colors.randomElement() ?? .mint,
            accent: accents.randomElement() ?? .purple,
            accessory: accessories.randomElement() ?? "sparkles"
        )
        showNotification("新的小圖生物已生成：\(creature.name)")
    }

    private func showNotification(_ message: String) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
            notification = message
        }
        Task {
            try? await Task.sleep(for: .seconds(3))
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.2)) {
                    notification = nil
                }
            }
        }
    }
}

struct NoteRow: View {
    var note: MemoNote
    var isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(note.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("\(note.category) · \(note.shareMode)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? .green : .secondary)
            }

            Text(note.body)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            Text(note.shareURL)
                .font(.caption2.monospaced())
                .foregroundStyle(.blue)
                .lineLimit(1)

            if note.attachments.isEmpty == false {
                Label("\(note.attachments.filter { $0.kind == .photo }.count) 張照片 · \(note.attachments.filter { $0.kind == .audio }.count) 個 MP3 · \(note.attachments.filter { $0.kind == .file }.count) 個檔案", systemImage: "paperclip")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let scheduledAt = note.scheduledAt {
                Label(scheduledAt.formatted(.dateTime.month().day().hour().minute()), systemImage: "calendar.badge.clock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                ForEach(note.tags, id: \.self) { tag in
                    Text(tag)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.blue.opacity(0.12), in: Capsule())
                }
                Spacer()
                if note.sharedGroups.isEmpty == false {
                    Label(note.sharedGroups.joined(separator: "、"), systemImage: "person.2.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .background(isSelected ? Color.green.opacity(0.10) : Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? Color.green.opacity(0.55) : Color.clear, lineWidth: 1)
        )
    }
}

struct ChatBubbleRow: View {
    var message: SMSMessage
    var isMine: Bool

    var body: some View {
        HStack {
            if isMine {
                Spacer(minLength: 42)
            }

            VStack(alignment: isMine ? .trailing : .leading, spacing: 5) {
                Text(isMine ? "我" : message.sender)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Text(message.text)
                    .font(.subheadline)
                    .foregroundStyle(isMine ? .white : .primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(isMine ? Color.blue : Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
                Text(message.time, format: .dateTime.hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if !isMine {
                Spacer(minLength: 42)
            }
        }
    }
}

struct GoalRow: View {
    var goal: StudyGoal
    var weekDayName: String
    var onToggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Button(action: onToggle) {
                Image(systemName: goal.isDone ? "checkmark.square.fill" : "square")
                    .font(.title3)
                    .foregroundStyle(goal.isDone ? .green : .secondary)
            }
            .accessibilityLabel(goal.isDone ? "標記未完成" : "標記完成")

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(goal.title)
                        .font(.subheadline.weight(.bold))
                        .strikethrough(goal.isDone)
                    Spacer()
                    Text(goal.kind.rawValue)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                if goal.detail.isEmpty == false {
                    Text(goal.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if goal.kind == .daily {
                    Label(goal.time.formatted(.dateTime.hour().minute()), systemImage: "clock.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if let scope = goal.eventScope {
                    let suffix = scope == .week && weekDayName.isEmpty == false ? " · \(weekDayName)確認" : ""
                    Label("\(scope.rawValue)\(suffix)", systemImage: scope == .week ? "calendar.badge.checkmark" : "flag.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct CalendarDayCell: View {
    var date: Date
    var isCurrentMonth: Bool
    var notes: [MemoNote]
    var colorProvider: (String, String) -> Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 2) {
                Text(date, format: .dateTime.day())
                    .font(.caption2.weight(.bold))
                    .foregroundColor(isCurrentMonth ? Color.primary : Color.secondary.opacity(0.55))
                Spacer(minLength: 0)
                if notes.isEmpty == false {
                    Text("\(notes.count)")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                ForEach(notes.prefix(4)) { note in
                    HStack(spacing: 2) {
                        RoundedRectangle(cornerRadius: 1)
                            .fill(colorProvider(note.subject, note.category))
                            .frame(width: 3, height: 15)
                        VStack(alignment: .leading, spacing: 0) {
                            if let scheduledAt = note.scheduledAt {
                                Text(scheduledAt, format: .dateTime.hour().minute())
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(.secondary)
                            }
                            Text(note.title)
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundColor(.primary)
                        }
                        .lineLimit(1)
                    }
                }
                if notes.count > 4 {
                    Text("+\(notes.count - 4) 則")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(3)
        .frame(minHeight: 92, alignment: .topLeading)
        .background(Calendar.current.isDateInToday(date) ? Color.yellow.opacity(0.14) : Color(.systemBackground))
        .border(Color.secondary.opacity(0.18), width: 0.5)
    }
}

struct CalendarNotePill: View {
    var note: MemoNote
    var color: Color

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 5)
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(note.title)
                        .font(.caption.weight(.bold))
                    Spacer()
                    if let scheduledAt = note.scheduledAt {
                        Text(scheduledAt, format: .dateTime.hour().minute())
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                Text("\(note.subject) / \(note.category)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(8)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct AttachmentTile: View {
    var attachment: MediaAttachment
    var onRemove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                attachmentPreview
                    .frame(height: 92)
                    .frame(maxWidth: .infinity)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                Button(action: onRemove) {
                    Image(systemName: "xmark.circle.fill")
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, .black.opacity(0.55))
                }
                .padding(6)
                .accessibilityLabel("移除附件")
            }

            Text(attachment.name)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
        }
        .padding(8)
        .background(Color(.secondarySystemBackground).opacity(0.65), in: RoundedRectangle(cornerRadius: 8))
    }

    @ViewBuilder
    private var attachmentPreview: some View {
        if attachment.kind == .photo, let data = attachment.imageData, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else if attachment.kind == .audio {
            VStack(spacing: 8) {
                Image(systemName: "waveform.circle.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.indigo)
                Text("MP3")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "doc.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.teal)
                Text("檔案")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct AnimatedCreatureView: View {
    var creature: StudyCreature
    @State private var isBouncing = false

    var body: some View {
        CreatureView(creature: creature)
            .scaleEffect(isBouncing ? 1.04 : 0.98)
            .offset(y: isBouncing ? -4 : 4)
            .animation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true), value: isBouncing)
            .onAppear {
                isBouncing = true
            }
    }
}

struct FloatingCreatureBubble: View {
    var creature: StudyCreature
    var message: String
    var isActive: Bool

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if isActive {
                Text(message)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(3)
                    .padding(10)
                    .frame(maxWidth: 210, alignment: .leading)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                    .shadow(color: .black.opacity(0.14), radius: 10, y: 5)
            }

            AnimatedCreatureView(creature: creature)
                .frame(width: 76, height: 76)
                .padding(6)
                .background(Color(.systemBackground).opacity(0.86), in: RoundedRectangle(cornerRadius: 8))
                .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
        }
        .accessibilityLabel("常駐生物簡訊：\(message)")
    }
}

struct CreatureView: View {
    var creature: StudyCreature

    var body: some View {
        ZStack {
            Circle()
                .fill(creature.color.opacity(0.28))
                .frame(width: 108, height: 108)

            Capsule()
                .fill(creature.color)
                .frame(width: 74, height: 84)
                .overlay(
                    Capsule()
                        .stroke(.white.opacity(0.8), lineWidth: 3)
                )
                .shadow(color: creature.color.opacity(0.35), radius: 10, y: 6)

            HStack(spacing: 18) {
                Circle().fill(.black).frame(width: 8, height: 8)
                Circle().fill(.black).frame(width: 8, height: 8)
            }
            .offset(y: -8)

            Capsule()
                .fill(creature.accent.opacity(0.75))
                .frame(width: 28, height: 9)
                .offset(y: 16)

            Image(systemName: creature.accessory)
                .font(.title3)
                .foregroundStyle(creature.accent)
                .offset(x: 28, y: -38)

            HStack(spacing: 50) {
                Capsule().fill(creature.accent).frame(width: 12, height: 28).rotationEffect(.degrees(-24))
                Capsule().fill(creature.accent).frame(width: 12, height: 28).rotationEffect(.degrees(24))
            }
            .offset(y: 20)
        }
        .accessibilityLabel("\(creature.name)，\(creature.species)，心情\(creature.mood)")
    }
}

struct SMSBanner: View {
    var message: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "message.fill")
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(.green, in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text("簡訊通知")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Text(message)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
            }
            Spacer()
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .padding(.horizontal, 12)
        .shadow(color: .black.opacity(0.18), radius: 14, y: 8)
    }
}

#Preview {
    ContentView() // 👈 這裡是你現在的畫面名稱
        .environmentObject(PentionAuthStore.previewSignedIn) // ✨ 把它加上去！
}
