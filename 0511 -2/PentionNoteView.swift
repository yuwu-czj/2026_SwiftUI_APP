//
//  PentionNoteView.swift
//  0511 -2
//
//  Created by 陳昱臻 on 2026/5/14.
//

import SwiftUI

// MARK: - 1. 筆記資料模型
struct PentionSubject: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let icon: String
    let color: Color
}

// 權限設定的列舉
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

struct PentionNote: Identifiable {
    let id = UUID()
    var title: String
    var content: String
    var subjectName: String
    var accessLevel: NoteAccessLevel
    var timestamp: Date
    var tags: [String]
}

// MARK: - 2. 筆記主畫面
struct PentionNoteView: View {
    // 狀態管理
    @State private var selectedSubject: String = "全部"
    @State private var showingAddNoteSheet = false
    
    // 模擬：使用者設定的科目
    let subjects = [
        PentionSubject(name: "全部", icon: "tray.fill", color: .gray),
        PentionSubject(name: "微積分", icon: "function", color: .blue),
        PentionSubject(name: "程式設計", icon: "laptopcomputer", color: .indigo),
        PentionSubject(name: "德文", icon: "character.book.closed.fill", color: .mint)
    ]
    
    // 模擬：筆記資料庫
    @State private var notes = [
        PentionNote(title: "CH3 導數與應用", content: "切線斜率的定義與極限的概念...", subjectName: "微積分", accessLevel: .group, timestamp: Date().addingTimeInterval(-86400), tags: ["期中考", "公式"]),
        PentionNote(title: "SwiftUI 狀態管理", content: "@State 和 @Binding 的差異在於...", subjectName: "程式設計", accessLevel: .public, timestamp: Date().addingTimeInterval(-3600), tags: ["iOS", "重點"]),
        PentionNote(title: "德文動詞變化表", content: "現在式與過去式的強變化規則整理。", subjectName: "德文", accessLevel: .private, timestamp: Date(), tags: ["文法"])
    ]
    
    // 根據選取的科目過濾筆記
    var filteredNotes: [PentionNote] {
        if selectedSubject == "全部" {
            return notes.sorted { $0.timestamp > $1.timestamp }
        } else {
            return notes.filter { $0.subjectName == selectedSubject }
                .sorted { $0.timestamp > $1.timestamp }
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                Color(.systemGroupedBackground).ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // 1. 頂部：科目分類滑動軸
                    subjectStrip
                    
                    // 2. 底部：筆記列表
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            if filteredNotes.isEmpty {
                                ContentUnavailableView("沒有筆記", systemImage: "doc.text.magnifyingglass", description: Text("這個科目目前還沒有任何筆記喔！"))
                                    .padding(.top, 40)
                            } else {
                                ForEach(filteredNotes) { note in
                                    NoteCard(note: note)
                                }
                            }
                        }
                        .padding()
                        // 留出空間給右下角的新增按鈕
                        .padding(.bottom, 80)
                    }
                }
                
                // 3. 懸浮新增按鈕 (FAB)
                Button {
                    showingAddNoteSheet = true
                } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 60, height: 60)
                        .background(Color.blue, in: Circle())
                        .shadow(color: .blue.opacity(0.4), radius: 10, y: 5)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 20)
            }
            .navigationTitle("筆記庫")
            .sheet(isPresented: $showingAddNoteSheet) {
                // 呼叫新增筆記的表單
                AddNoteView(notes: $notes, subjects: subjects)
            }
        }
    }
    
    // MARK: - 子元件：科目滑動軸
    private var subjectStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(subjects) { subject in
                    Button {
                        withAnimation(.snappy) {
                            selectedSubject = subject.name
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: subject.icon)
                            Text(subject.name)
                                .font(.subheadline.weight(.semibold))
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .foregroundStyle(selectedSubject == subject.name ? .white : subject.color)
                        .background(
                            selectedSubject == subject.name ? subject.color : Color(.systemBackground),
                            in: Capsule()
                        )
                        // 加上一點外框讓未選取的按鈕更有質感
                        .overlay(
                            Capsule().strokeBorder(subject.color.opacity(0.3), lineWidth: selectedSubject == subject.name ? 0 : 1)
                        )
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
        }
        .background(Color(.systemBackground))
        // 底部陰影
        .shadow(color: .black.opacity(0.05), radius: 3, y: 3)
    }
}

// MARK: - 3. 子元件：筆記卡片設計
struct NoteCard: View {
    let note: PentionNote
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 標題與權限狀態
            HStack(alignment: .top) {
                Text(note.title)
                    .font(.headline)
                    .lineLimit(1)
                
                Spacer()
                
                // 權限圖示與文字
                HStack(spacing: 4) {
                    Image(systemName: note.accessLevel.icon)
                    Text(note.accessLevel.rawValue)
                }
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.gray.opacity(0.15), in: Capsule())
            }
            
            // 筆記內容預覽
            Text(note.content)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            
            Divider()
            
            // 底部資訊：標籤、時間
            HStack {
                // 標籤列
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(note.tags, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.blue)
                        }
                    }
                }
                
                Spacer(minLength: 16)
                
                Text(note.timestamp, format: .dateTime.month().day().hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
}

// MARK: - 4. 子元件：新增筆記表單
struct AddNoteView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var notes: [PentionNote]
    let subjects: [PentionSubject]
    
    @State private var title = ""
    @State private var content = ""
    @State private var selectedSubject = "微積分" // 預設值
    @State private var accessLevel: NoteAccessLevel = .private
    @State private var tagInput = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("筆記資訊") {
                    TextField("筆記標題", text: $title)
                    
                    Picker("選擇科目", selection: $selectedSubject) {
                        // 排除 "全部" 這個選項
                        ForEach(subjects.filter { $0.name != "全部" }, id: \.name) { subject in
                            Text(subject.name).tag(subject.name)
                        }
                    }
                }
                
                Section("權限與標籤") {
                    Picker("誰可以看見/共編？", selection: $accessLevel) {
                        ForEach(NoteAccessLevel.allCases, id: \.self) { level in
                            HStack {
                                Image(systemName: level.icon)
                                Text(level.rawValue)
                            }.tag(level)
                        }
                    }
                    .pickerStyle(.navigationLink)
                    
                    TextField("輸入標籤（用逗號分隔）", text: $tagInput)
                }
                
                Section("筆記內容") {
                    TextEditor(text: $content)
                        .frame(minHeight: 150)
                }
            }
            .navigationTitle("新增筆記")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        saveNote()
                    }
                    .disabled(title.isEmpty || content.isEmpty)
                }
            }
        }
    }
    
    private func saveNote() {
        let parsedTags = tagInput.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        
        let newNote = PentionNote(
            title: title,
            content: content,
            subjectName: selectedSubject,
            accessLevel: accessLevel,
            timestamp: Date(),
            tags: parsedTags
        )
        
        // 將新筆記加入陣列的最前面
        notes.insert(newNote, at: 0)
        dismiss()
    }
}

#Preview {
    PentionNoteView()
}
