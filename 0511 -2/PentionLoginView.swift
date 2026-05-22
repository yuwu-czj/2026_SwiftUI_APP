//
//  PentionRootView.swift
//  0511 -2
//
//  Created by 陳昱臻 on 2026/5/14.
//

import SwiftUI

// MARK: - 1. 版本定義
enum PentionAppVersion: String, CaseIterable, Identifiable {
    case version1 = "版本 1"
    case version2 = "版本 2"
    var id: String { rawValue }
}

// MARK: - 2. 根視圖 (Root)
@MainActor
struct PentionRootView: View {
    @StateObject private var auth = PentionAuthStore()
    @State private var selectedVersion: PentionAppVersion = .version2

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Group {
                switch selectedVersion {
                case .version1:
                    ContentView()
                case .version2:
                    versionTwoRoute
                }
            }
            .environmentObject(auth)
            .animation(.easeInOut, value: auth.route)
            .animation(.easeInOut, value: selectedVersion)
            .id(selectedVersion)

            versionSwitcher
                .padding(.top, 10)
                .padding(.trailing, 14)
        }
    }

    @ViewBuilder
    private var versionTwoRoute: some View {
        switch auth.route {
        case .signedOut:
            PentionLoginView()
        case .needsProfileSetup:
            PentionProfileSetupView()
        case .signedIn:
            // 當 auth.continueAsGuest() 被呼叫，route 變為 .signedIn
            // SwiftUI 會在這裡自動幫你切換到 PentionMainView
            PentionMainView()
        }
    }

    private var versionSwitcher: some View {
        Menu {
            Picker("切換版本", selection: $selectedVersion) {
                ForEach(PentionAppVersion.allCases, id: \.self) { version in
                    Text(version.rawValue).tag(version)
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(selectedVersion.rawValue)
                    .font(.caption.weight(.semibold))
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.regularMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.gray.opacity(0.18), lineWidth: 1))
        }
        .tint(.primary)
    }
}

// MARK: - 3. 登入視圖 (Login)
struct PentionLoginView: View {
    @EnvironmentObject private var auth: PentionAuthStore
    @State private var isRegistering = false
    @State private var nickname = ""
    @State private var userID = ""
    @State private var password = ""
    @State private var role = "一般用戶"

    private let roles = ["一般用戶", "學校師生"]

    private var canSubmit: Bool {
        !userID.trimmingCharacters(in: .whitespaces).isEmpty &&
        password.count >= 6 &&
        (!isRegistering || !nickname.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.mint.opacity(0.28), Color(.systemBackground)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 14) {
                        ZStack {
                            Circle().fill(Color.mint.gradient).frame(width: 92, height: 92).shadow(color: .mint.opacity(0.35), radius: 12, y: 7)
                            Image(systemName: "leaf.fill").font(.system(size: 44)).foregroundStyle(.white)
                        }
                        Text("Pention").font(.system(size: 36, weight: .black, design: .rounded))
                        Text("同步筆記、行程與訊息，也可以先用訪客模式。").font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }.padding(.top, 24)

                    VStack(spacing: 12) {
                        Button { auth.startAppleSignIn() } label: { Label("使用 Apple 登入", systemImage: "applelogo").font(.headline).frame(maxWidth: .infinity).padding().background(Color.primary).foregroundStyle(Color(.systemBackground)).clipShape(RoundedRectangle(cornerRadius: 8)) }
                        Button { auth.startGoogleSignIn() } label: { Label("使用 Google 登入", systemImage: "g.circle.fill").font(.headline).frame(maxWidth: .infinity).padding().background(Color(.systemBackground)).foregroundStyle(.primary).clipShape(RoundedRectangle(cornerRadius: 8)).overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.28), lineWidth: 1)) }
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Picker("模式", selection: $isRegistering) { Text("登入").tag(false); Text("第一次註冊").tag(true) }.pickerStyle(.segmented)
                        if isRegistering {
                            TextField("顯示名稱 / 暱稱", text: $nickname).textFieldStyle(.roundedBorder)
                            Picker("身分", selection: $role) { ForEach(roles, id: \.self) { Text($0).tag($0) } }.pickerStyle(.segmented)
                        }
                        TextField("Pention ID", text: $userID).textFieldStyle(.roundedBorder).textInputAutocapitalization(.never).onChange(of: userID) { _, newValue in auth.checkIDAvailability(userID: newValue) }
                        SecureField("密碼（至少 6 個字元）", text: $password).textFieldStyle(.roundedBorder)
                        Button { isRegistering ? auth.register(displayName: nickname, userID: userID, password: password, role: role) : auth.signIn(userID: userID, password: password) } label: { Text(isRegistering ? "建立帳號並開始使用" : "用 ID 和密碼登入").font(.headline).frame(maxWidth: .infinity).padding().background(canSubmit ? Color.mint : Color(.systemGray5)).foregroundStyle(canSubmit ? .white : .secondary).clipShape(RoundedRectangle(cornerRadius: 8)) }.disabled(!canSubmit || auth.isLoading)
                    }.padding(16).background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))

                    Button("不登入，使用訪客模式") { auth.continueAsGuest() }.font(.subheadline.weight(.semibold)).buttonStyle(.borderless)
                }.padding(.horizontal, 24).padding(.vertical, 30)
            }
        }
    }
}

// MARK: - 4. 設定視圖 (ProfileSetup)
struct PentionProfileSetupView: View {
    @EnvironmentObject private var auth: PentionAuthStore
    @State private var nickname = ""
    @State private var userID = ""
    @State private var password = ""
    @State private var role = "一般用戶"

    var body: some View {
        Form {
            Section("設定基本資料") {
                TextField("顯示名稱", text: $nickname)
                TextField("Pention ID", text: $userID).onChange(of: userID) { _, newValue in auth.checkIDAvailability(userID: newValue) }
                if auth.isIDTaken { Text("⚠️ ID 已被佔用").font(.caption).foregroundColor(.red) }
                SecureField("密碼", text: $password)
            }
            Button("完成設定") { auth.completeProviderProfile(displayName: nickname, userID: userID, password: password, role: role) }.disabled(userID.isEmpty || password.count < 6 || auth.isIDTaken)
        }.navigationTitle("基本設定")
    }
}

// MARK: - 5. 預覽
#Preview {
    PentionRootView()
        .environmentObject(PentionAuthStore())
}
