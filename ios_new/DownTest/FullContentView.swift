import SwiftUI
import UIKit
import AVFoundation

struct QuizAnswer: Codable, Identifiable {
    var text: String
    var value: Int
    var id: String { text }
}
struct QuizQuestion: Codable, Identifiable {
    var title: String
    var answers: [QuizAnswer]
    var imageAsset: String?
    var id: String { title }
}
typealias QuizBank = [String: [QuizQuestion]]

struct FullContentView: View {
    private let purple = Color(red: 145.0/255.0, green: 70.0/255.0, blue: 1.0)
    private let gold = Color(red: 1.0, green: 210.0/255.0, blue: 50.0/255.0)
    private let background = Color(red: 18.0/255.0, green: 12.0/255.0, blue: 30.0/255.0)
    @State private var bank: QuizBank = [:]
    @State private var screen = "menu"
    @State private var mode = "DOWN TEST"
    @State private var questions: [QuizQuestion] = []
    @State private var index = 0
    @State private var score = 0
    @State private var history: [String] = UserDefaults.standard.stringArray(forKey: "downTestHistory") ?? []
    @State private var scanScore = 0
    @State private var scanning = false
    @State private var lives = 3
    @State private var wrongQuestions: Set<Int> = []
    @State private var selectedAnswer: String? = nil
    @State private var feedback = ""
    @State private var speech = AVSpeechSynthesizer()
    @State private var showCamera = false
    @State private var noticeMessage: String?

    private let modes = [("💀","DOWN TEST"),("✨","AURA TEST"),("😎","GOONER TEST"),("🤡","TROLL TEST"),("🗿","GIGACHAD TEST"),("🧠","BRAINROT TEST"),("🤖","NPC TEST"),("🐺","SIGMA TEST"),("⚽","FOOTBALL PASS")]

    var body: some View {
        ZStack {
            background.ignoresSafeArea()
            Group {
                switch screen {
                case "menu": menu
                case "choice": choice
                case "pass": pass
                case "quiz": quiz
                case "result": result
                case "history": historyView
                case "scan": scanView
                case "scanResult": scanResult
                default: menu
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear(perform: loadQuestions)
        .alert("DOWN TEST", isPresented: Binding(get: { noticeMessage != nil }, set: { if !$0 { noticeMessage = nil } })) {
            Button("OK", role: .cancel) { noticeMessage = nil }
        } message: {
            Text(noticeMessage ?? "")
        }
    }

    private var menu: some View {
        VStack(spacing: 14) {
            title("💀 DOWN TEST", size: 32)
            Text("Vyber si svůj test!").font(.title3)
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(0..<modes.count, id: \.self) { i in
                        let item = modes[i]
                        Button { mode = item.1; screen = item.1 == "FOOTBALL PASS" ? "pass" : "choice" } label: {
                            Text("\(item.0) \(item.1)").font(.headline).frame(maxWidth: .infinity).padding()
                                .background(purple).clipShape(RoundedRectangle(cornerRadius: 13))
                        }
                    }
                    Button("📚 HISTORIE") { screen = "history" }.buttonStyle(DownButtonStyle(color: purple))
                }.padding(.horizontal)
            }
        }.padding(.top, 25)
    }

    private var choice: some View {
        VStack(spacing: 16) {
            title("💀 \(mode)", size: 29)
            Text("Vyber si způsob testování").foregroundStyle(.white)
            Button("📸 SCAN") { screen = "scan" }.buttonStyle(DownButtonStyle(color: purple))
            Button("📝 OTÁZKY") { startQuiz(mode) }.buttonStyle(DownButtonStyle(color: purple))
            Button("⬅ ZPĚT") { screen = "menu" }.buttonStyle(DownButtonStyle(color: .gray))
            Spacer()
        }.padding()
    }

    private var pass: some View {
        ScrollView {
            VStack(spacing: 14) {
                title("⚽ FOOTBALL PASS", size: 29).foregroundStyle(gold)
                Text("4 FOTBALOVÉ TESTY").font(.headline).foregroundStyle(gold)
                Text("Vyber si fotbalový test. Každý má vlastní otázky, 3 životy a automatický postup.")
                    .multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.8))
                Button("⚽ FOOTBALL IQ TEST") { startQuiz("FOOTBALL IQ TEST") }.buttonStyle(DownButtonStyle(color: purple))
                Button("❤️💙 BARÇA IQ TEST") { startQuiz("BARÇA IQ TEST") }.buttonStyle(DownButtonStyle(color: purple))
                Button("🤍 REAL MADRID IQ TEST") { startQuiz("REAL MADRID IQ TEST") }.buttonStyle(DownButtonStyle(color: purple))
                Button("🇨🇿 CZECH FOOTBALL IQ TEST") { startQuiz("CZECH FOOTBALL IQ TEST") }.buttonStyle(DownButtonStyle(color: purple))
                Text("Nákup Football Passu zatím není aktivní.").font(.footnote).foregroundStyle(.secondary)
                Button("⬅ ZPĚT DO MENU") { screen = "menu" }.buttonStyle(DownButtonStyle(color: .gray))
            }.padding()
        }
    }

    private var quiz: some View {
        let isFootball = isFootballMode
        return VStack(spacing: 12) {
            HStack {
                title(mode, size: 23)
                Spacer(minLength: 8)
                Button("⬅ MENU") { screen = isFootball ? "pass" : "menu" }
                    .font(.caption.bold()).foregroundStyle(.white)
                    .padding(9).background(Color.gray.opacity(0.45)).clipShape(RoundedRectangle(cornerRadius: 10))
            }
            ProgressView(value: Double(index + 1), total: Double(max(questions.count,1))).tint(purple)
            if isFootball {
                Text("❤️ ŽIVOTY: \(lives) / 3").font(.headline).foregroundStyle(lives == 1 ? .red : gold)
            }
            ScrollView {
                Text(questions[index].title).font(.title2.bold()).multilineTextAlignment(.center).padding(.vertical, 16)
                if let asset = questions[index].imageAsset {
                    if let photo = loadQuizImage(asset) {
                        Image(uiImage: photo)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity)
                            .frame(maxHeight: 190)
                    } else if asset == "botosani_logo" || asset == "vaduz_logo" {
                        VStack(spacing: 4) {
                            Text(asset == "botosani_logo" ? "FCB" : "FCV")
                                .font(.system(size: 30, weight: .black))
                            Text(asset == "botosani_logo" ? "BOTOȘANI" : "VADUZ")
                                .font(.caption.bold())
                        }
                        .foregroundStyle(.white)
                        .frame(width: 112, height: 92)
                        .background(Color(red: 0.20, green: 0.22, blue: 0.34))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .frame(maxWidth: .infinity)
                    }
                }
                VStack(spacing: 10) {
                    ForEach(questions[index].answers) { answer in
                        Button {
                            choose(answer)
                        } label: {
                            HStack {
                                Text(answer.text)
                                Spacer()
                                if selectedAnswer == answer.id { Image(systemName: answer.value == 1 ? "checkmark.circle.fill" : "xmark.circle.fill") }
                            }
                        }
                        .buttonStyle(DownButtonStyle(color: selectedAnswer == answer.id ? (answer.value == 1 ? .green : .red) : purple))
                        .disabled(selectedAnswer != nil)
                    }
                }
                if !feedback.isEmpty {
                    Text(feedback).font(.headline).foregroundStyle(gold).padding(.top, 8)
                }
            }
        }.padding()
    }

    private var result: some View {
        VStack(spacing: 18) {
            title("📊 VÝSLEDEK", size: 30)
            Text(resultValue).font(.system(size: 44, weight: .heavy)).foregroundStyle(gold)
            Text(resultDescription).font(.title3.bold()).multilineTextAlignment(.center)
            Button("🔄 ZKUSIT ZNOVU") { startQuiz(mode) }.buttonStyle(DownButtonStyle(color: purple))
            Button(isFootballMode ? "⬅ ZPĚT NA FOOTBALL PASS" : "🏠 HLAVNÍ MENU") { screen = isFootballMode ? "pass" : "menu" }.buttonStyle(DownButtonStyle(color: purple))
        }.padding()
    }

    private var historyView: some View {
        VStack(spacing: 12) {
            title("📚 HISTORIE", size: 30)
            if history.isEmpty { Text("Zatím žádné výsledky.") }
            List(history.reversed(), id: \.self) { Text($0).listRowBackground(background) }
                .scrollContentBackground(.hidden)
            Button("🗑 VYMAZAT HISTORII") { history.removeAll(); saveHistory() }.buttonStyle(DownButtonStyle(color: .red))
            Button("⬅ ZPĚT") { screen = "menu" }.buttonStyle(DownButtonStyle(color: .gray))
        }.padding()
    }

    private var scanView: some View {
        VStack(spacing: 12) {
            title("📷 \(mode)", size: 27)
            Text("Připrav se na skenování!")
            Text("SCAN je zatím pouze ukázková funkce – výsledek není skutečná AI analýza.")
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            CameraPreview()
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Text(scanning ? "Skenování probíhá..." : "Kamera je připravena").foregroundStyle(gold)
            Button(scanning ? "SKENUJI…" : "🔍 SPUSTIT SKEN") { runScan() }
                .buttonStyle(DownButtonStyle(color: purple)).disabled(scanning)
            Button("⬅ ZPĚT") { screen = "choice" }.buttonStyle(DownButtonStyle(color: .gray))
        }.padding()
    }

    private var scanResult: some View {
        VStack(spacing: 16) {
            title("📊 DEMO VÝSLEDEK SCANU", size: 28)
            Text(mode == "AURA TEST" ? "\(scanScore) / 1000" : "\(scanScore) %")
                .font(.system(size: 40, weight: .heavy)).foregroundStyle(gold)
            Text(scanDescription).font(.title3.bold()).multilineTextAlignment(.center)
            Button("🔄 ZKUSIT ZNOVU") { screen = "scan" }.buttonStyle(DownButtonStyle(color: purple))
            Button("🏠 HLAVNÍ MENU") { screen = "menu" }.buttonStyle(DownButtonStyle(color: purple))
        }.padding()
    }

    private var isFootballMode: Bool {
        ["FOOTBALL IQ TEST", "BARÇA IQ TEST", "REAL MADRID IQ TEST", "CZECH FOOTBALL IQ TEST"].contains(mode)
    }
    private var resultValue: String {
        if isFootballMode {
            return "\(score) / \(questions.count)  •  \(normalizedPercent) %"
        }
        if mode == "AURA TEST" { return "\(score) aura" }
        return "\(normalizedPercent) %"
    }
    private var resultDescription: String {
        switch mode {
        case "DOWN TEST": return normalizedPercent >= 75 ? "Tohle je pořádný DOWN! 💀" : normalizedPercent >= 50 ? "Docela slušný DOWN!" : normalizedPercent >= 25 ? "Trochu DOWN." : "Nízký DOWN level."
        case "AURA TEST": return score >= 700 ? "Obrovská aura! 🔥" : score >= 300 ? "Dobrá aura! 😎" : score >= 0 ? "Neutrální aura." : "Aura dneska pokulhává. 😅"
        case "BARÇA IQ TEST", "FOOTBALL IQ TEST", "REAL MADRID IQ TEST", "CZECH FOOTBALL IQ TEST": return normalizedPercent >= 75 ? "Fotbalový expert! ⚽" : "Zkus to znovu a zlepši skóre!"
        default: return "Test \(mode) dokončen!"
        }
    }
    private var normalizedPercent: Int {
        guard !questions.isEmpty else { return 0 }
        let maximumScore = isFootballMode ? questions.count : questions.count * 20
        return min(100, max(0, Int((Double(score) / Double(maximumScore) * 100).rounded())))
    }
    private var scanDescription: String {
        if mode == "AURA TEST" { return scanScore >= 700 ? "Obrovská aura! 🔥" : scanScore >= 300 ? "Dobrá aura! 😎" : scanScore >= 0 ? "Neutrální aura." : "Aura je dneska na dovolené. 💀" }
        if mode == "DOWN TEST" { return scanScore >= 75 ? "Tohle je pořádný DOWN! 💀" : scanScore >= 50 ? "Docela slušný DOWN!" : scanScore >= 25 ? "Trochu DOWN." : "Nízký DOWN level." }
        return "Skenování režimu \(mode) dokončeno!"
    }

    private func title(_ text: String, size: CGFloat) -> some View {
        Text(text).font(.system(size: size, weight: .heavy)).foregroundStyle(purple).multilineTextAlignment(.center)
    }
    private func loadQuizImage(_ asset: String) -> UIImage? {
        // Check both bundle root and Resources subfolder for bundled files.
        for ext in ["png", "jpg", "jpeg"] {
            if let url = Bundle.main.url(forResource: asset, withExtension: ext),
               let image = UIImage(contentsOfFile: url.path) {
                return image
            }
            if let url = Bundle.main.url(forResource: asset, withExtension: ext, subdirectory: "Resources"),
               let image = UIImage(contentsOfFile: url.path) {
                return image
            }
        }
        return UIImage(named: asset)
    }

    private func loadQuestions() {
        guard let url = Bundle.main.url(forResource: "questions", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(QuizBank.self, from: data) else { return }
        bank = decoded
    }
    private func startQuiz(_ name: String) {
        mode = name
        questions = (bank[name] ?? []).map { question in
            var shuffled = question
            shuffled.answers.shuffle()
            return shuffled
        }.shuffled()
        index = 0; score = 0; lives = 3
        wrongQuestions = []
        selectedAnswer = nil
        feedback = ""
        guard !questions.isEmpty else { notice("Otázky se nepodařilo načíst."); return }
        screen = "quiz"
    }
    private func choose(_ answer: QuizAnswer) {
        guard selectedAnswer == nil else { return }
        selectedAnswer = answer.id
        if isFootballMode {
            if answer.value == 1 {
                score += 1
                feedback = "Správně! ✅"
            } else {
                lives -= 1
                feedback = "Špatně! ❌"
            }
        } else {
            score += answer.value
            feedback = answer.value > 0 ? "Dobře! ✅" : "To není ono. ❌"
        }
        if isFootballMode && lives <= 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { finishQuiz() }
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            advanceFootballQuestion()
        }
    }

    private func advanceFootballQuestion() {
        guard screen == "quiz" else { return }
        if index + 1 < questions.count {
            index += 1
            selectedAnswer = nil
            feedback = ""
        } else {
            finishQuiz()
        }
    }
    private func speak(_ phrase: String) {
        speech.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: phrase)
        utterance.voice = AVSpeechSynthesisVoice(language: "cs-CZ")
        utterance.rate = 0.48
        speech.speak(utterance)
    }

    private func finishQuiz() {
        let percent = isFootballMode ? normalizedPercent : (mode == "AURA TEST" ? score : normalizedPercent)
        history.append("\(mode): \(score) • \(percent)%")
        saveHistory()
        screen = "result"
    }
    private func runScan() {
        scanning = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            scanScore = mode == "AURA TEST" ? Int.random(in: -1000...1000) : Int.random(in: 0...100)
            scanning = false
            history.append("\(mode) SCAN: \(mode == "AURA TEST" ? "\(scanScore) / 1000" : "\(scanScore)%")")
            saveHistory()
            screen = "scanResult"
        }
    }
    private func saveHistory() { UserDefaults.standard.set(history, forKey: "downTestHistory") }
    private func notice(_ message: String) {
        noticeMessage = message
    }
}

struct DownButtonStyle: ButtonStyle {
    var color: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
            .frame(maxWidth: .infinity).padding(14).background(color.opacity(configuration.isPressed ? 0.7 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 13))
    }
}

struct CameraPreview: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        context.coordinator.hostView = view
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .authorized {
            context.coordinator.configure()
        } else if status == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if granted { DispatchQueue.main.async { context.coordinator.configure() } }
            }
        }
        return view
    }
    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.layer?.frame = uiView.bounds
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    class Coordinator {
        weak var hostView: UIView?
        var session: AVCaptureSession?
        var layer: AVCaptureVideoPreviewLayer?
        func configure() {
            guard session == nil,
                  let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
                  let input = try? AVCaptureDeviceInput(device: device) else { return }
            let capture = AVCaptureSession()
            capture.sessionPreset = .high
            guard capture.canAddInput(input) else { return }
            capture.addInput(input)
            let preview = AVCaptureVideoPreviewLayer(session: capture)
            preview.videoGravity = .resizeAspectFill
            preview.frame = hostView?.bounds ?? .zero
            hostView?.layer.addSublayer(preview)
            session = capture
            layer = preview
            DispatchQueue.global(qos: .userInitiated).async { capture.startRunning() }
        }
        deinit { session?.stopRunning() }
    }
}
