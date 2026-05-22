import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseCore
import GoogleSignIn

//struct SMSMessage: Codable, Identifiable {
//    var id: String = UUID().uuidString
//    var sender: String
//    var target: String
//    var text: String
//    var timestamp: String
//}

extension String {
    var trimmed: String {
        self.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - 數據結構 (全專案僅在此定義一次)
struct FirebaseAuthUser {
    var uid: String
    var username: String
    var idToken: String
    var providerID: String = "password"
    var isAnonymous: Bool = false
}

struct PentionUserProfile: Codable {
    var uid: String
    var displayName: String
    var userID: String
    var role: String
    var providerID: String
    var isAnonymous: Bool
    var createdAt: String
    var updatedAt: String
}

class FirebaseRealtimeClient {
    private var auth: Auth { Auth.auth() }
    private var db: Firestore { Firestore.firestore() }
    var isConfigured: Bool = true
    
    init() {
        if ProcessInfo.isPentionPreview {
            return
        }
        
        if FirebaseApp.app() == nil { FirebaseApp.configure() }
    }
    
    func checkUserIDAvailable(userID: String) async -> Bool {
            guard !userID.trimmed.isEmpty else { return true }
            do {
                let document = try await db.collection("userIDs").document(userID.lowercased().trimmed).getDocument()
                return !document.exists
            } catch {
                return false
            }
        }
    
    private func makeEmail(from userID: String) -> String {
        return "\(userID.lowercased())@pention.app"
    }
    
    func signIn(username: String, password: String) async throws -> FirebaseAuthUser {
        let email = makeEmail(from: username)
        let result = try await auth.signIn(withEmail: email, password: password)
        let token = try await result.user.getIDToken()
        return FirebaseAuthUser(uid: result.user.uid, username: username, idToken: token, providerID: "password", isAnonymous: false)
    }
    
    // ✨ 修正點：將 displayName 設為有預設值的參數，解決第 2199 行 Missing argument 的問題
    func register(username: String, password: String, displayName: String = "") async throws -> FirebaseAuthUser {
        let email = makeEmail(from: username)
        let result = try await auth.createUser(withEmail: email, password: password)
        let changeRequest = result.user.createProfileChangeRequest()
        changeRequest.displayName = displayName.isEmpty ? username : displayName
        try await changeRequest.commitChanges()
        let token = try await result.user.getIDToken()
        return FirebaseAuthUser(uid: result.user.uid, username: username, idToken: token, providerID: "password", isAnonymous: false)
    }
    
    func signInAnonymously() async throws -> FirebaseAuthUser {
        let result = try await auth.signInAnonymously()
        let token = try await result.user.getIDToken()
        return FirebaseAuthUser(
            uid: result.user.uid,
            username: "guest-\(String(result.user.uid.prefix(6)))",
            idToken: token,
            providerID: "anonymous",
            isAnonymous: true
        )
    }
    
    func setPasswordLogin(for user: FirebaseAuthUser, userID: String, password: String) async throws -> FirebaseAuthUser {
        guard let currentUser = auth.currentUser else {
            throw NSError(domain: "FirebaseAuth", code: 0, userInfo: [NSLocalizedDescriptionKey: "目前沒有已登入使用者"])
        }
        
        let credential = EmailAuthProvider.credential(withEmail: makeEmail(from: userID), password: password)
        _ = try await currentUser.link(with: credential)
        
        let changeRequest = currentUser.createProfileChangeRequest()
        changeRequest.displayName = user.username
        try await changeRequest.commitChanges()
        
        let token = try await currentUser.getIDToken()
        return FirebaseAuthUser(
            uid: currentUser.uid,
            username: userID,
            idToken: token,
            providerID: user.providerID,
            isAnonymous: false
        )
    }
    
    func saveProfile(_ profile: PentionUserProfile) async throws {
        let data: [String: Any] = [
            "uid": profile.uid,
            "displayName": profile.displayName,
            "userID": profile.userID,
            "role": profile.role,
            "providerID": profile.providerID,
            "isAnonymous": profile.isAnonymous,
            "createdAt": profile.createdAt,
            "updatedAt": profile.updatedAt
        ]
        
        try await db.collection("users").document(profile.uid).setData(data, merge: true)
        try await db.collection("userIDs").document(profile.userID.lowercased()).setData([
            "uid": profile.uid,
            "displayName": profile.displayName,
            "updatedAt": profile.updatedAt
        ], merge: true)
    }
    
    func fetchProfile(uid: String) async -> PentionUserProfile? {
        do {
            let document = try await db.collection("users").document(uid).getDocument()
            guard let data = document.data() else { return nil }
            
            return PentionUserProfile(
                uid: data["uid"] as? String ?? uid,
                displayName: data["displayName"] as? String ?? "未設定",
                userID: data["userID"] as? String ?? uid,
                role: data["role"] as? String ?? "一般用戶",
                providerID: data["providerID"] as? String ?? "password",
                isAnonymous: data["isAnonymous"] as? Bool ?? false,
                createdAt: data["createdAt"] as? String ?? "",
                updatedAt: data["updatedAt"] as? String ?? ""
            )
        } catch {
            return nil
        }
    }
    
    // MARK: - 兼容性接口
    func fetchSMSMessages() async -> [SMSMessage] { return [] }
    func pushSharedNote(id: String, title: String, url: String, target: String) async {}
    func pushQuestion(noteID: String, asker: String, question: String) async {}
    func pushReply(noteID: String, questionID: String, author: String, text: String) async {}
    func pushSMS(sender: String, target: String, text: String) async {}
    
    func signInWithIdentityProvider(providerID: String, idToken: String, rawNonce: String?) async throws -> FirebaseAuthUser {
        let credential = OAuthProvider.appleCredential(withIDToken: idToken, rawNonce: rawNonce, fullName: nil)
        let result = try await auth.signIn(with: credential)
        let token = try await result.user.getIDToken()
        return FirebaseAuthUser(uid: result.user.uid, username: result.user.displayName ?? "User", idToken: token, providerID: providerID, isAnonymous: false)
    }
    
    func signInWithGoogle(idToken: String, accessToken: String) async throws -> FirebaseAuthUser {
        let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)
        let result = try await auth.signIn(with: credential)
        let token = try await result.user.getIDToken()
        return FirebaseAuthUser(
            uid: result.user.uid,
            username: result.user.displayName ?? "Google User",
            idToken: token,
            providerID: "google.com",
            isAnonymous: false
        )
    }
    
    func signOut() throws {
        try auth.signOut()
        GIDSignIn.sharedInstance.signOut()
    }
    
}
