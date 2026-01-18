import SwiftUI
import Combine
import KakaoSDKUser
import KakaoSDKAuth
import NaverThirdPartyLogin
import GoogleSignIn
import AuthenticationServices

// MARK: - 1. CONFIG & EXTENSIONS (디자인 시스템)

extension Color {
    static let spoilerBlack = Color(hex: "121212")
    static let spoilerDarkGray = Color(hex: "1E1E1E")
    static let spoilerLime = Color(hex: "CEFF00") // MZ 시그니처 컬러
    static let spoilerWhite = Color(hex: "FFFFFF")
    
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var rgbValue: UInt64 = 0
        scanner.scanHexInt64(&rgbValue)
        let r = Double((rgbValue & 0xFF0000) >> 16) / 255.0
        let g = Double((rgbValue & 0x00FF00) >> 8) / 255.0
        let b = Double(rgbValue & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}


// 1. 도서관 (목록 화면)
struct LibraryView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.spoilerBlack.ignoresSafeArea()
                
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 20) {
                        ForEach(viewModel.archiveList) { story in
                            NavigationLink(destination: StoryReaderView(storyId: story.id, title: story.title)) {
                                ArchiveCard(story: story)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("명예의 전당")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                viewModel.fetchArchive() // 화면 켜지면 목록 불러오기
            }
        }
        .accentColor(.spoilerLime) // 네비게이션 버튼 색상
        .navigationViewStyle(.stack) // 👈 [핵심] 여기에 이 줄을 추가하세요!

    }
}

// 카드 디자인
// LibraryView.swift

struct ArchiveCard: View {
    let story: ArchiveStory
    
    // 랜덤 색상 생성을 위한 computed property
    var randomGradient: LinearGradient {
        let colors: [Color] = [.purple, .blue, .green, .orange, .pink]
        let c1 = colors.randomElement() ?? .spoilerLime
        let c2 = colors.randomElement() ?? .black
        return LinearGradient(colors: [c1.opacity(0.8), c2.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 1. 표지 영역
            ZStack(alignment: .bottomLeading) {
                Rectangle()
                    .fill(randomGradient) // 랜덤 색상
                    .frame(height: 160)
                
                // 장르 태그
                Text(story.genre)
                    .font(.caption2)
                    .fontWeight(.bold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.ultraThinMaterial)
                    .foregroundColor(.white)
                    .cornerRadius(4)
                    .padding(10)
            }
            
            // 2. 정보 영역
            VStack(alignment: .leading, spacing: 6) {
                Text(story.title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                
                HStack {
                    Image(systemName: "calendar")
                    Text(story.finishedAt.prefix(10))
                }
                .font(.caption)
                .foregroundColor(.gray)
            }
            .padding(12)
        }
        .background(Color.spoilerDarkGray)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.3), radius: 5, x: 0, y: 5)
    }
}

// 2. 리더 뷰 (책 읽기 화면)
struct StoryReaderView: View {
    let storyId: Int
    let title: String
    @State private var lines: [StoryLineDetail] = []
    
    var body: some View {
        ZStack {
            Color.spoilerBlack.ignoresSafeArea()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // 제목 섹션
                    Text(title)
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundColor(.spoilerLime)
                        .padding(.bottom, 20)
                    
                    if lines.isEmpty {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .spoilerLime))
                            .frame(maxWidth: .infinity)
                            .padding(.top, 50)
                    } else {
                        // 문장들 나열
                        ForEach(lines) { line in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(line.content)
                                    .font(.system(size: 18, weight: .regular))
                                    .lineSpacing(6)
                                    .foregroundColor(.white)
                                
                                Text("- by \(line.authorName)")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                            }
                            .padding()
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(8)
                        }
                        
                        // 엔딩 마크
                        HStack {
                            Rectangle().frame(height: 1).foregroundColor(.gray)
                            Text("THE END").font(.caption).foregroundColor(.gray)
                            Rectangle().frame(height: 1).foregroundColor(.gray)
                        }
                        .padding(.top, 40)
                    }
                }
                .padding(24)
            }
        }
        .onAppear {
            loadDetail()
        }
    }
    
    // 상세 내용 로딩
    func loadDetail() {
        Task {
            do {
                // NetworkManager를 통해 상세 내용 호출 (Endpoint는 예시)
                let detail: StoryDetail = try await NetworkManager.shared.request(urlPath: "/api/v1/archive/\(storyId)")
                DispatchQueue.main.async {
                    self.lines = detail.lines
                }
            } catch {
                print("상세 로드 실패")
            }
        }
    }
}

// MARK: - 2. MODELS (데이터 구조)

// MARK: - 2. MODELS (데이터 구조)

struct UserInfo: Codable {
    let nickname: String
    let profileImage: String?
    var heartCount: Int // 👈 let을 var로 변경! (투표할 때마다 숫자가 변해야 하므로)
    let ranking: Int    // 랭킹도 나중에 변할 수 있다면 var로 바꿔도 좋습니다.
}

struct StoryContext: Identifiable {
    let id = UUID()
    let prevImage: String // AI 이미지 URL (더미)
    let prevText: String  // 이전까지의 스토리
    let turn: Int         // 현재 턴 (1~4)
    let timeLeft: String  // 남은 시간
}

struct Comment: Identifiable, Codable {
    let id: Int
    let author: String
    let content: String
    var likes: Int
    var isLiked: Bool
    
    // 👇 이 부분이 핵심입니다! (이름표 바꿔치기)
    enum CodingKeys: String, CodingKey {
        case id
        case author
        case content
        case likes
        case isLiked = "liked" // 서버의 "liked"를 내 "isLiked"에 연결
    }
}

// 소셜 로그인 요청 모델
struct SocialLoginRequest: Codable {
    let email: String?
    let nickname: String?
    let socialId: String
    let socialType: String
    let profileImageUrl: String?
}

struct LoginResponse: Codable {
    let accessToken: String
    let refreshToken: String // 🚨 [추가] 재발급을 위한 토큰
    let userId: Int
}

struct ArchiveStory: Identifiable, Codable {
    let id: Int
    let title: String
    let genre: String
    let finishedAt: String
}

struct StoryDetail: Codable {
    let id: Int
    let title: String
    let lines: [StoryLineDetail]
}

struct StoryLineDetail: Identifiable, Codable {
    let id: Int
    let content: String
    let authorName: String
    let turnOrder: Int
}
class NetworkManager {
    static let shared = NetworkManager()
    
    // 서버 주소
    private var baseURL: String {
        #if DEBUG
        return "http://127.0.0.1:9090"
        #else
        return "http://13.124.208.108:9090" // TODO: 실제 서버 주소 입력
        #endif
    }
    
    // 🔥 [추가] 중복 리프레시 방지를 위한 Task 저장소
    private var refreshTask: Task<Bool, Error>?
    
    // 🔥 [추가] 강제 로그아웃 알림 이름 정의
    static let authFailedNotification = Notification.Name("AuthFailedNotification")
    
    // API 호출 공통 함수 (토큰 만료 시 자동 재발급 처리)
    // NetworkManager.swift 내부의 request 함수 교체
    private init() {} // Singleton
        
        func request<T: Decodable>(urlPath: String, method: String = "GET", body: Data? = nil) async throws -> T {
            guard let url = URL(string: "\(baseURL)\(urlPath)") else {
                throw URLError(.badURL)
            }
            
            var request = URLRequest(url: url)
            request.httpMethod = method
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            
            // 1. 헤더 설정
            if let token = UserDefaults.standard.string(forKey: "accessToken") {
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            }
            
            if let body = body { request.httpBody = body }
            
            // 2. 요청 실행
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw URLError(.badServerResponse)
            }
            
            // 3. 401 에러 (토큰 만료) 발생 시 처리 로직
            if httpResponse.statusCode == 401 {
                print("🔄 [401 감지] 토큰 재발급 로직 진입...")
                
                // 🔥 리프레시 시도 (중복 방지 로직 포함)
                let isRefreshed = try await performTokenRefresh()
                
                if isRefreshed {
                    print("✅ [재요청] 새 토큰으로 API 다시 호출합니다.")
                    // 새 토큰으로 헤더 갈아끼우기
                    if let newToken = UserDefaults.standard.string(forKey: "accessToken") {
                        request.setValue("Bearer \(newToken)", forHTTPHeaderField: "Authorization")
                    }
                    
                    // 재요청
                    let (retryData, retryResponse) = try await URLSession.shared.data(for: request)
                    
                    // 재요청도 실패하면? -> 진짜 로그아웃
                    if let retryHttpResponse = retryResponse as? HTTPURLResponse, retryHttpResponse.statusCode == 401 {
                        print("🚨 [치명적 오류] 재발급 후 재요청도 401입니다. 강제 로그아웃.")
                        postLogoutNotification()
                        throw URLError(.userAuthenticationRequired)
                    }
                    
                    // 성공 시 데이터 반환
                    return try JSONDecoder().decode(T.self, from: retryData)
                } else {
                    print("🚨 [재발급 실패] 리프레시 토큰도 만료되었습니다.")
                    postLogoutNotification()
                    throw URLError(.userAuthenticationRequired)
                }
            }
            
            // 4. 정상 응답 처리
            if !(200...299).contains(httpResponse.statusCode) {
                print("❌ [API 에러] 상태 코드: \(httpResponse.statusCode)")
                
                // 만약 서버가 500 에러 등을 뱉어도 JSON 형식일 수 있으므로 디버깅용 로그
                if let str = String(data: data, encoding: .utf8) {
                    print("BODY: \(str)")
                }
                throw URLError(.badServerResponse)
            }
            
            return try JSONDecoder().decode(T.self, from: data)
        }
    
    // 🔥 [핵심] 토큰 갱신 함수 (Task를 사용하여 중복 요청 방지)
        private func performTokenRefresh() async throws -> Bool {
            // 이미 진행 중인 리프레시 작업이 있다면 그 결과를 기다림 (Wait)
            if let existingTask = refreshTask {
                print("⏳ 이미 리프레시 진행 중. 대기합니다...")
                return try await existingTask.value
            }
            
            // 새로운 리프레시 작업 시작
            let task = Task<Bool, Error> {
                guard let refreshToken = UserDefaults.standard.string(forKey: "refreshToken"),
                      let url = URL(string: "\(baseURL)/api/v1/auth/refresh") else {
                    return false
                }
                
                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                let body = ["refreshToken": refreshToken]
                request.httpBody = try? JSONSerialization.data(withJSONObject: body)
                
                do {
                    let (data, response) = try await URLSession.shared.data(for: request)
                    guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                        return false
                    }
                    
                    if let json = try? JSONSerialization.jsonObject(with: data) as? [String: String],
                       let newAccessToken = json["accessToken"] {
                        
                        UserDefaults.standard.set(newAccessToken, forKey: "accessToken")
                        
                        // 리프레시 토큰도 새로 왔다면 교체 (Rotation)
                        if let newRefreshToken = json["refreshToken"] {
                            UserDefaults.standard.set(newRefreshToken, forKey: "refreshToken")
                        }
                        print("✨ 토큰 갱신 성공 및 저장 완료")
                        return true
                    }
                } catch {
                    return false
                }
                return false
            }
            
            // 작업 저장
            self.refreshTask = task
            
            // 작업 실행 및 결과 대기
            let result = try await task.value
            
            // 작업 완료 후 초기화 (다음 요청을 위해)
            self.refreshTask = nil
            
            return result
        }
        
        // 로그아웃 신호 보내기
        private func postLogoutNotification() {
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: NetworkManager.authFailedNotification, object: nil)
            }
        }
    
    // Refresh Token으로 새 Access Token 받아오는 함수
    private func refreshToken() async -> Bool {
        guard let refreshToken = UserDefaults.standard.string(forKey: "refreshToken"),
              let url = URL(string: "\(baseURL)/api/v1/auth/refresh") else { return false }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        // 바디에 리프레시 토큰 담아 전송
        let body = ["refreshToken": refreshToken]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else { return false }
            
            // 새 토큰 파싱 후 저장
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: String],
               let newAccessToken = json["accessToken"] {
                UserDefaults.standard.set(newAccessToken, forKey: "accessToken")
                // 리프레시 토큰도 새로 주면 같이 저장
                if let newRefreshToken = json["refreshToken"] {
                    UserDefaults.standard.set(newRefreshToken, forKey: "refreshToken")
                }
                print("✅ 토큰 갱신 성공!")
                return true
            }
        } catch { return false }
        
        return false
    }
}


struct MyPageView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.spoilerBlack.ignoresSafeArea()
                
                VStack(spacing: 30) {
                    
                    // 1. 프로필 영역
                    VStack(spacing: 16) {
                        Circle()
                            .fill(Color.spoilerDarkGray)
                            .frame(width: 100, height: 100)
                            .overlay(
                                Image(systemName: viewModel.isGuest ? "person.crop.circle.badge.questionmark" : "person.crop.circle")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 60)
                                    .foregroundColor(.gray)
                            )
                            .overlay(
                                Circle()
                                    .stroke(Color.spoilerLime, lineWidth: 2)
                            )
                        
                        if viewModel.isGuest {
                            Text("방문자 (Guest)")
                                .font(.title2)
                                .bold()
                                .foregroundColor(.white)
                            
                            Text("로그인하면 내 스토리를 기록할 수 있어요")
                                .font(.caption)
                                .foregroundColor(.gray)
                        } else {
                            Text(viewModel.currentUser?.nickname ?? "알 수 없음")
                                .font(.title2)
                                .bold()
                                .foregroundColor(.white)
                            
                            // 회원일 때만 보여주는 스탯 예시
                            HStack(spacing: 20) {
                                StatView(title: "투표권", value: "\(viewModel.currentUser?.heartCount ?? 0)")
                                Rectangle().frame(width: 1, height: 30).foregroundColor(.gray)
                                StatView(title: "랭킹", value: "\(viewModel.currentUser?.ranking ?? 0)위")
                            }
                            .padding(.top, 10)
                        }
                    }
                    .padding(.top, 50)
                    
                    Spacer()
                    
                    // 2. 버튼 영역 (게스트 vs 소셜로그인 분기)
                    VStack(spacing: 16) {
                        if viewModel.isGuest {
                            // [게스트] -> 로그인 하러 가기
                            Button(action: {
                                viewModel.logout() // 상태 초기화 -> 로그인 화면으로 이동
                            }) {
                                HStack {
                                    Image(systemName: "arrow.right.circle.fill")
                                    Text("로그인 / 회원가입 하러가기")
                                        .bold()
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(Color.spoilerLime)
                                .foregroundColor(.black)
                                .cornerRadius(16)
                            }
                        } else {
                            // [소셜 회원] -> 로그아웃
                            Button(action: {
                                viewModel.logout()
                            }) {
                                Text("로그아웃")
                                    .bold()
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 56)
                                    .background(Color.spoilerDarkGray)
                                    .foregroundColor(.red) // 경고 색상
                                    .cornerRadius(16)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(Color.red.opacity(0.5), lineWidth: 1)
                                    )
                            }
                            
                            // (선택사항) 회원탈퇴 버튼 등 추가 가능
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)
                    
                    // 👇 [테스트용] 강제 마감 버튼 추가
                    // MyPageView.swift 내 강제 마감 버튼 액션

                    Button(action: {
                        Task {
                            do {
                                let _: [String: String] = try await NetworkManager.shared.request(
                                    urlPath: "/api/v1/game/test/archive",
                                    method: "POST"
                                )
                                print("✅ 서버 마감 명령 성공")
                                
                                // 🔥 [중요] 서버가 DB 커밋을 완료할 시간을 아주 잠깐(0.5초) 기다려줍니다.
                                try await Task.sleep(nanoseconds: 500_000_000)
                                
                                DispatchQueue.main.async {
                                    // 1. 이제 리셋된 투표권(3개)을 가져옵니다.
                                    if !viewModel.isGuest {
                                        viewModel.fetchUserInfo()
                                    }
                                    
                                    // 2. 소설 본문 및 아카이브 새로고침
                                    viewModel.fetchGameContext()
                                    viewModel.fetchArchive()
                                    
                                    print("✅ 모든 데이터 동기화 완료 (투표권 3개 확인)")
                                }
                            } catch {
                                print("❌ 실패: \(error)")
                            }
                        }
                    }){
                            Text("🔥 (관리자) 이번 주 강제 마감")
                                .font(.caption)
                                .bold()
                                .foregroundColor(.gray)
                                .padding()
                                .background(Color.black.opacity(0.3))
                                .cornerRadius(8)
                        }
                        .padding(.top, 20)
                }
            }
            .navigationTitle("마이페이지")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack) // 👈 [핵심] 여기에도 추가!

    }
}

// 스탯 표시용 작은 뷰 컴포넌트
struct StatView: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack {
            Text(value)
                .font(.headline)
                .foregroundColor(.spoilerLime)
            Text(title)
                .font(.caption)
                .foregroundColor(.gray)
        }
    }
}
// MARK: - 3. VIEW MODELS (로직)


struct VoteResponse: Codable {
    let message: String
    let remainingHearts: Int
}
class AppViewModel: ObservableObject {
    @Published var serverStartTime: Date? // 서버에서 받은 시작 시간 저장

    @Published var isLoggedIn = false
        @Published var currentUser: UserInfo?
        @Published var isGuest = false

        // 게임 데이터
        @Published var currentContext: StoryContext?
        @Published var comments: [Comment] = []
        
        // ⏰ 시간/턴 관리
        @Published var timeString: String = "00:00:00"
        @Published var currentTurnDisplay: Int = 1
        
        private var timer: Timer?
        @Published var archiveList: [ArchiveStory] = []
    @Published var lastLocalTurn: Int = -1

        // 🔥 [수정] 턴 변경 중인지 체크하는 플래그 (중복 요청 방지)
        private var isTurnChanging = false
    private var cancellables = Set<AnyCancellable>()
    @Published var showSessionExpiredAlert = false

        // 서버 URL
        private var baseURL: String {
            #if DEBUG
            return "http://127.0.0.1:9090"
            #else
            return "http://13.124.208.108:9090" // 실제 서버 IP 확인 필수
            #endif
        }
    init() {
            // 1. 기존 로그인 상태 체크
            if UserDefaults.standard.string(forKey: "accessToken") != nil {
                self.isLoggedIn = true
                self.fetchUserInfo()
            }
            
            startTimer()
            fetchGameContext()
            
            // 🔥 [여기에 코드 추가] 강제 로그아웃 감지 리스너
            setupAuthObserver()
        }
    private func setupAuthObserver() {
            NotificationCenter.default.publisher(for: NetworkManager.authFailedNotification)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in
                    print("🚨 세션 만료 -> 알림창 표시")
                    // 바로 logout() 하지 않고, 알림창을 먼저 띄움
                    self?.showSessionExpiredAlert = true
                }
                .store(in: &cancellables)
        }
    func confirmLogout() {
            self.logout()
            self.showSessionExpiredAlert = false
        }
        
        // MARK: - ⏰ 타이머 로직 (핵심 수정됨)
        func startTimer() {
            // 초기 실행
            updateGameStatus()
            
            // 1초마다 반복 (타이머 표시용)
            timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                self.updateGameStatus()
            }
            
            // 5초마다 데이터 갱신 (Polling)
            // 🚨 중요: 턴이 바뀌는 시점(00:00:00 근처)에는 이 폴링이 덮어쓰지 않도록 방어 코드 추가
            Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { _ in
                if !self.isTurnChanging {
                    self.fetchGameContext(isTurnChange: false)
                }
            }
        }
        
        // 1초마다 실행되는 함수
    // updateGameStatus 함수 전체 교체
    // iOS AppViewModel의 updateGameStatus 예시 로직
    func updateGameStatus() {
        guard let startTime = serverStartTime else { return }
        let now = Date()
        
        // 시작 시간으로부터 몇 초가 지났나?
        let diff = Int(now.timeIntervalSince(startTime))
        
        // 🔥 30분(1800초) 기준 현재 턴 및 남은 시간
        let turn = (diff / 1800) + 1
        let remain = 1800 - (diff % 1800)
        
        DispatchQueue.main.async {
            // 턴 변경 감지
            if self.lastLocalTurn != -1 && self.lastLocalTurn != turn {
                if !self.isTurnChanging {
                    self.handleTurnEnd()
                }
            }
            
            self.lastLocalTurn = turn
            self.currentTurnDisplay = min(turn, 72)
            
            if self.isTurnChanging {
                self.timeString = "데이터 동기화 중..."
            } else if turn > 72 {
                self.timeString = "시즌 마감"
            } else {
                // 시:분:초 포맷 (어차피 30분이라 시(H)는 항상 00)
                let h = remain / 3600
                let m = (remain % 3600) / 60
                let s = remain % 60
                self.timeString = String(format: "%02d:%02d:%02d", h, m, s)
            }
        }
    }

    private func handleTurnEnd() {
        self.isTurnChanging = true
        DispatchQueue.main.async { self.comments = [] }
        
        // 🔥 서버가 정각에 돌고 나서 DB를 다 고칠 때까지 7초 정도 넉넉히 기다립니다.
        DispatchQueue.main.asyncAfter(deadline: .now() + 7.0) {
            self.fetchGameContext(isTurnChange: true)
            if !self.isGuest { self.fetchUserInfo() } // 하트 리셋 결과 가져오기
        }
    }

        // MARK: - 📡 서버 데이터 가져오기
    func fetchGameContext(isTurnChange: Bool = false) {
        Task {
            do {
                let response: GameContextResponse = try await NetworkManager.shared.request(urlPath: "/api/v1/game/context")
                
                DispatchQueue.main.async {
                    // 1. 날짜 파싱 (서버의 yyyy-MM-dd'T'HH:mm:ss 대응)
                    let formatter = DateFormatter()
                    formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
                    formatter.timeZone = TimeZone(identifier: "Asia/Seoul")

                    if let dateStr = response.startTime, let date = formatter.date(from: dateStr) {
                        self.serverStartTime = date
                        print("✅ 시작시간 동기화 성공: \(date)")
                    } else {
                        print("⚠️ 서버에서 시작시간을 안 줬거나 포맷이 틀림: \(response.startTime ?? "nil")")
                        self.serverStartTime = Date() // 임시 방편
                    }

                    self.currentTurnDisplay = response.turn
                    self.currentContext = StoryContext(prevImage: "", prevText: response.prevText, turn: response.turn, timeLeft: "")
                    self.comments = response.comments
                    
                    if isTurnChange { self.isTurnChanging = false }
                }
            } catch {
                print("❌ 로드 실패: \(error)")
            }
        }
    }

        // MARK: - 📝 스포일러(글) 작성 함수 (문제 3 해결)
        func submitLine(text: String) {
            guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
            
            // 1. 낙관적 업데이트 (UI에 먼저 추가)
            let tempId = Int.random(in: -10000 ... -1)
            let newComment = Comment(
                id: tempId,
                author: currentUser?.nickname ?? "나",
                content: text,
                likes: 0,
                isLiked: false
            )
            
            withAnimation {
                comments.insert(newComment, at: 0)
            }
            
            Task {
                do {
                    // 🚨 [체크] 서버가 받는 JSON 형식이 { "content":String } 인지 확인
                    let body: [String: Any] = ["content": text]
                    let bodyData = try JSONSerialization.data(withJSONObject: body)
                    
                    // POST 요청
                    // 반환 타입이 String인지, JSON 객체인지 서버 코드 확인 필요.
                    // 보통 성공 시 200 OK만 오면 되므로 반환값 무시하거나 String 처리
                    let _: String? = try await NetworkManager.shared.request(
                        urlPath: "/api/v1/game/comment",
                        method: "POST",
                        body: bodyData
                    )
                    
                    print("✅ 글 작성 성공. 서버 반영 대기 중...")
                    
                    // 2. 서버 DB 저장 시간 대기 (0.5초 -> 1.0초로 여유 있게 변경)
                    try await Task.sleep(nanoseconds: 1_000_000_000) // 1초 대기
                    
                    // 3. 진짜 데이터 다시 불러오기 (내가 쓴 글의 진짜 ID와 시간을 받아오기 위해)
                    self.fetchGameContext()
                    
                } catch {
                    print("❌ 글 작성 실패: \(error)")
                    
                    // 실패 시 UI에서 삭제 (롤백)
                    DispatchQueue.main.async {
                        if let index = self.comments.firstIndex(where: { $0.id == tempId }) {
                            self.comments.remove(at: index)
                        }
                        // TODO: 사용자에게 에러 알림 (Toast 등) 띄우기
                    }
                }
            }
        }

    // AppViewModel 클래스 안에 아래 함수를 추가하세요.

    // MARK: - 🚪 로그아웃 / 초기화 로직
    func logout() {
        // 1. 저장된 토큰 삭제
        UserDefaults.standard.removeObject(forKey: "accessToken")
        UserDefaults.standard.removeObject(forKey: "refreshToken")
        UserDefaults.standard.removeObject(forKey: "userId")
        
        // 2. 메모리 상의 데이터 초기화 (UI 즉시 반영)
        DispatchQueue.main.async {
            self.currentUser = nil
            self.isGuest = false
            self.isLoggedIn = false // -> ContentView에서 LoginView로 화면 전환됨
        }
        
        print("👋 로그아웃 완료 (로그인 화면으로 이동)")
    }
    // MARK: - [구글] 로그인 로직
       func loginWithGoogle() {
           // 현재 화면(ViewController) 가져오기
           guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                 let rootVC = windowScene.windows.first?.rootViewController else { return }
           
           // 구글 로그인 창 띄우기
           GIDSignIn.sharedInstance.signIn(withPresenting: rootVC) { result, error in
               if let error = error {
                   print("❌ 구글 로그인 실패: \(error.localizedDescription)")
                   return
               }
               
               guard let user = result?.user else { return }
               
               // ⭐️ 가장 큰 프로필 이미지 가져오기
               let profileUrl = user.profile?.imageURL(withDimension: 320)?.absoluteString
               
               // 서버로 보낼 요청 객체 생성
               let request = SocialLoginRequest(
                   email: user.profile?.email,
                   nickname: user.profile?.name ?? "구글유저",
                   socialId: user.userID ?? "",     // 구글 고유 ID
                   socialType: "GOOGLE",            // 백엔드에서 구분하는 값
                   profileImageUrl: profileUrl
               )
               
               print("✅ 구글 로그인 성공 -> 서버로 전송 중...")
               self.sendSocialLogin(request: request)
           }
       }

       // MARK: - [애플] 로그인 결과 처리 로직
       func handleAppleLogin(result: Result<ASAuthorization, Error>) {
           switch result {
           case .success(let auth):
               if let credential = auth.credential as? ASAuthorizationAppleIDCredential {
                   
                   // 애플은 '첫 로그인' 때만 이름/이메일을 줍니다. (이후엔 nil)
                   // 따라서 이름이 없으면 "애플유저" 등으로 처리하거나, 기존 저장된 닉네임을 써야 합니다.
                   var nickname = "애플유저"
                   if let name = credential.fullName {
                       nickname = "\(name.familyName ?? "")\(name.givenName ?? "")".trimmingCharacters(in: .whitespaces)
                       if nickname.isEmpty { nickname = "애플유저" }
                   }
                   
                   let request = SocialLoginRequest(
                       email: credential.email,
                       nickname: nickname,
                       socialId: credential.user, // 애플 고유 ID (User Identifier)
                       socialType: "APPLE",
                       profileImageUrl: nil // 애플은 프로필 사진을 안 줍니다.
                   )
                   
                   print("✅ 애플 로그인 성공 -> 서버로 전송 중...")
                   self.sendSocialLogin(request: request)
               }
           case .failure(let error):
               print("❌ 애플 로그인 실패: \(error.localizedDescription)")
           }
       }
    
    func fetchArchive() {
        Task {
            do {
                let list: [ArchiveStory] = try await NetworkManager.shared.request(urlPath: "/api/v1/archive")
                DispatchQueue.main.async {
                    self.archiveList = list
                }
            } catch {
                print("아카이브 로드 실패: \(error)")
            }
        }
    }
    
   
    // MARK: - ⏰ 실시간 게임 상태 업데이트 (1초마다 실행)
    // AppViewModel.swift

    
        // MARK: - 📡 서버에서 최신 게임 데이터 가져오기
        func fetchGameContext() {
            Task {
                do {
                    // 1. 서버에 요청 (GET /api/v1/game/context)
                    let response: GameContextResponse = try await NetworkManager.shared.request(urlPath: "/api/v1/game/context")
                    
                    DispatchQueue.main.async {
                        // 값이 있을 때만 파싱 시도
                        if let startTimeStr = response.startTime {
                            let formatter = ISO8601DateFormatter()
                            formatter.formatOptions = [.withInternetDateTime, .withDashSeparatorInDate, .withColonSeparatorInTime]
                            
                            let fallbackFormatter = DateFormatter()
                            fallbackFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
                            fallbackFormatter.timeZone = TimeZone(identifier: "Asia/Seoul")

                            if let date = formatter.date(from: startTimeStr) {
                                self.serverStartTime = date
                            } else if let date = fallbackFormatter.date(from: startTimeStr) {
                                self.serverStartTime = date
                            }
                        } else {
                            // 🔥 만약 startTime이 null로 오면 임시로 현재 시간이라도 넣어줍니다 (에러 방지)
                            print("⚠️ 서버에서 startTime이 null로 내려왔습니다. 현재 시간으로 대체합니다.")
                            self.serverStartTime = Date()
                        }

                        self.currentTurnDisplay = response.turn
                        // 3. 스토리 업데이트 (베댓이 합쳐진 전체 본문)
                        self.currentContext = StoryContext(
                            prevImage: "", // 나중에 이미지 있으면 여기 연결
                            prevText: response.prevText,
                            turn: response.turn,
                            timeLeft: "" // 타이머 로직이 따로 돌므로 비워둠
                        )
                        
                        // 4. 댓글 목록 교체
                        // (새로운 턴이 시작되었으므로 서버가 빈 리스트, 혹은 막 작성된 새 댓글들을 줌)
                        self.comments = response.comments
                    }
                } catch {
                    print("❌ 게임 데이터 불러오기 실패: \(error)")
                }
            }
        }
    
    deinit {
        timer?.invalidate()
    }
    
    // MARK: - Game Logic (Mock)
    
    
    // 1. 투표 함수 수정 (UUID -> Int)
    // AppViewModel.swift 수정

    func vote(commentId: Int) {
        // 1. 투표권 체크
        guard let currentHearts = currentUser?.heartCount, currentHearts > 0 else {
            print("❌ 투표권이 없습니다.")
            return
        }

        if let index = comments.firstIndex(where: { $0.id == commentId }) {
            Task {
                do {
                    let url = "/api/v1/game/vote/\(commentId)"
                    
                    // 🔥 [String: Any] 대신 VoteResponse를 사용합니다.
                    let res: VoteResponse = try await NetworkManager.shared.request(urlPath: url, method: "POST")
                    
                    DispatchQueue.main.async {
                        // 2. 서버에서 준 실제 남은 하트 개수로 동기화 (구조체 필드에 바로 접근)
                        self.currentUser?.heartCount = res.remainingHearts
                        
                        // 좋아요 UI 반영
                        self.comments[index].isLiked = true
                        self.comments[index].likes += 1
                        
                        print("✅ 투표 성공! 남은 투표권: \(res.remainingHearts)")
                    }
                } catch {
                    print("❌ 투표 서버 반영 실패: \(error.localizedDescription)")
                }
            }
        }
    }
        
        // 2. 글 작성 함수 수정
       
   
    // MARK: - Login Logic Refined
    
    // AppViewModel 내부
    func fetchUserInfo() {
        Task {
            do {
                let userInfo: UserInfo = try await NetworkManager.shared.request(urlPath: "/api/v1/users/me")
                DispatchQueue.main.async {
                    // 서버에서 새로 받은 3개짜리 하트 정보로 덮어쓰기
                    self.currentUser = userInfo
                    print("💖 하트 개수 갱신됨: \(userInfo.heartCount)개")
                }
            } catch {
                print("⚠️ 유저 정보 로드 실패: \(error)")
            }
        }
    }
    
    // AppViewModel 클래스 내부

        func sendSocialLogin(request: SocialLoginRequest) {
            // 1. 서버 URL 확인
            guard let url = URL(string: "\(baseURL)/api/v1/auth/social-login") else { return }
            
            var urlRequest = URLRequest(url: url)
            urlRequest.httpMethod = "POST"
            urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
            
            do {
                let jsonData = try JSONEncoder().encode(request)
                urlRequest.httpBody = jsonData
                
                print("📡 [로그인 요청] 서버로 전송 시도... (\(request.socialType))")
                
                // 2. 🔥 [핵심] 실제 서버 통신 코드 (Mock 코드는 지웠습니다)
                URLSession.shared.dataTask(with: urlRequest) { data, response, error in
                    if let error = error {
                        print("❌ 통신 에러: \(error.localizedDescription)")
                        return
                    }
                    
                    guard let data = data else { return }
                    
                    // 디버깅: 서버가 뭐라고 답했는지 찍어보기
                    if let jsonString = String(data: data, encoding: .utf8) {
                        print("📦 [서버 응답] \(jsonString)")
                    }
                    
                    do {
                        // 3. 서버가 준 '진짜 토큰' 파싱
                        let res = try JSONDecoder().decode(LoginResponse.self, from: data)
                        
                        DispatchQueue.main.async {
                            // 4. 진짜 토큰 저장
                            UserDefaults.standard.set(res.accessToken, forKey: "accessToken")
                            UserDefaults.standard.set(res.refreshToken, forKey: "refreshToken")
                            UserDefaults.standard.set(res.userId, forKey: "userId")
                            
                            print("✅ 로그인 성공! 진짜 토큰 저장 완료.")
                            
                            // 5. 상태 변경 -> 메인 화면 진입
                            self.isLoggedIn = true
                            self.isGuest = false
                            self.fetchUserInfo()
                        }
                    } catch {
                        print("❌ 응답 파싱 실패 (혹시 서버 에러?): \(error)")
                    }
                }.resume()
                
            } catch { print("JSON Encoding Error") }
        }
    // 소셜 SDK 호출 로직 (기존 코드 활용 + 최적화)
    func loginWithKakao() {
        if (UserApi.isKakaoTalkLoginAvailable()) {
            UserApi.shared.loginWithKakaoTalk {(oauthToken, error) in
                if let error = error { print(error) }
                else { self.fetchKakaoUserInfo() }
            }
        } else {
            UserApi.shared.loginWithKakaoAccount {(oauthToken, error) in
                if let error = error { print(error) }
                else { self.fetchKakaoUserInfo() }
            }
        }
    }
    
    private func fetchKakaoUserInfo() {
        UserApi.shared.me { [weak self] (user, error) in
            guard let self = self, let user = user else { return }
            let req = SocialLoginRequest(
                email: user.kakaoAccount?.email,
                nickname: user.kakaoAccount?.profile?.nickname,
                socialId: String(user.id ?? 0),
                socialType: "KAKAO",
                profileImageUrl: user.kakaoAccount?.profile?.profileImageUrl?.absoluteString
            )
            self.sendSocialLogin(request: req)
        }
    }
    
    // Google, Naver, Apple은 기존 코드 로직과 동일하게 연결 (생략 없이 사용 가능)
    // ... (이전 코드의 Google, Naver, Apple 핸들러를 여기에 포함시키면 됩니다)
}


// MARK: - 4. VIEWS (UI)

// ContentView.swift

struct ContentView: View {
    @StateObject var viewModel = AppViewModel()
    
    var body: some View {
        Group {
            if viewModel.isLoggedIn {
                MainTabView()
                    .environmentObject(viewModel)
            } else {
                LoginView(viewModel: viewModel)
            }
        }
        .preferredColorScheme(.dark)
        // 👇 [핵심] 어디서든 세션이 만료되면 이 알림창이 뜸
        .alert("로그인 만료", isPresented: $viewModel.showSessionExpiredAlert) {
            Button("확인", role: .cancel) {
                viewModel.confirmLogout() // 확인 누르면 로그인 화면으로 이동
            }
        } message: {
            Text("보안을 위해 로그아웃되었습니다.\n다시 로그인해 주세요.")
        }
    }
}

struct GameContextResponse: Codable {
    let turn: Int
    let startTime: String? // 🔥 여기를 옵셔널로 변경
    let prevText: String
    let comments: [Comment]
}

// MARK: [View] 로그인 화면 (Reskinned)
struct LoginView: View {
    @ObservedObject var viewModel: AppViewModel
    
    var body: some View {
        ZStack {
            Color.spoilerBlack.ignoresSafeArea()
            
            // 배경 그라데이션 효과 (Cyberpunk vibe)
            VStack {
                Circle()
                    .fill(Color.spoilerLime.opacity(0.2))
                    .frame(width: 300, height: 300)
                    .blur(radius: 60)
                    .offset(x: -100, y: -200)
                Spacer()
            }
            
            VStack(spacing: 30) {
                Spacer()
                
                // 타이포그래피 로고
                VStack(alignment: .leading, spacing: 0) {
                    Text("NEXT")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.spoilerLime)
                    Text("SPOILER")
                        .font(.system(size: 60, weight: .heavy))
                        .foregroundColor(.white)
                        .tracking(-2) // 자간 좁게
                    Text("너의 한 줄이 엔딩이 된다")
                        .font(.system(size: 16))
                        .foregroundColor(.gray)
                        .padding(.top, 10)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 30)
                
                Spacer()
                
                // 소셜 버튼 영역
                VStack(spacing: 16) {
                    // 1. 카카오 (기존)
                    SocialLoginButton(
                        title: "카카오로 계속하기",
                        iconName: "message.fill", // SF Symbol 예시 (실제 카카오 로고 이미지 쓰면 더 좋음)
                        bgColor: Color(hex: "FEE500"),
                        fgColor: .black
                    ) {
                        viewModel.loginWithKakao()
                    }                    // 2. 구글 (추가됨)
                    SocialLoginButton(
                        title: "Google로 계속하기",
                        iconName: "g.circle.fill",
                        bgColor: .white,
                        fgColor: .black
                    ) {
                        viewModel.loginWithGoogle()
                    }
                    
                    // 3. 애플 (추가됨 - Native Button 사용 권장)
                    SignInWithAppleButton(
                        .continue,
                        onRequest: { request in
                            request.requestedScopes = [.fullName, .email]
                        },
                        onCompletion: { result in
                            viewModel.handleAppleLogin(result: result)
                        }
                    )
                    .signInWithAppleButtonStyle(.white) // 다크모드 배경이라 버튼은 흰색 스타일
                    .frame(height: 56)
                    .cornerRadius(16)
                    // SocialLoginButton(type: .naver) { viewModel.loginWithNaver() }
                    // SocialLoginButton(type: .google) { viewModel.loginWithGoogle() }
                    // SocialLoginButton(type: .apple) ...
                    
                    // 데모용 임시 버튼
                    // LoginView 내부의 둘러보기 버튼 부분 찾아서 수정
                    Button(action: {
                        // 🚨 [수정] 게스트로 들어갈 땐 기존 토큰을 싹 지워야 함!
                        UserDefaults.standard.removeObject(forKey: "accessToken")
                        UserDefaults.standard.removeObject(forKey: "refreshToken")
                        UserDefaults.standard.removeObject(forKey: "userId")
                        
                        // 뷰모델 상태 변경 -> 메인 화면 진입
                        viewModel.isGuest = true
                        viewModel.isLoggedIn = true
                        viewModel.fetchGameContext() // 데이터 로딩 시작
                        
                    }) {
                        Text("둘러보기 (Guest)")
                            .font(.caption)
                            .foregroundColor(.gray.opacity(0.5))
                            .underline()
                    }
                    .padding(.top, 10)


                    
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 50)
            }
        }
    }
}

enum SocialType {
    case kakao, naver, google, apple
    
    var title: String {
        switch self {
        case .kakao: return "카카오로 계속하기"
        case .naver: return "네이버로 계속하기"
        case .google: return "Google로 계속하기"
        case .apple: return "Apple로 계속하기"
        }
    }
    
    var bgColor: Color {
        switch self {
        case .kakao: return Color(hex: "FEE500")
        case .naver: return Color(hex: "03C75A")
        case .google: return .white
        case .apple: return .white
        }
    }
    
    var fgColor: Color {
        switch self {
        case .naver: return .white
        default: return .black
        }
    }
}

// 커스텀 버튼 컴포넌트 (디자인 통일용)
struct SocialLoginButton: View {
    let title: String
    let iconName: String
    let bgColor: Color
    let fgColor: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: iconName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                
                Text(title)
                    .font(.system(size: 16, weight: .bold))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(bgColor)
            .foregroundColor(fgColor)
            .cornerRadius(16)
        }
    }
}

// MARK: [View] 메인 탭 뷰
struct MainTabView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    init() {
        // TabBar 커스텀
        UITabBar.appearance().backgroundColor = UIColor(Color.spoilerBlack)
        UITabBar.appearance().unselectedItemTintColor = UIColor.gray
    }
    
    var body: some View {
        TabView {
            GameView()
                .tabItem {
                    Image(systemName: "flame.fill")
                    Text("NOW")
                }
            
            LibraryView() // <- 여기 교체
                .tabItem {
                    Image(systemName: "books.vertical.fill")
                    Text("ARCHIVE")
                }
            
            MyPageView()
                .tabItem {
                    Image(systemName: "person.crop.circle")
                    Text("MY")
                }
        }
        .accentColor(.spoilerLime) // 탭 선택 색상
    }
}

// MARK: [View] 게임 화면 (핵심)
// MARK: [View] 게임 화면 (핵심)
struct GameView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showWritingSheet = false
    @State private var showLoginAlert = false // 🚨 [추가] 로그인 유도 알림창

    var body: some View {
        ZStack {
            // 배경: Deep Black
            Color.spoilerBlack.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 1. 상단 정보 (실시간 데이터 연동)
                HStack {
                    // ⏰ 실시간 턴 (뷰모델 연동)
                    Text("TURN \(viewModel.currentTurnDisplay)/72")
                        .font(.system(size: 14, weight: .bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.spoilerLime) // 포인트 컬러
                        .foregroundColor(.black)
                        .cornerRadius(20)
                    
                    Spacer()
                    
                    Image(systemName: "clock")
                        .foregroundColor(.gray)
                    
                    // ⏰ 실시간 카운트다운 (뷰모델 연동)
                    Text(viewModel.timeString)
                        .font(.monospacedDigit(.system(size: 16, weight: .medium))()) // 숫자 너비 고정
                        .foregroundColor(.white)
                }
                .padding()
                .background(Color.spoilerBlack) // 스크롤 시 상단바 배경 유지
                
                // 2. 메인 컨텐츠 (스토리 + 댓글)
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // (1) 현재 스토리 상황 텍스트
                        Text(viewModel.currentContext?.prevText ?? "로딩 중...")
                            .font(.system(size: 20, weight: .medium)) // 가독성 좋은 폰트
                            .lineSpacing(8)
                            .foregroundColor(.white)
                            .padding(.horizontal)
                            .padding(.top, 10)
                        
                        // 구분선
                        Divider()
                            .background(Color.gray.opacity(0.3))
                            .padding(.vertical, 10)
                        
                        // (2) 유저들의 댓글(드립) 리스트
                        LazyVStack(spacing: 16) {
                            if viewModel.comments.isEmpty {
                                // 댓글 없을 때 안내 문구
                                VStack(spacing: 10) {
                                    Image(systemName: "ellipsis.bubble")
                                        .font(.largeTitle)
                                        .foregroundColor(.gray)
                                    Text("아직 등록된 스포일러가 없어요.\n첫 번째 작가가 되어보세요!")
                                        .font(.system(size: 14))
                                        .foregroundColor(.gray)
                                        .multilineTextAlignment(.center)
                                }
                                .padding(.top, 40)
                            } else {
                                ForEach(viewModel.comments) { comment in
                                    CommentRow(comment: comment) {
                                        viewModel.vote(commentId: comment.id)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 100) // 하단 플로팅 버튼 가려지지 않게 여백 확보
                    }
                    .padding(.top)
                }
            }
            
            // 3. 하단 플로팅 작성 버튼
            VStack {
                Spacer()
                Button(action: {
                    // 🚨 [수정] 게스트 체크 로직
                    if viewModel.isGuest {
                        showLoginAlert = true // 게스트면 알림창 띄우기
                    } else {
                        showWritingSheet = true // 회원이면 글쓰기 창 열기
                    }
                }) {
                    HStack {
                        Image(systemName: "pencil")
                        Text("스포일러 하기")
                            .font(.system(size: 18, weight: .bold))
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 60)
                    .background(Color.spoilerLime)
                    .cornerRadius(30)
                    .shadow(color: Color.spoilerLime.opacity(0.4), radius: 10, x: 0, y: 5)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .sheet(isPresented: $showWritingSheet) {
            WritingView(isPresented: $showWritingSheet)
        }
        // 🚨 [추가] 로그인 필요 알림창
        .alert("로그인이 필요합니다", isPresented: $showLoginAlert) {
            Button("로그인 하러 가기") {
                // 로그아웃 처리 후 로그인 화면으로 이동
                viewModel.isLoggedIn = false
                viewModel.isGuest = false
            }
            Button("취소", role: .cancel) { }
        } message: {
            Text("작가가 되어 스토리를 이어가려면\n로그인이 필요해요!")
        }
    }
}

// MARK: - [Component] 댓글 행 디자인
struct CommentRow: View {
    let comment: Comment
    let onVote: () -> Void
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // 프로필 아이콘 (첫 글자)
            Circle()
                .fill(Color.gray.opacity(0.3))
                .frame(width: 40, height: 40)
                .overlay(
                    Text(String(comment.author.prefix(1)))
                        .font(.caption)
                        .bold()
                        .foregroundColor(.white)
                )
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    // 닉네임
                    Text(comment.author)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    // 👑 랭킹 1위 강조 배지 (좋아요 100개 이상 예시)
                    if comment.likes >= 100 {
                        Text("👑 유력후보")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.white)
                            .foregroundColor(.black)
                            .cornerRadius(4)
                    }
                }
                
                // 댓글 내용
                Text(comment.content)
                    .font(.system(size: 16))
                    .foregroundColor(Color(hex: "E0E0E0")) // 살짝 밝은 회색
                    .lineLimit(nil) // 줄바꿈 허용
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer()
            
            // 좋아요 버튼
            Button(action: onVote) {
                VStack(spacing: 4) {
                    Image(systemName: comment.isLiked ? "heart.fill" : "heart")
                        .foregroundColor(comment.isLiked ? .red : .gray)
                        .scaleEffect(comment.isLiked ? 1.2 : 1.0)
                        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: comment.isLiked)
                    
                    Text("\(comment.likes)")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .frame(width: 40) // 터치 영역 확보
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(16)
        .background(Color.spoilerDarkGray) // 카드 배경색
        .cornerRadius(16)
        // 좋아요 누르면 테두리에 붉은 빛
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(comment.isLiked ? Color.red.opacity(0.5) : Color.clear, lineWidth: 1)
        )
    }
}

// MARK: - [Component] 글 작성 모달
struct WritingView: View {
    @Binding var isPresented: Bool
    @EnvironmentObject var viewModel: AppViewModel
    @State private var text: String = ""
    
    // 140자 제한
    private let characterLimit = 140
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.spoilerBlack.ignoresSafeArea()
                
                VStack {
                    // 텍스트 입력창
                    ZStack(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("다음 이야기를 입력해주세요.\n재미있을수록 채택 확률이 올라갑니다!")
                                .foregroundColor(.gray.opacity(0.5))
                                .padding(.top, 8)
                                .padding(.leading, 5)
                        }
                        
                        TextEditor(text: $text)
                            .font(.system(size: 18))
                            .foregroundColor(.white)
                            .scrollContentBackground(.hidden) // 기본 배경 제거
                            .onChange(of: text) { newValue in
                                // 글자수 제한 로직
                                if newValue.count > characterLimit {
                                    text = String(newValue.prefix(characterLimit))
                                }
                            }
                    }
                    .padding()
                    .background(Color.spoilerDarkGray)
                    .cornerRadius(12)
                    .frame(height: 200)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.spoilerLime.opacity(0.5), lineWidth: 1)
                    )
                    .padding()
                    
                    // 글자수 카운터
                    HStack {
                        Spacer()
                        Text("\(text.count)/\(characterLimit)")
                            .font(.caption)
                            .foregroundColor(text.count == characterLimit ? .red : .gray)
                    }
                    .padding(.horizontal)
                    
                    Spacer()
                    
                    // 등록 버튼
                    Button(action: {
                        viewModel.submitLine(text: text)
                        isPresented = false
                    }) {
                        Text("등록하기")
                            .font(.headline)
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(text.isEmpty ? Color.gray.opacity(0.3) : Color.spoilerLime)
                            .cornerRadius(16)
                    }
                    .disabled(text.isEmpty)
                    .padding()
                }
            }
            .navigationTitle("다음 스토리 잇기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("취소") { isPresented = false }
                        .foregroundColor(.white)
                }
            }
        }
        // 네비게이션 바 색상 설정을 위한 부분 (다크모드 대응)
        .preferredColorScheme(.dark)
        .navigationViewStyle(.stack) // 👈 [핵심] 여기에도 추가!

    }
}
