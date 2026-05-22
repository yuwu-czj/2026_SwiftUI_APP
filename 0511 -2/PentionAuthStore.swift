import AuthenticationServices
import Combine
import CryptoKit
import Foundation
import Security
import SwiftUI
import FirebaseCore
import GoogleSignIn

// MARK: - 1. 路由定義
enum PentionAuthRoute: String, CaseIterable {
    case signedOut, needsProfileSetup, signedIn
}

// MARK: - 2. 邏輯大腦
@MainActor
final class PentionAuthStore: ObservableObject {
    @Published var route: PentionAuthRoute = .signedOut
    @Published var currentUser: FirebaseAuthUser?
    @Published var currentProfile: PentionUserProfile?
    @Published var errorMessage: String?
    @Published var isLoading = false
    
    @MainActor
        init(isPreview: Bool = ProcessInfo.isPentionPreview) {
            self.isPreview = isPreview

            if isPreview {
                route = .signedOut
                return
            }

            restoreSession()
        }

    private let isPreview: Bool
    private var appleCoordinator: AppleSignInCoordinator?
    private lazy var client = FirebaseRealtimeClient()
    private var pendingAppleNonce: String?
    private var pendingProviderUser: FirebaseAuthUser?

    var isGuest: Bool {
        currentProfile?.isAnonymous == true || currentUser?.isAnonymous == true
    }

    func signIn(userID: String, password: String) {
        guard isPreview == false else {
            previewNotice()
            return
        }

        runAuthTask {
            let user = try await self.client.signIn(username: userID.trimmed, password: password)
            await self.finishSignIn(with: user)
        }
    }
    
    @Published var isIDTaken = false // 新增：追蹤 ID 是否重複

    /// 新增：執行 ID 重複檢查邏輯
    func checkIDAvailability(userID: String) {
        let trimmedID = userID.trimmed
        if trimmedID.isEmpty {
            self.isIDTaken = false
            return
        }
        
        Task {
            // 呼叫 client 檢查
            let isAvailable = await client.checkUserIDAvailable(userID: trimmedID)
            // 回到主執行緒更新 UI 狀態
            await MainActor.run {
                self.isIDTaken = !isAvailable
            }
        }
    }

    // 在 register 和 completeProviderProfile 函式內，
    // 建議在執行前多加一層判斷，確保 ID 沒被重複才送出：
    func register(displayName: String, userID: String, password: String, role: String) {
        if isIDTaken { return }
        guard isPreview == false else {
            previewNotice()
            return
        }

        runAuthTask {
            let user = try await self.client.register(username: userID.trimmed, password: password, displayName: displayName.trimmed)
            let profile = self.makeProfile(user: user, displayName: displayName.trimmed, userID: userID.trimmed, role: role, isAnonymous: false)
            try await self.client.saveProfile(profile)
            self.setSession(user: user, profile: profile, route: .signedIn)
        }
    }

    func continueAsGuest() {
        guard isPreview == false else {
            previewNotice()
            return
        }

        runAuthTask {
            let user = try await self.client.signInAnonymously()
            let profile = self.makeProfile(user: user, displayName: "訪客 \(String(user.uid.prefix(4)))", userID: user.username, role: "訪客", isAnonymous: true)
            try await self.client.saveProfile(profile)
            
            // 🚀 關鍵修改：確保在這裡設定 session 後，route 會更新
            await MainActor.run {
                self.setSession(user: user, profile: profile, route: .signedIn)
            }
            print("已成功切換至訪客模式並進入主畫面")
        }
    }

    func startAppleSignIn() {
        guard isPreview == false else {
            previewNotice()
            return
        }

        let nonce = randomNonceString()
        pendingAppleNonce = nonce
        let provider = ASAuthorizationAppleIDProvider()
        let request = provider.createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)

        let coordinator = AppleSignInCoordinator { [weak self] result in
            Task { @MainActor in
                switch result {
                case .success(let auth): await self?.handleAppleSuccess(auth)
                case .failure(let error):
                    self?.errorMessage = error.localizedDescription
                    self?.isLoading = false
                }
            }
        }
        self.appleCoordinator = coordinator
        self.isLoading = true
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = coordinator
        controller.presentationContextProvider = coordinator
        controller.performRequests()
    }

    func startGoogleSignIn() {
        guard isPreview == false else {
            previewNotice()
            return
        }

        guard let rootViewController = UIApplication.shared.pentionTopViewController() else {
            errorMessage = "找不到目前畫面，無法開啟 Google 登入。"
            return
        }

        isLoading = true
        Task {
            do {
                let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController)
                guard let idToken = result.user.idToken?.tokenString else {
                    throw NSError(domain: "GoogleSignIn", code: 0, userInfo: [NSLocalizedDescriptionKey: "Google 沒有回傳 idToken"])
                }

                let user = try await client.signInWithGoogle(
                    idToken: idToken,
                    accessToken: result.user.accessToken.tokenString
                )
                await finishSignIn(with: user)
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }

    func completeProviderProfile(displayName: String, userID: String, password: String, role: String) {
        guard isPreview == false else {
            previewNotice()
            return
        }

        guard var pendingProviderUser else {
            errorMessage = "找不到等待設定的登入資料，請重新登入。"
            route = .signedOut
            return
        }

        pendingProviderUser.username = displayName.trimmed

        runAuthTask {
            let updatedUser = try await self.client.setPasswordLogin(for: pendingProviderUser, userID: userID.trimmed, password: password)
            let profile = self.makeProfile(user: updatedUser, displayName: displayName.trimmed, userID: userID.trimmed, role: role, isAnonymous: false)
            try await self.client.saveProfile(profile)
            self.pendingProviderUser = nil
            self.setSession(user: updatedUser, profile: profile, route: .signedIn)
        }
    }

    func signOut() {
        guard isPreview == false else {
            route = .signedOut
            currentUser = nil
            currentProfile = nil
            isLoading = false
            return
        }

        do {
            try client.signOut()
        } catch {
            errorMessage = error.localizedDescription
        }

        currentUser = nil
        currentProfile = nil
        pendingProviderUser = nil
        UserDefaults.standard.removeObject(forKey: "pention.uid")
        UserDefaults.standard.removeObject(forKey: "pention.idToken")
        UserDefaults.standard.removeObject(forKey: "pention.userID")
        UserDefaults.standard.removeObject(forKey: "pention.providerID")
        UserDefaults.standard.removeObject(forKey: "pention.isAnonymous")
        route = .signedOut
    }

    private func handleAppleSuccess(_ authorization: ASAuthorization) async {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let data = credential.identityToken,
              let identityToken = String(data: data, encoding: .utf8) else {
            self.errorMessage = "無法取得 Apple Token"; self.isLoading = false; return
        }
        do {
            var user = try await client.signInWithIdentityProvider(providerID: "apple.com", idToken: identityToken, rawNonce: pendingAppleNonce)
            let appleName = [credential.fullName?.givenName, credential.fullName?.familyName]
                .compactMap { $0 }
                .joined()
            if appleName.isEmpty == false {
                user.username = appleName
            }
            await finishSignIn(with: user)
            self.isLoading = false
        } catch {
            self.errorMessage = error.localizedDescription; self.isLoading = false
        }
    }

    static var preview: PentionAuthStore {
        PentionAuthStore(isPreview: true)
    }

    static var previewSignedIn: PentionAuthStore {
        let store = PentionAuthStore(isPreview: true)
        let user = FirebaseAuthUser(uid: "preview-user", username: "preview", idToken: "", providerID: "preview", isAnonymous: false)
        store.currentUser = user
        store.currentProfile = PentionUserProfile(
            uid: user.uid,
            displayName: "Preview User",
            userID: "preview",
            role: "一般用戶",
            providerID: "preview",
            isAnonymous: false,
            createdAt: "",
            updatedAt: ""
        )
        store.route = .signedIn
        return store
    }

    private func finishSignIn(with user: FirebaseAuthUser) async {
        currentUser = user

        if let profile = await client.fetchProfile(uid: user.uid) {
            setSession(user: user, profile: profile, route: .signedIn)
            return
        }

        if user.providerID == "password" || user.isAnonymous {
            let profile = makeProfile(
                user: user,
                displayName: user.username,
                userID: user.username,
                role: user.isAnonymous ? "訪客" : "一般用戶",
                isAnonymous: user.isAnonymous
            )

            do {
                try await client.saveProfile(profile)
                setSession(user: user, profile: profile, route: .signedIn)
            } catch {
                errorMessage = error.localizedDescription
            }
        } else {
            pendingProviderUser = user
            route = .needsProfileSetup
        }
    }

    private func restoreSession() {
        let defaults = UserDefaults.standard
        guard
            let uid = defaults.string(forKey: "pention.uid"),
            let idToken = defaults.string(forKey: "pention.idToken")
        else {
            route = .signedOut
            return
        }

        let userID = defaults.string(forKey: "pention.userID") ?? uid
        let providerID = defaults.string(forKey: "pention.providerID") ?? "password"
        let isAnonymous = defaults.bool(forKey: "pention.isAnonymous")
        let user = FirebaseAuthUser(uid: uid, username: userID, idToken: idToken, providerID: providerID, isAnonymous: isAnonymous)
        currentUser = user
        route = .signedIn

        Task {
            currentProfile = await client.fetchProfile(uid: uid)
        }
    }

    private func setSession(user: FirebaseAuthUser, profile: PentionUserProfile, route: PentionAuthRoute) {
        currentUser = user
        currentProfile = profile
        UserDefaults.standard.set(user.uid, forKey: "pention.uid")
        UserDefaults.standard.set(user.idToken, forKey: "pention.idToken")
        UserDefaults.standard.set(profile.userID, forKey: "pention.userID")
        UserDefaults.standard.set(user.providerID, forKey: "pention.providerID")
        UserDefaults.standard.set(profile.isAnonymous, forKey: "pention.isAnonymous")
        self.route = route
    }

    private func makeProfile(user: FirebaseAuthUser, displayName: String, userID: String, role: String, isAnonymous: Bool) -> PentionUserProfile {
        let now = ISO8601DateFormatter().string(from: Date())
        return PentionUserProfile(
            uid: user.uid,
            displayName: displayName.trimmed.isEmpty ? userID : displayName.trimmed,
            userID: userID.trimmed,
            role: role,
            providerID: user.providerID,
            isAnonymous: isAnonymous,
            createdAt: now,
            updatedAt: now
        )
    }

    private func runAuthTask(_ operation: @escaping () async throws -> Void) {
        guard isPreview == false else {
            previewNotice()
            return
        }

        errorMessage = nil
        isLoading = true

        Task {
            do {
                try await operation()
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }

    private func previewNotice() {
        isLoading = false
        errorMessage = "Preview 模式不會連線登入。"
    }

    private func randomNonceString(length: Int = 32) -> String {
        let charset: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""; var remainingLength = length
        while remainingLength > 0 {
            let randoms: [UInt8] = (0..<16).map { _ in UInt8.random(in: 0...255) }
            randoms.forEach { random in
                if remainingLength == 0 { return }
                if Int(random) < charset.count { result.append(charset[Int(random)]); remainingLength -= 1 }
            }
        }
        return result
    }

    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)
        return hashedData.compactMap { String(format: "%02x", $0) }.joined()
    }
}

private extension UIApplication {
    func pentionTopViewController() -> UIViewController? {
        connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }?
            .windows
            .first { $0.isKeyWindow }?
            .rootViewController?
            .topMostPresentedViewController()
    }
}

private extension UIViewController {
    func topMostPresentedViewController() -> UIViewController {
        presentedViewController?.topMostPresentedViewController() ?? self
    }
}

extension ProcessInfo {
    nonisolated static var isPentionPreview: Bool {
        processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }
}

// MARK: - 3. 指揮官 (已消除 iOS 26 警告)
class AppleSignInCoordinator: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    var completion: (Result<ASAuthorization, Error>) -> Void
    init(completion: @escaping (Result<ASAuthorization, Error>) -> Void) { self.completion = completion }
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) { completion(.success(authorization)) }
    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) { completion(.failure(error)) }
    
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        // 1. 取得所有連線中的場景
        let connectedScenes = UIApplication.shared.connectedScenes
        
        // 2. 優先尋找「正在前景活躍」的 UIWindowScene
        let activeScene = connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
        
        // 3. 如果找不到活躍的，就抓隨便一個 UIWindowScene
        let fallbackScene = connectedScenes.first as? UIWindowScene
        
        // 4. 決定最終要使用的場景 (iOS 26 強制要求必須有 Scene)
        guard let targetScene = activeScene ?? fallbackScene else {
            // 萬一真的連一個 Scene 都沒有（極端理論情況），
            // 拋出致命錯誤或回傳一個空的實例，但 iOS 26 不允許無參數 init
            fatalError("無法取得 UIWindowScene，Apple 登入無法顯示。")
        }
        
        // 5. 回傳該場景的主要視窗，若無視窗則建立一個「綁定該場景」的新視窗
        return targetScene.windows.first(where: { $0.isKeyWindow }) ?? UIWindow(windowScene: targetScene)
    }
}
