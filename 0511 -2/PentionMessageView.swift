// PentionMessageView.swift
// 最新升級版 - 新增連結上傳、任務指派群組成員、任務與資源列表切換

import SwiftUI
import PhotosUI
import UniformTypeIdentifiers // 支援 FileImporter (檔案總管)

// MARK: - 資料模型
struct PentionChatGroup: Identifiable {
    let id = UUID()
    let name: String
    let icon: String
    let color: Color
    let members: [GroupMember]
}

struct GroupMember: Identifiable {
    let id = UUID()
    let name: String
    let role: String
}

struct PentionChatMessage: Identifiable {
    let id = UUID()
    var text: String
    let sender: String
    let timestamp: Date
    let isCurrentUser: Bool
    var isEdited: Bool = false
}

struct PentionTask: Identifiable {
    let id = UUID()
    var title: String
    var description: String
    var assignee: String
    var deadline: Date
    var isCompleted: Bool = false
    var linkedResourceSetId: UUID?
    var threadMessages: [PentionChatMessage] = []
}

struct ResourceItem: Identifiable {
    let id = UUID()
    let type: ResourceType
    let name: String
    let url: String?
    let uploadDate: Date
    var photoItem: PhotosPickerItem? = nil
}

enum ResourceType: String, CaseIterable {
    case photo = "照片", video = "影片", audio = "音訊", file = "檔案", link = "連結"
    
    var icon: String {
        switch self {
        case .photo: return "photo.fill"
        case .video: return "video.fill"
        case .audio: return "music.note"
        case .file: return "doc.fill"
        case .link: return "link"
        }
    }
    
    var color: Color {
        switch self {
        case .photo: return .blue
        case .video: return .red
        case .audio: return .purple
        case .file: return .orange
        case .link: return .green
        }
    }
}

struct ResourceSet: Identifiable {
    let id = UUID()
    var title: String
    var resources: [ResourceItem] = []
    var linkedTaskId: UUID?
    var threadMessages: [PentionChatMessage] = []
    
    var photoCount: Int { resources.filter { $0.type == .photo }.count }
    var videoCount: Int { resources.filter { $0.type == .video }.count }
    var audioCount: Int { resources.filter { $0.type == .audio }.count }
    var fileCount: Int { resources.filter { $0.type == .file }.count }
    var linkCount: Int { resources.filter { $0.type == .link }.count }
}

enum GroupCategory: String, CaseIterable {
    case all = "全部"
    case group = "群組"
    case friends = "朋友"
    case personal = "個人"
}

// 新增：用來切換聊天室下方的顯示模式
enum ChatViewMode: String, CaseIterable {
    case all = "全部"
    case tasks = "任務"
    case resources = "資源"
}

// MARK: - 主畫面
struct PentionMessageView: View {
    @State private var selectedGroup: PentionChatGroup? = nil
    @State private var isCalendarExpanded: Bool = false
    @State private var selectedDate: Date = Date()
    @State private var inputText: String = ""
    @State private var editingMessageId: UUID? = nil
    @State private var selectedCategory: GroupCategory = .all
    
    // 新增：視圖切換狀態
    @State private var currentViewMode: ChatViewMode = .all
    
    @State private var tasks: [PentionTask] = []
    @State private var resourceSets: [ResourceSet] = []
    @State private var expandedResourceSetIds: Set<UUID> = []
    
    @State private var selectedTaskForThread: PentionTask? = nil
    @State private var selectedResourceSetForThread: ResourceSet? = nil
    
    @State private var showingTaskSheet = false
    @State private var showingResourceEditor = false
    @State private var showingMembersSheet = false
    
    @State private var editingTask: PentionTask? = nil
    @State private var editingResourceSet: ResourceSet? = nil
    
    let myGroups = [
        PentionChatGroup(name: "微積分期中救濟會", icon: "function", color: .blue, members: [
            GroupMember(name: "我", role: "組長"), GroupMember(name: "Mina", role: "成員"),
            GroupMember(name: "Kevin", role: "成員"), GroupMember(name: "Sophia", role: "成員")
        ]),
        PentionChatGroup(name: "專題開發小組", icon: "laptopcomputer", color: .indigo, members: [
            GroupMember(name: "我", role: "組長"), GroupMember(name: "Alex", role: "成員")
        ]),
        PentionChatGroup(name: "個人筆記", icon: "person.fill", color: .purple, members: [
            GroupMember(name: "我", role: "自己")
        ])
    ]
    
    @State private var messages: [PentionChatMessage] = [
        PentionChatMessage(text: "大家今天下午要在圖書館討論嗎？", sender: "Mina", timestamp: Date().addingTimeInterval(-86400*2), isCurrentUser: false),
        PentionChatMessage(text: "好啊，我帶我剛整理的筆記過去！", sender: "我", timestamp: Date().addingTimeInterval(-3600), isCurrentUser: true)
    ]
    
    private var isToday: Bool { Calendar.current.isDateInToday(selectedDate) }
    
    private var filteredMessages: [PentionChatMessage] {
        messages.filter { Calendar.current.isDate($0.timestamp, inSameDayAs: selectedDate) }
    }
    
    private var filteredTasks: [PentionTask] {
        tasks.filter { Calendar.current.isDate($0.deadline, inSameDayAs: selectedDate) }
    }
    
    private var filteredResourceSets: [ResourceSet] {
        resourceSets.filter { Calendar.current.isDate($0.resources.first?.uploadDate ?? Date(), inSameDayAs: selectedDate) || $0.resources.isEmpty }
    }
    
    private var filteredGroups: [PentionChatGroup] {
        myGroups.filter { group in
            let count = group.members.count
            switch selectedCategory {
            case .all: return true
            case .group: return count >= 3
            case .friends: return count == 2
            case .personal: return count == 1
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if selectedGroup == nil { categoryFilterBar }
                if let group = selectedGroup {
                    chatDetailMode(for: group)
                } else {
                    groupSelectionMode
                }
            }
            .onAppear { selectedDate = Date() }
            .navigationTitle(selectedGroup == nil ? "訊息" : selectedGroup!.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
        }
        .sheet(isPresented: $showingTaskSheet) {
            // 將群組傳入以便選擇指派成員
            if let group = selectedGroup {
                CreateTaskSheet(group: group, tasks: $tasks, resourceSets: $resourceSets, editingTask: $editingTask)
            }
        }
        .sheet(isPresented: $showingResourceEditor) {
            ResourceEditorSheet(resourceSets: $resourceSets, editingSet: $editingResourceSet)
        }
        .sheet(item: $selectedTaskForThread) { task in TaskThreadView(task: task, onUpdate: updateTask) }
        .sheet(item: $selectedResourceSetForThread) { set in ResourceSetThreadView(resourceSet: set, onUpdate: updateResourceSet) }
        .sheet(isPresented: $showingMembersSheet) {
            if let group = selectedGroup { MembersListView(group: group) }
        }
    }
    
    // MARK: - 輔助 View
    private var categoryFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(GroupCategory.allCases, id: \.self) { cat in
                    Button { selectedCategory = cat } label: {
                        Text(cat.rawValue)
                            .font(.subheadline)
                            .fontWeight(selectedCategory == cat ? .semibold : .regular)
                            .padding(.horizontal, 16).padding(.vertical, 8)
                            .background(selectedCategory == cat ? Color.blue : Color(.systemGray5))
                            .foregroundStyle(selectedCategory == cat ? .white : .primary)
                            .clipShape(Capsule())
                    }
                }
            }.padding(.horizontal).padding(.vertical, 8)
        }.background(Color(.systemGroupedBackground))
    }
    
    private var toolbarContent: some ToolbarContent {
        Group {
            if selectedGroup != nil {
                ToolbarItem(placement: .cancellationAction) {
                    Button { withAnimation { selectedGroup = nil } } label: {
                        HStack(spacing: 4) { Image(systemName: "chevron.left"); Text("群組") }
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    if !isToday {
                        Button { withAnimation { selectedDate = Date() } } label: { Image(systemName: "clock.arrow.circlepath") }
                    }
                }
            }
        }
    }
    
    private var groupSelectionMode: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(filteredGroups) { group in
                    Button { selectedGroup = group } label: {
                        groupRow(for: group)
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
    
    private func groupRow(for group: PentionChatGroup) -> some View {
        HStack(spacing: 16) {
            Circle().fill(group.color.opacity(0.15)).frame(width: 56, height: 56)
                .overlay(Image(systemName: group.icon).font(.title2).foregroundStyle(group.color))
            VStack(alignment: .leading, spacing: 4) {
                Text(group.name).font(.headline)
                Text(groupDisplayText(for: group)).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    private func groupDisplayText(for group: PentionChatGroup) -> String {
        let count = group.members.count
        if count == 1 { return "個人" }
        if count == 2 {
            let other = group.members.first { $0.name != "我" }
            return other?.name ?? "朋友"
        }
        return "\(count) 位成員"
    }
    
    @ViewBuilder
    private func chatDetailMode(for group: PentionChatGroup) -> some View {
        ZStack(alignment: .top) {
            Color(.systemGroupedBackground).ignoresSafeArea()
            VStack(spacing: 0) {
                calendarHeader(for: group)
                chatContent
                if isToday { messageInputBar } else { nonTodayHint }
            }
        }
    }
    
    private var chatContent: some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                dateHeader
                
                // 根據 currentViewMode 切換顯示內容
                if currentViewMode == .all {
                    ForEach(filteredMessages) { msg in
                        ChatBubble(message: msg) { messageToEdit in
                            inputText = messageToEdit.text
                            editingMessageId = messageToEdit.id
                        }
                    }
                }
                
                if currentViewMode == .all || currentViewMode == .tasks {
                    ForEach(filteredTasks) { task in
                        TaskCard(task: task, resourceSets: $resourceSets, expandedResourceSetIds: $expandedResourceSetIds,
                                 onThreadTap: { selectedTaskForThread = task },
                                 onEditLink: {
                                    editingTask = task
                                    showingTaskSheet = true
                                 })
                    }
                }
                
                if currentViewMode == .all || currentViewMode == .resources {
                    ForEach(filteredResourceSets) { set in
                        ResourceSetCard(resourceSet: set,
                                        onThreadTap: { selectedResourceSetForThread = set },
                                        onUpload: {
                                            editingResourceSet = set
                                            showingResourceEditor = true
                                        })
                    }
                }
            }
            .padding(.horizontal)
            .padding(.bottom, isToday ? 80 : 40)
        }
    }
    
    private var dateHeader: some View {
        Text(selectedDate, format: .dateTime.month().day().weekday().year())
            .font(.caption.bold())
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Color.gray.opacity(0.2), in: Capsule())
            .padding(.top, 8)
    }
    
    private var nonTodayHint: some View {
        Text("僅今日可傳送新訊息與任務")
            .font(.caption).foregroundStyle(.secondary).padding(.vertical, 12)
    }
    
    private func calendarHeader(for group: PentionChatGroup) -> some View {
        VStack(spacing: 0) {
            Button { showingMembersSheet = true } label: {
                HStack {
                    Image(systemName: group.icon).foregroundStyle(group.color)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(group.name).font(.headline)
                        Text(groupDisplayText(for: group)).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        Text(selectedDate, format: .dateTime.month().day())
                            .font(.subheadline.weight(.semibold)).foregroundStyle(.blue)
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                isCalendarExpanded.toggle()
                            }
                        } label: {
                            Image(systemName: isCalendarExpanded ? "chevron.up" : "calendar").foregroundStyle(.blue)
                        }
                    }
                }
                .padding()
            }
            
            if isCalendarExpanded {
                Divider()
                DatePicker("選擇日期", selection: $selectedDate, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .padding()
                    .onChange(of: selectedDate) { _, _ in
                        withAnimation { isCalendarExpanded = false }
                    }
            }
            
            // 新增：任務與資源的切換選單
            Picker("顯示模式", selection: $currentViewMode) {
                ForEach(ChatViewMode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.bottom, 8)
            
            Rectangle().fill(Color(.systemGray5)).frame(height: 1)
        }
        .background(Color(.systemBackground))
    }
    
    private var messageInputBar: some View {
        HStack(spacing: 12) {
            if editingMessageId == nil {
                Menu {
                    Button {
                        editingTask = nil
                        showingTaskSheet = true
                    } label: { Label("建立任務", systemImage: "checklist") }
                    
                    Button {
                        editingResourceSet = nil
                        showingResourceEditor = true
                    } label: { Label("建立/上傳資源", systemImage: "folder.badge.plus") }
                } label: {
                    Image(systemName: "plus.circle.fill").font(.title2).foregroundStyle(.blue)
                }
            } else {
                Button {
                    withAnimation {
                        editingMessageId = nil
                        inputText = ""
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill").font(.title2).foregroundStyle(.red)
                }
            }
            
            TextField(editingMessageId == nil ? "輸入訊息..." : "編輯訊息...", text: $inputText)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(Color(.systemGray6), in: Capsule())
            
            Button {
                if !inputText.isEmpty {
                    if let editId = editingMessageId {
                        if let index = messages.firstIndex(where: { $0.id == editId }) {
                            messages[index].text = inputText
                            messages[index].isEdited = true
                        }
                        withAnimation {
                            editingMessageId = nil
                            inputText = ""
                        }
                    } else {
                        let newMsg = PentionChatMessage(text: inputText, sender: "我", timestamp: Date(), isCurrentUser: true)
                        withAnimation { messages.append(newMsg); inputText = "" }
                    }
                }
            } label: {
                Image(systemName: editingMessageId == nil ? "paperplane.fill" : "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(inputText.isEmpty ? .gray : .blue)
            }
            .disabled(inputText.isEmpty)
        }
        .padding(.horizontal).padding(.vertical, 12)
        .background(Color(.systemBackground))
    }
    
    private func updateTask(updatedTask: PentionTask) {
        if let index = tasks.firstIndex(where: { $0.id == updatedTask.id }) {
            tasks[index] = updatedTask
        }
    }
    
    private func updateResourceSet(updatedSet: ResourceSet) {
        if let index = resourceSets.firstIndex(where: { $0.id == updatedSet.id }) {
            resourceSets[index] = updatedSet
        }
    }
}

// MARK: - 子元件與 Sheet
struct ChatBubble: View {
    let message: PentionChatMessage
    var onEdit: ((PentionChatMessage) -> Void)? = nil
    
    var body: some View {
        HStack {
            if message.isCurrentUser { Spacer(minLength: 40) }
            VStack(alignment: message.isCurrentUser ? .trailing : .leading, spacing: 4) {
                if !message.isCurrentUser {
                    Text(message.sender).font(.caption.weight(.bold)).foregroundStyle(.secondary)
                }
                Text(message.text)
                    .font(.subheadline)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(message.isCurrentUser ? Color.blue : Color(.secondarySystemBackground))
                    .foregroundStyle(message.isCurrentUser ? .white : .primary)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .contextMenu {
                        if message.isCurrentUser {
                            Button {
                                onEdit?(message)
                            } label: {
                                Label("編輯", systemImage: "pencil")
                            }
                        }
                    }
                
                HStack(spacing: 4) {
                    if message.isEdited {
                        Text("(已編輯)").font(.caption2).foregroundStyle(.tertiary)
                    }
                    Text(message.timestamp, format: .dateTime.hour().minute())
                        .font(.caption2).foregroundStyle(.tertiary)
                }
            }
            if !message.isCurrentUser { Spacer(minLength: 40) }
        }
    }
}

// MARK: - 資源編輯器 (ResourceEditorSheet)
struct ResourceEditorSheet: View {
    @Binding var resourceSets: [ResourceSet]
    @Binding var editingSet: ResourceSet?
    
    @Environment(\.dismiss) var dismiss
    
    @State private var title = ""
    @State private var pendingResources: [ResourceItem] = []
    
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var showingFileImporter = false
    
    // 新增：連結輸入的狀態
    @State private var showingLinkAlert = false
    @State private var linkInput = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("資源集主題") {
                    TextField("輸入資源集名稱（必填）", text: $title)
                }
                
                Section("新增內容") {
                    PhotosPicker(selection: $selectedPhotos, matching: .any(of: [.images, .videos])) {
                        HStack {
                            Image(systemName: "photo.on.rectangle.angled")
                            Text("選擇照片或影片")
                        }
                        .foregroundStyle(.blue)
                    }
                    
                    Button {
                        showingFileImporter = true
                    } label: {
                        HStack {
                            Image(systemName: "folder")
                            Text("選擇手機內部檔案")
                        }
                        .foregroundStyle(.orange)
                    }
                    
                    // 新增：上傳連結按鈕
                    Button {
                        showingLinkAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "link")
                            Text("新增網址連結")
                        }
                        .foregroundStyle(.green)
                    }
                }
                
                if !pendingResources.isEmpty || (editingSet != nil && !editingSet!.resources.isEmpty) {
                    Section("目前包含的資源") {
                        if let existing = editingSet {
                            ForEach(existing.resources) { item in
                                Label(item.name, systemImage: item.type.icon)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        ForEach(pendingResources) { item in
                            Label(item.name, systemImage: item.type.icon)
                                .foregroundStyle(item.type.color)
                        }
                    }
                }
            }
            .navigationTitle(editingSet == nil ? "建立資源集" : "上傳至資源集")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { saveAndUpload() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let set = editingSet {
                    title = set.title
                }
            }
            .onChange(of: selectedPhotos) { _, newItems in
                Task { @MainActor in
                    for item in newItems {
                        let isVideo = item.supportedContentTypes.contains(.movie) || item.supportedContentTypes.contains(.video)
                        let type: ResourceType = isVideo ? .video : .photo
                        let name = "媒體檔案 (\(type.rawValue))"
                        
                        let resource = ResourceItem(type: type, name: name, url: nil, uploadDate: Date(), photoItem: item)
                        pendingResources.append(resource)
                    }
                    selectedPhotos.removeAll()
                }
            }
            .fileImporter(isPresented: $showingFileImporter, allowedContentTypes: [.data], allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls):
                    for url in urls {
                        let isAccessing = url.startAccessingSecurityScopedResource()
                        let name = url.lastPathComponent
                        let resource = ResourceItem(type: .file, name: name, url: url.absoluteString, uploadDate: Date())
                        pendingResources.append(resource)
                        if isAccessing { url.stopAccessingSecurityScopedResource() }
                    }
                case .failure(let error):
                    print("選擇檔案失敗: \(error.localizedDescription)")
                }
            }
            // 新增：連結輸入的 Alert
            .alert("新增網址連結", isPresented: $showingLinkAlert) {
                TextField("輸入網址 (例如: https://...)", text: $linkInput)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                Button("取消", role: .cancel) { linkInput = "" }
                Button("確定") {
                    if !linkInput.trimmingCharacters(in: .whitespaces).isEmpty {
                        let resource = ResourceItem(type: .link, name: linkInput, url: linkInput, uploadDate: Date())
                        pendingResources.append(resource)
                        linkInput = ""
                    }
                }
            }
        }
    }
    
    private func saveAndUpload() {
        if let editing = editingSet, let index = resourceSets.firstIndex(where: { $0.id == editing.id }) {
            resourceSets[index].title = title
            resourceSets[index].resources.append(contentsOf: pendingResources)
        } else {
            let newSet = ResourceSet(title: title, resources: pendingResources)
            resourceSets.append(newSet)
        }
        dismiss()
    }
}

// MARK: - Task & Resource Cards
struct TaskCard: View {
    let task: PentionTask
    @Binding var resourceSets: [ResourceSet]
    @Binding var expandedResourceSetIds: Set<UUID>
    let onThreadTap: () -> Void
    let onEditLink: () -> Void
    
    var linkedResourceSet: ResourceSet? {
        resourceSets.first { $0.id == task.linkedResourceSetId }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(task.isCompleted ? .green : .orange)
                Text(task.title).font(.headline)
                Spacer()
                Text(task.assignee).font(.caption).foregroundStyle(.secondary)
            }
            Text(task.description).font(.subheadline).foregroundStyle(.secondary)
            
            if let rs = linkedResourceSet {
                Text("📁 \(rs.title)").font(.subheadline).foregroundStyle(.blue)
            }
            
            HStack(spacing: 16) {
                Button("💬 討論串", action: onThreadTap).foregroundStyle(.blue)
                Button("編輯連結", action: onEditLink).foregroundStyle(.blue)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
    }
}

struct ResourceSetCard: View {
    let resourceSet: ResourceSet
    let onThreadTap: () -> Void
    let onUpload: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("📁 \(resourceSet.title)").font(.headline)
                Spacer()
                Button("上傳", action: onUpload).foregroundStyle(.blue)
            }
            ResourceSetView(resourceSet: resourceSet)
            Button("💬 討論串 (\(resourceSet.threadMessages.count))", action: onThreadTap)
                .foregroundStyle(.blue)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct ResourceSetView: View {
    let resourceSet: ResourceSet
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                if resourceSet.photoCount > 0 { ResourceCountView(type: .photo, count: resourceSet.photoCount) }
                if resourceSet.videoCount > 0 { ResourceCountView(type: .video, count: resourceSet.videoCount) }
                if resourceSet.audioCount > 0 { ResourceCountView(type: .audio, count: resourceSet.audioCount) }
                if resourceSet.fileCount > 0 { ResourceCountView(type: .file, count: resourceSet.fileCount) }
                if resourceSet.linkCount > 0 { ResourceCountView(type: .link, count: resourceSet.linkCount) }
            }
            ForEach(resourceSet.resources) { item in
                HStack {
                    Image(systemName: item.type.icon).foregroundStyle(item.type.color)
                    Text(item.name)
                        .lineLimit(1)
                    Spacer()
                }
                .padding(8)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
    }
}

struct ResourceCountView: View {
    let type: ResourceType
    let count: Int
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: type.icon)
            Text("\(count)")
        }
        .font(.caption2.bold())
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(type.color.opacity(0.12))
        .foregroundStyle(type.color)
        .clipShape(Capsule())
    }
}

// MARK: - Sheet Views 延伸

struct MembersListView: View {
    let group: PentionChatGroup
    var body: some View {
        NavigationStack {
            List(group.members) { member in
                HStack {
                    Circle().frame(width: 40, height: 40).foregroundStyle(.gray.opacity(0.3))
                    VStack(alignment: .leading) {
                        Text(member.name)
                        Text(member.role).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("群組成員")
        }
    }
}

struct CreateTaskSheet: View {
    // 新增：需要群組資料才能選人
    let group: PentionChatGroup
    
    @Binding var tasks: [PentionTask]
    @Binding var resourceSets: [ResourceSet]
    @Binding var editingTask: PentionTask?
    @Environment(\.dismiss) var dismiss
    
    @State private var title = ""
    @State private var description = ""
    @State private var assignee = "全體"
    @State private var deadline = Date()
    @State private var selectedResourceSetId: UUID?
    
    var body: some View {
        NavigationStack {
            Form {
                Section("任務主題與資訊") {
                    TextField("輸入任務標題（必填）", text: $title)
                    TextField("任務描述", text: $description)
                    
                    // 新增：從直接輸入改成 Picker，選項包含「全體」與「群組內的所有成員」
                    Picker("指派給", selection: $assignee) {
                        Text("全體").tag("全體")
                        ForEach(group.members) { member in
                            Text(member.name).tag(member.name)
                        }
                    }
                    
                    DatePicker("截止日期", selection: $deadline, displayedComponents: [.date, .hourAndMinute])
                }
                Section("連結資源集") {
                    Picker("選擇資源集", selection: $selectedResourceSetId) {
                        Text("無").tag(nil as UUID?)
                        ForEach(resourceSets) { set in Text(set.title).tag(set.id as UUID?) }
                    }
                }
            }
            .navigationTitle(editingTask == nil ? "新增任務" : "編輯任務")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        guard !title.isEmpty else { return }
                        if let editing = editingTask {
                            if let index = tasks.firstIndex(where: { $0.id == editing.id }) {
                                tasks[index].title = title
                                tasks[index].description = description
                                tasks[index].assignee = assignee
                                tasks[index].deadline = deadline
                                tasks[index].linkedResourceSetId = selectedResourceSetId
                            }
                        } else {
                            let newTask = PentionTask(title: title, description: description, assignee: assignee, deadline: deadline, linkedResourceSetId: selectedResourceSetId)
                            tasks.append(newTask)
                        }
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let editing = editingTask {
                    title = editing.title
                    description = editing.description
                    assignee = editing.assignee
                    deadline = editing.deadline
                    selectedResourceSetId = editing.linkedResourceSetId
                }
            }
        }
    }
}

struct TaskThreadView: View {
    @State var task: PentionTask
    let onUpdate: (PentionTask) -> Void
    @Environment(\.dismiss) var dismiss
    @State private var threadInput: String = ""
    
    var body: some View {
        NavigationStack {
            VStack {
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(task.threadMessages) { msg in ChatBubble(message: msg) }
                    }
                }
                HStack {
                    TextField("回覆...", text: $threadInput)
                    Button("傳送") {
                        if !threadInput.isEmpty {
                            let msg = PentionChatMessage(text: threadInput, sender: "我", timestamp: Date(), isCurrentUser: true)
                            task.threadMessages.append(msg)
                            onUpdate(task)
                            threadInput = ""
                        }
                    }
                }.padding()
            }
            .navigationTitle("任務討論：\(task.title)")
        }
    }
}

struct ResourceSetThreadView: View {
    @State var resourceSet: ResourceSet
    let onUpdate: (ResourceSet) -> Void
    @Environment(\.dismiss) var dismiss
    @State private var threadInput: String = ""
    
    var body: some View {
        NavigationStack {
            VStack {
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(resourceSet.threadMessages) { msg in ChatBubble(message: msg) }
                    }
                }
                HStack {
                    TextField("討論資源集...", text: $threadInput)
                    Button("傳送") {
                        if !threadInput.isEmpty {
                            let msg = PentionChatMessage(text: threadInput, sender: "我", timestamp: Date(), isCurrentUser: true)
                            resourceSet.threadMessages.append(msg)
                            onUpdate(resourceSet)
                            threadInput = ""
                        }
                    }
                }.padding()
            }
            .navigationTitle("資源集討論：\(resourceSet.title)")
        }
    }
}

// MARK: - Preview
#Preview {
    PentionMessageView()
}
