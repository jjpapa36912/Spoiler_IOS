//
//  spoilerApp.swift
//  spoiler
//
//  Created by 김동준 on 1/13/26.
//

import SwiftUI
import KakaoSDKCommon
import KakaoSDKAuth
import GoogleSignIn // 👈 import 추가


@main
struct spoilerApp: App {
    
    init() {
        // ✅ SDK 초기화는 잘 하셨습니다.
        KakaoSDK.initSDK(appKey: "67cce0adbd8a7990ab1f0e9392bef891")
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                // 👇 [필수] 이 부분이 추가되어야 앱으로 돌아왔을 때 로그인이 완료됩니다.
                .onOpenURL { url in
                    if (AuthApi.isKakaoTalkLoginUrl(url)) {
                        _ = AuthController.handleOpenUrl(url: url)
                    }
                    
                    // 2. 구글 로그인 URL 처리 (👇 여기 추가)
                    GIDSignIn.sharedInstance.handle(url)
                }
        }
    }
}
