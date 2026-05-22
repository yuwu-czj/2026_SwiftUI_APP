//
//  TaskManager.swift
//  0511 -2
//

import SwiftUI

class TaskManager: ObservableObject {
    @Published var todos: [PentionTodo] = []
    @Published var tasks: [PentionTask] = []
    @Published var resourceSets: [ResourceSet] = []
    @Published var messages: [PentionChatMessage] = []
    
    init() {
        // 初始資料
        todos = [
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
        
        messages = [
            PentionChatMessage(text: "大家今天下午要在圖書館討論嗎？", sender: "Mina", timestamp: Date().addingTimeInterval(-86400*2), isCurrentUser: false),
            PentionChatMessage(text: "好啊，我帶我剛整理的筆記過去！", sender: "我", timestamp: Date().addingTimeInterval(-3600), isCurrentUser: true)
        ]
    }
    
    func addTask(_ task: PentionTask) {
        tasks.append(task)
        let newTodo = PentionTodo(
            title: task.title,
            detail: task.description,
            groupType: .team,
            category: .meeting,
            dueDate: task.deadline
        )
        todos.insert(newTodo, at: 0)
    }
    
    func completeTodo(_ todo: PentionTodo) {
        if let index = todos.firstIndex(where: { $0.id == todo.id }) {
            var completed = todos[index]
            completed.isDone = true
            completed.completedAt = Date()
            todos.remove(at: index)
            
            if let taskIndex = tasks.firstIndex(where: { $0.title == todo.title }) {
                tasks[taskIndex].isCompleted = true
            }
        }
    }
    
    func updateMessage(_ message: PentionChatMessage) {
        if let index = messages.firstIndex(where: { $0.id == message.id }) {
            messages[index] = message
        }
    }
    
    func deleteMessage(_ id: UUID) {
        messages.removeAll { $0.id == id }
    }
    
    func deleteTask(_ id: UUID) {
        tasks.removeAll { $0.id == id }
    }
}
