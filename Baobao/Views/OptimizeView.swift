import SwiftData
import SwiftUI

/// Whether there are answers enough to fit FSRS's weights to this learner, what is missing, and the button that does it.
struct OptimizeView: View {
    @Environment(\.modelContext) private var context
    @State private var material: Optimizer.Material?
    @State private var working = false
    @State private var result: String?
    @AppStorage(Optimizer.offerKey) private var offered = false
    @State private var own = FSRS.weights != .standard

    var body: some View {
        let m = material, ready = m?.ready == true
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                PageHeader(eyebrow: "Spaced repetition", title: "Optimize", pose: .brush)
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(m.map(verdict) ?? "Counting your reviews…").font(.display(22, .black, relativeTo: .title2)).accessibilityAddTraits(.isHeader)
                        Text(m.map(advice) ?? " ").font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary)
                    }
                    need("Reviews", m?.reviews ?? 0, m?.goal ?? Optimizer.Material.needReviews)
                    need("Reviews after a week or longer", m?.late ?? 0, Optimizer.Material.needLate)
                    Button { if let m { optimize(m) } } label: { Text(working ? "Working…" : "Optimize") }
                        .buttonStyle(.inkPillFull)
                        .disabled(!ready || working).compositingGroup().saturation(ready ? 1 : 0).opacity(ready && !working ? 1 : 0.45)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading).glassCard()
                if let result {
                    Text(result).font(.ui(.body, .bold)).padding(18).frame(maxWidth: .infinity, alignment: .leading).glassCard()
                }
                VStack(alignment: .leading, spacing: 16) {
                    note("What it does", "Review times come from standard settings that suit most people. Optimizing fits them to how fast you forget.")
                    note("When to do it", "When this page says it's time. A button also shows up in Review then, and again each time your reviews have doubled.")
                    note("Why not sooner", "Forgetting shows only after long gaps. With few of those, the result is as often worse than the standard settings as better.")
                    note("Is it safe", "The new settings are first tried on words they haven't seen, and used only if they predict your reviews better. Words already scheduled keep their dates, and sync brings the settings to the web app.")
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading).glassCard()
                if own {
                    Button("Use standard settings") {
                        confirmDestructive("Use the standard settings?", message: "They apply from your next answer. Words already scheduled keep their dates.", action: "Use Standard", style: .default) {
                            FSRS.adopt(.standard)
                            Optimizer.Material.last = nil
                            own = false; result = nil; offered = material?.ready == true
                        }
                    }
                    .font(.ui(.body, .bold)).foregroundStyle(Ink.secondary).frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            .foregroundStyle(Ink.label)
            .page()
        }
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let m = await Optimizer.material(context.container)
            material = m; offered = m.ready
        }
    }

    private func verdict(_ m: Optimizer.Material) -> String {
        m.ready ? "It's time to optimize" : own ? "You're up to date" : "Not yet"
    }

    private func advice(_ m: Optimizer.Material) -> String {
        if m.ready { return "You have enough reviews. It takes a few seconds." }
        let now = own ? "Your own settings are in use. " : "Keep reviewing as usual; the standard settings work well meanwhile. "
        guard let days = m.daysLeft() else { return now }
        return now + (days > 120 ? "At your pace it will take several months." : days > 13 ? "At your pace, about \((days + 6) / 7) weeks to go." : "At your pace, \(days) \(days == 1 ? "day" : "days") to go.")
    }

    private func need(_ title: String, _ have: Int, _ goal: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            StatRow(label: title, value: "\(have.formatted()) / \(goal.formatted())")
            ProgressBar(value: Double(have) / Double(goal), fill: AnyShapeStyle(have >= goal ? Color(hex: Palette.grass) : Color(hex: Palette.accent)))
        }
    }

    private func note(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.ui(.body, .heavy))
            Text(text).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func optimize(_ m: Optimizer.Material) {
        working = true; result = nil
        let current = FSRS.weights
        Task {
            let out = await Task.detached(priority: .userInitiated) { Optimizer.run(m.words, against: current) }.value
            Optimizer.Material.last = m.reviews; offered = false
            if let w = out.weights {
                FSRS.adopt(w); own = true
                result = "Done. The new settings predicted your reviews \((out.gain * 100).formatted(.number.precision(.fractionLength(1))))% better. They apply from your next answer."
            } else {
                result = "Nothing changed: the settings in use already fit you as well. A button in Review will tell you when to try again."
            }
            working = false
            Sync.soon()
        }
    }
}
