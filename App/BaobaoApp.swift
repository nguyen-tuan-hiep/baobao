import SwiftUI
import SwiftData

@main
struct BaobaoApp: App {
    /// One container for the scene and for the Live Activity buttons, which run in this process without a window.
    static let container: ModelContainer = {
        adoptPreGroupStore()
        return try! ModelContainer(for: Card.self, ReviewLog.self, ReviewArchive.self, OldAnswers.self, StudyDay.self, RemoteDay.self, Forgotten.self, SavedWord.self, WordList.self, Earned.self)
    }()

    init() {
        Settings.migrate()
        Fonts.register()
        #if DEBUG
        if CommandLine.arguments.contains("-icons") { Task { IconMaker.run() } }
        #endif
        UINavigationBar.appearance().titleTextAttributes = [.font: Fonts.uiKit(18, .heavy), .foregroundColor: UIColor(Ink.label)]
        // The drawn arrow on the system's own Back button, so its swipe stays.
        let arrow = ImageRenderer(content: IconView(icon: .back, size: 24))
        arrow.scale = 3
        let back = arrow.uiImage?.withRenderingMode(.alwaysOriginal)
        UINavigationBar.appearance().backIndicatorImage = back
        UINavigationBar.appearance().backIndicatorTransitionMaskImage = back
        // Pulling to refresh shows the mascot instead (see SyncRefresh).
        UIRefreshControl.appearance().tintColor = .clear
        // Sound is set up when the window appears (RootView), not here: a widget or Lock Screen button launches the app
        // in the background, and every millisecond here is spent before its answer shows.
        LiveActions.sync = LiveStudy.sync
        Progress.restoreDueHours(in: Self.container.mainContext)
        Progress.fillReviewStates(in: Self.container.mainContext)
        Progress.dropOldCourse(in: Self.container.mainContext)
    }

    #if DEBUG
    /// Run when the window appears (RootView), not on background launches for a widget button.
    static func selfChecks() {
        do {
            let p = Gemini.chatParts("Ví dụ:\n[[我喜欢你。|wǒ xǐhuan nǐ.|Tôi thích bạn.]]\n他是学生。\n[[我爱", writing: true)
            guard p.count == 4, p[0] == .text("Ví dụ:"), case .card(let a) = p[1], p[2] == .text("他是学生。"), p[3] == .writing else { assertionFailure("Chat parts: \(p)"); return }
            assert(a.hanzi == "我喜欢你。" && a.vi == "Tôi thích bạn.", "Chat cards")
            assert(Gemini.chatParts("Một.\nXem ví dụ:\n[[能在北京 Gặp nhau.|a|b]]\n\nHai <b>chữ</b>.") == [.text("Một."), .text("Hai chữ.")]
                   && Gemini.chatParts("Xem:\n[[我 Gặp|a|b]]\n[[我用 iPhone。|a|b]]").count == 2, "Chat broken example")
            assert(Bubble.words("我们很有缘分。") == ["我们", "很", "有", "缘分", "。"], "Chat course words: \(Bubble.words("我们很有缘分。"))")
            assert(Gemini.tidied("@same: 缘分 (a) = x | 机会 (b) = y\n@opposite: 缘分 (a) = x", asked: "Giải thích từ 缘分") == "@same: 机会 (b) = y"
                   && Gemini.tidied("@same: 想 (a) = x", asked: "Phân biệt 想 và 要") == "@same: 想 (a) = x", "Chat word as its own synonym")
            // Anything but three fields, Chinese first, stays as written.
            for wrong in ["Dấu { lẻ. {a} [1] [[x]]", "A [[我爱", "[[我|a]]", "[[我|a|b|c]]", "[[a|我|b]]", "[[我||b]]", "{我|a|b}", "{{我|a|b]]"] {
                assert(Gemini.chatParts(wrong) == [.text(wrong)], "Chat wrong mark: \(wrong)")
            }
            let nested = Gemini.chatParts("[[x [[你好。|a|b]]")
            assert(nested.count == 2 && nested[0] == .text("[[x"), "Chat nested mark: \(nested)")
            let r = Gemini.chatParts("Đây:\n{{我有猫。|a|b}}\n{{它很好。|c|d}}\n[[你好。|e|f]]")
            guard r.count == 3, case .reading(let s) = r[1], s.count == 2, case .card = r[2] else { assertionFailure("Chat reading: \(r)"); return }
            let said = Gemini.chatParts("{{小明：你好！|Xiǎomíng: Nǐ hǎo!|Minh: Chào!}}\n{{他说：“好。”|a: b|c: d}}")
            guard case .reading(let d) = said.first else { assertionFailure("Chat dialogue: \(said)"); return }
            assert(d[0].speaker == "小明" && d[0].hanzi == "你好！" && d[0].pinyin == "Nǐ hǎo!" && d[0].vi == "Chào!" && d[1].speaker == nil && d[1].pinyin == "a: b", "Chat speakers")
            let all = Gemini.chatParts("""
            ((好|hǎo|hảo|tốt))
            ((了|le||rồi))
            ## Mẫu câu
            == 因为 + lý do ==
            ✗ 我是好。|thừa 是
            ✅ 我很好。
            | | 想 |
            |---|---|
            | Nghĩa | muốn |
            > 🧠 Mẹ có con.
            > Thế là tốt.
            1. Một

            2. Hai
            - Ba
            **Đậm** thường
            ?? 我___好 || 很
            """)
            assert(all == [
                .words([.init(hanzi: "好", pinyin: "hǎo", hanviet: "hảo", vi: "tốt"), .init(hanzi: "了", pinyin: "le", hanviet: "", vi: "rồi")]),
                .title("Mẫu câu"), .formula(["因为", "lý do"]),
                .checks([.init(right: false, text: "我是好。", note: "thừa 是"), .init(right: true, text: "我很好。", note: "")]),
                .table([["", "想"], ["Nghĩa", "muốn"]]), .callout(icon: "🧠", text: "Mẹ có con.\nThế là tốt."),
                .list([.init(number: 1, text: "Một"), .init(number: 2, text: "Hai")]), .list([.init(number: nil, text: "Ba")]),
                .text("**Đậm** thường"), .quiz(question: "我___好", answer: "很"),
            ], "Chat blocks: \(all)")
            assert(Gemini.chatParts("?? 我___好", writing: true) == [.writing], "Chat quiz still being written")
            assert(Gemini.chatParts("@gloss: 我 (wǒ) = tôi", writing: true) == [.writing], "Chat block still being written")
            assert(Gemini.chatParts("Câu:\n@pick: Hỏi? | 不 | 没* | Vì thế.\n@order: Tôi đi. | 我 | 去\n@key: Nhớ nhé")
                   == [.text("Câu:"), .block(.pick, ["Hỏi?", "不", "没*", "Vì thế."]), .block(.order, ["Tôi đi.", "我", "去"]), .block(.key, ["Nhớ nhé"])], "Chat @ blocks")
            assert(Gemini.ungreeted("Chào bạn, từ này") == "Từ này" && Gemini.ungreeted("Chào hỏi là 问好.") == "Chào hỏi là 问好." && Gemini.ungreeted("Chào bạn!") == "Chào bạn!", "Chat greeting")
            assert(Gemini.chatParts("@same: 爱 (ài) = yêu\n@opposite: không có") == [.block(.same, ["爱 (ài) = yêu"]), .text("không có")] && Gemini.hanCount("我爱你。Wǒ") == 3, "Chat synonyms")
            // Answers kept from before the blocks still open.
            assert((try? JSONDecoder().decode(Gemini.Answer.self, from: Data(#"{"meaning":"a","hanviet":"b","examples":[],"tip":"c"}"#.utf8)))?.text == nil, "Old word answer")
            // No answer starred: only its words are kept. A kind the app doesn't know stays as written.
            assert(Gemini.chatParts("@pick: Hỏi? | 不 | 没 | Vì") == [.text("Hỏi? · 不 · 没 · Vì")] && Gemini.chatParts("@abc: x") == [.text("@abc: x")], "Chat wrong @ block")
            assert(Gemini.pair("打电话 (dǎ diànhuà) = gọi điện") == .init(zh: "打电话", pinyin: "dǎ diànhuà", vi: "gọi điện") && Gemini.pair("7 giờ") == .init(zh: "7 giờ", pinyin: "", vi: ""), "Chat pairs")
        }
        let speakable = { Gemini.ChatSection(head: $0, pinyin: "", note: "", examples: []).speakable }
        assert(["在", "因为", "你好吗？"].allSatisfy(speakable) && !["在……", "在＋V", "在 + 动词", "很 adj", "A比B", "……"].contains(where: speakable), "Chat speakable heads")
        let reading = { Gemini.ChatSection(head: "在", pinyin: $0, note: "", examples: []).reading }
        assert(["zài", "nǚ'ér", "yīnwèi…… suǒyǐ……"].allSatisfy { reading($0) != nil }
               && ["zài + Danh từ chỉ địa điểm + Động từ", "zài + địa điểm"].allSatisfy { reading($0) == nil }, "Chat section pinyin")
        assert(Gemini.ChatSection(head: "câu + 了", pinyin: "jiāowù + le", note: "", examples: []).reading == "le", "Chat formula pinyin")
        assert(Gemini.chatParts("[[我把 书 放下了 。|a|b]]") == [.card(.init(tokens: ["我把书放下了。"], pinyin: "a", vi: "b"))], "Chat spaced hanzi")
        assert(Gemini.lengthNote("Viết đoạn văn (100 chữ)").contains("about 8 sentences") && Gemini.lengthNote("了 và 过?").isEmpty, "Length note")
        ExploreMap.selfCheck(); ExplorePlaces.selfCheck()
        TextBlock.selfCheck(); Typeset.selfCheck(); TextSheet.selfCheck()
        FSRS.selfCheck()
        Reminders.selfCheck()
        QueueMemo.selfCheck()
        WidgetSnapshot.selfCheck()
        Question.selfCheck()
        Syllable.selfCheck()
        GrammarPoint.selfCheck()
        SearchView.selfCheck()
        CardStore.selfCheck()
        Achievements.selfCheck()
        ReviewArchive.selfCheck()
        WordMemory.selfCheck()
        Gemini.selfCheck()
        Task.detached(priority: .background) { Optimizer.selfCheck() } // seconds in a Debug build
    }
    #endif

    var body: some Scene {
        WindowGroup { RootView() }
            .modelContainer(Self.container)
    }

    /// With the App Group entitlement (added for the widgets), SwiftData keeps its store in the group container
    /// instead of the app's own Application Support. Copy an older install's store there once, before SwiftData
    /// opens it, so updating doesn't start the learner from zero. The original stays where it was.
    private static func adoptPreGroupStore() {
        let fm = FileManager.default
        guard let group = fm.containerURL(forSecurityApplicationGroupIdentifier: WidgetSnapshot.group) else { return }
        let from = URL.applicationSupportDirectory, to = group.appending(path: "Library/Application Support")
        guard fm.fileExists(atPath: from.appending(path: "default.store").path),
              !fm.fileExists(atPath: to.appending(path: "default.store").path) else { return }
        try? fm.createDirectory(at: to, withIntermediateDirectories: true)
        // The -wal file can hold the latest writes, so it travels with the store.
        for name in ["default.store", "default.store-wal", "default.store-shm"] where fm.fileExists(atPath: from.appending(path: name).path) {
            try? fm.copyItem(at: from.appending(path: name), to: to.appending(path: name))
        }
    }
}
