//
//  FirebaseRealtimeClient.swift
//  test0506
//
//  Created by Codex on 2026/5/6.
//

import Foundation

struct FirebaseAuthUser {
    var uid: String
    var username: String
    var idToken: String
}

struct FirebaseRealtimeClient {
    private var apiKey: String? {
        guard
            let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
            let plist = NSDictionary(contentsOfFile: path)
        else {
            return nil
        }
        return plist["API_KEY"] as? String
    }

    private var databaseURL: URL? {
        guard
            let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
            let plist = NSDictionary(contentsOfFile: path),
            let urlString = plist["DATABASE_URL"] as? String
        else {
            return nil
        }
        return URL(string: urlString)
    }

    var isConfigured: Bool {
        databaseURL != nil && apiKey != nil
    }

    func register(username: String, password: String) async throws -> FirebaseAuthUser {
        let user = try await authenticate(path: "accounts:signUp", username: username, password: password)
        await put([
            "username": username,
            "createdAt": ISO8601DateFormatter().string(from: Date())
        ], to: "users/\(user.uid)")
        return user
    }

    func signIn(username: String, password: String) async throws -> FirebaseAuthUser {
        try await authenticate(path: "accounts:signInWithPassword", username: username, password: password)
    }

    func pushSMS(sender: String, target: String, text: String) async {
        await post([
            "sender": sender,
            "target": target,
            "text": text,
            "time": ISO8601DateFormatter().string(from: Date())
        ], to: "smsMessages")
    }

    func pushSharedNote(id: String, title: String, url: String, target: String) async {
        await post([
            "id": id,
            "title": title,
            "url": url,
            "target": target,
            "time": ISO8601DateFormatter().string(from: Date())
        ], to: "sharedNotes")
    }

    func pushQuestion(noteID: String, asker: String, question: String) async {
        await post([
            "noteID": noteID,
            "asker": asker,
            "question": question,
            "time": ISO8601DateFormatter().string(from: Date())
        ], to: "questions/\(noteID)/threads")
    }

    func pushReply(noteID: String, questionID: String, author: String, text: String) async {
        await post([
            "questionID": questionID,
            "author": author,
            "text": text,
            "time": ISO8601DateFormatter().string(from: Date())
        ], to: "questions/\(noteID)/replies")
    }

    func fetchSMSMessages() async -> [SMSMessage] {
        guard let url = endpoint("smsMessages.json") else { return [] }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard
                let root = try JSONSerialization.jsonObject(with: data) as? [String: [String: Any]]
            else {
                return []
            }

            let formatter = ISO8601DateFormatter()
            return root.values.compactMap { item in
                guard
                    let sender = item["sender"] as? String,
                    let target = item["target"] as? String,
                    let text = item["text"] as? String
                else {
                    return nil
                }

                let date = (item["time"] as? String).flatMap { formatter.date(from: $0) } ?? Date()
                return SMSMessage(sender: sender, target: target, text: text, time: date)
            }
            .sorted { $0.time > $1.time }
        } catch {
            return []
        }
    }

    private func post(_ value: [String: Any], to path: String) async {
        guard let url = endpoint("\(path).json") else { return }

        do {
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: value)
            _ = try await URLSession.shared.data(for: request)
        } catch {
            return
        }
    }

    private func put(_ value: [String: Any], to path: String) async {
        guard let url = endpoint("\(path).json") else { return }

        do {
            var request = URLRequest(url: url)
            request.httpMethod = "PUT"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: value)
            _ = try await URLSession.shared.data(for: request)
        } catch {
            return
        }
    }

    private func authenticate(path: String, username: String, password: String) async throws -> FirebaseAuthUser {
        guard let apiKey else {
            throw NSError(domain: "FirebaseAuth", code: 0, userInfo: [NSLocalizedDescriptionKey: "找不到 Firebase API key"])
        }

        let email = Self.emailAddress(for: username)
        guard let url = URL(string: "https://identitytoolkit.googleapis.com/v1/\(path)?key=\(apiKey)") else {
            throw NSError(domain: "FirebaseAuth", code: 0, userInfo: [NSLocalizedDescriptionKey: "Firebase Auth URL 錯誤"])
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "email": email,
            "password": password,
            "returnSecureToken": true
        ])

        let (data, response) = try await URLSession.shared.data(for: request)
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]

        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            let message = ((json?["error"] as? [String: Any])?["message"] as? String) ?? "Firebase Auth 登入失敗"
            throw NSError(domain: "FirebaseAuth", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: Self.readableAuthError(message)])
        }

        guard
            let uid = json?["localId"] as? String,
            let idToken = json?["idToken"] as? String
        else {
            throw NSError(domain: "FirebaseAuth", code: 0, userInfo: [NSLocalizedDescriptionKey: "Firebase Auth 回傳資料不完整"])
        }

        return FirebaseAuthUser(uid: uid, username: username, idToken: idToken)
    }

    private func endpoint(_ path: String) -> URL? {
        guard var base = databaseURL?.absoluteString else { return nil }
        if base.hasSuffix("/") == false {
            base.append("/")
        }
        return URL(string: base + path)
    }

    private static func emailAddress(for username: String) -> String {
        let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789._-")
        let normalized = username
            .lowercased()
            .map { allowed.contains($0) ? $0 : "-" }
            .map(String.init)
            .joined()
            .trimmingCharacters(in: CharacterSet(charactersIn: ".-_"))
        return "\(normalized.isEmpty ? "user" : normalized)@study-memo.local"
    }

    private static func readableAuthError(_ message: String) -> String {
        switch message {
        case "EMAIL_EXISTS":
            return "這個用戶名稱已經被註冊"
        case "EMAIL_NOT_FOUND", "INVALID_LOGIN_CREDENTIALS":
            return "找不到這個用戶或密碼錯誤"
        case "INVALID_PASSWORD":
            return "密碼錯誤"
        case "WEAK_PASSWORD : Password should be at least 6 characters":
            return "密碼至少需要 6 個字元"
        case "OPERATION_NOT_ALLOWED":
            return "Firebase Console 尚未開啟 Email/Password 登入"
        default:
            return message
        }
    }
}
