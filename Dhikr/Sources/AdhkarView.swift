import SwiftUI
import UIKit

private let ink = Color(hex: 0x3A2414)
private let caramel = Color(hex: 0x8C5530)
private let cream = Color(hex: 0xFFF4E6)

/// Morning adhkar: one card at a time, the whole screen counts, swipe up/down to move,
/// once-said adhkar move on by themselves after their reading time.
struct AdhkarView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width / 390, geo.size.height / 844)
            ZStack {
                LinearGradient(colors: [Color(hex: 0xFCE7D6), Color(hex: 0xF7D3BA), Color(hex: 0xEFC9C6), Color(hex: 0xD9C3DA)],
                               startPoint: UnitPoint(x: 0.43, y: 0), endPoint: UnitPoint(x: 0.57, y: 1))
                AdhkarCanvas(close: { dismiss() })
                    .frame(width: 390, height: 844)
                    .scaleEffect(s)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
        .ignoresSafeArea()
        .environment(\.layoutDirection, .leftToRight)
        .statusBarHidden(false)
    }
}

private struct AdhkarCanvas: View {
    @EnvironmentObject var state: AppState
    let close: () -> Void
    private let list = morningAdhkar

    @State private var i = 0
    @State private var n = 0
    @State private var done = false
    @State private var pending = false
    @State private var taps = 0
    @State private var listOpen = false
    @State private var guide: Int?
    @State private var readProgress: CGFloat = 0
    @State private var advanceWork: DispatchWorkItem?
    @State private var readWork: DispatchWorkItem?
    @State private var ripple = false
    @State private var slide: CGFloat = 0

    var body: some View {
        let cur = list[min(i, list.count - 1)]
        let len = baseLength(cur.text)
        let cardH: CGFloat = len > 280 ? 470 : len > 190 ? 420 : len > 120 ? 370 : 338
        let counterTop = 166 + cardH + 40

        ZStack(alignment: .topLeading) {
            Orbs()

            // Touch layer: the whole page counts; a vertical swipe moves between adhkar
            Color.clear
                .frame(width: 390, height: 844)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { v in
                            let dy = v.translation.height
                            if abs(dy) > 50 && guide == 1 { finishGuideStep(2) }
                            if dy < -50 { if !done { goTo(i + 1, dir: 1) } }
                            else if dy > 50 { goTo(done ? list.count - 1 : i - 1, dir: -1) }
                            else { count() }
                        }
                )
                .accessibilityElement()
                .accessibilityLabel(done ? "ابدأ من جديد" : "عُدّ")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { count() }

            header.position(x: 195, y: 54 + 22)

            segments.frame(width: 350, height: 4).position(x: 195, y: 134)

            card(cur, cardH: cardH)
                .frame(width: 350, height: cardH)
                .offset(y: slide)
                .position(x: 195, y: 166 + cardH / 2)
                .allowsHitTesting(false)

            counter(cur)
                .frame(width: 390, height: 120)
                .position(x: 195, y: counterTop + 60)
                .allowsHitTesting(false)

            navRow.position(x: 195, y: 844 - 34 - 24)

            if let g = guide { guideLayer(g, counterTop: counterTop) }
        }
        .frame(width: 390, height: 844)
        .foregroundColor(ink)
        .sheet(isPresented: $listOpen) {
            Overview(i: i, done: done, go: { k in listOpen = false; goTo(k, dir: k >= i ? 1 : -1) })
                .environmentObject(state)
        }
        .onAppear {
            if !state.settings.adhkarGuideSeen { guide = 0 }
            schedule()
        }
        .onDisappear { advanceWork?.cancel(); readWork?.cancel() }
        .onChange(of: listOpen) { _ in schedule() }
        .onChange(of: state.settings.adhkarAuto) { _ in schedule() }
        .onChange(of: state.settings.readSpeed) { _ in schedule() }
    }

    // MARK: Pieces

    private var header: some View {
        HStack {
            glassCircle(systemName: "xmark", action: close).accessibilityLabel("إغلاق")
            Spacer()
            Button {
                listOpen = true
                if guide != nil { finishGuide() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "list.bullet").font(.system(size: 14, weight: .semibold))
                    Text("أذكار الصباح").font(AppFont.plex(16, .semibold))
                }
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.6)))
                .environment(\.layoutDirection, .rightToLeft)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("عرض كل الأذكار")
        }
        .frame(width: 358)
    }

    private var segments: some View {
        HStack(spacing: 4) {
            ForEach(0..<list.count, id: \.self) { k in
                Capsule()
                    .fill(done || k < i || (k == i && pending) ? caramel
                          : k == i ? caramel.opacity(0.55) : ink.opacity(0.16))
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .animation(.easeInOut(duration: 0.3), value: i)
    }

    private func card(_ cur: Dhikr, cardH: CGFloat) -> some View {
        let len = baseLength(cur.text)
        let size: CGFloat = len > 280 ? 18 : len > 190 ? 19 : len > 120 ? 20 : len > 70 ? 22 : len > 30 ? 25 : 30
        return ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(.ultraThinMaterial)
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Color(hex: 0xFFFBF6, 0.62))
                .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(Color.white.opacity(0.8)))
                .shadow(color: Color(hex: 0x5A3214, 0.1), radius: 20, y: 10)

            if done {
                VStack(spacing: 14) {
                    checkCircle(64, stroke: 2.4)
                    Text("أتممت أذكار الصباح").font(AppFont.plex(24, .semibold))
                    Text("تقبّل الله منك").font(AppFont.plex(16)).foregroundColor(ink.opacity(0.82))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 0) {
                    ScrollView(showsIndicators: false) {
                        Text(cur.text)
                            .font(cur.quran ? AppFont.quran(size) : AppFont.plex(size, .medium))
                            .lineSpacing(size * 0.9)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: cardH - 90)
                            .padding(.horizontal, 2)
                    }
                    if autoActive {
                        GeometryReader { g in
                            ZStack(alignment: .trailing) {
                                Capsule().fill(ink.opacity(0.1))
                                Capsule().fill(caramel).frame(width: g.size.width * readProgress)
                            }
                        }
                        .frame(height: 3)
                        .padding(.top, 8)
                    }
                    HStack {
                        Text(cur.source)
                        Spacer()
                        Text(repeatText(cur.count))
                    }
                    .font(AppFont.plex(13))
                    .foregroundColor(ink.opacity(0.82))
                    .padding(.top, 10)
                }
                .environment(\.layoutDirection, .rightToLeft)
                .padding(EdgeInsets(top: 24, leading: 22, bottom: 18, trailing: 22))
            }

            if pending {
                checkCircle(30, stroke: 2.8)
                    .padding(14)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: cardH)
    }

    private func checkCircle(_ d: CGFloat, stroke: CGFloat) -> some View {
        Circle().fill(caramel)
            .frame(width: d, height: d)
            .overlay(
                Image(systemName: "checkmark")
                    .font(.system(size: d * 0.46, weight: .bold))
                    .foregroundColor(cream)
            )
    }

    private func counter(_ cur: Dhikr) -> some View {
        VStack(spacing: 12) {
            if !done && cur.count > 10 {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text("\(n)").font(AppFont.plex(56, .light)).monospacedDigit()
                    Text(" / \(cur.count)").font(AppFont.plex(20)).foregroundColor(ink.opacity(0.75))
                }
                .environment(\.layoutDirection, .leftToRight)
            } else if !done && cur.count > 1 {
                HStack(spacing: 12) {
                    ForEach(0..<cur.count, id: \.self) { k in
                        Circle()
                            .strokeBorder(caramel, lineWidth: 2)
                            .background(Circle().fill(k < n ? caramel : Color.clear))
                            .frame(width: 14, height: 14)
                    }
                }
                .environment(\.layoutDirection, .rightToLeft)
                .animation(.easeOut(duration: 0.2), value: n)
            }
            Text(hintText(cur))
                .font(AppFont.plex(15, .medium))
                .foregroundColor(ink.opacity(0.85))
        }
        .background(
            Circle()
                .fill(RadialGradient(colors: [caramel.opacity(0.28), caramel.opacity(0)], center: .center, startRadius: 0, endRadius: 80))
                .frame(width: 160, height: 160)
                .scaleEffect(ripple ? 1.2 : 0.4)
                .opacity(ripple ? 0 : 1)
        )
    }

    private var navRow: some View {
        HStack {
            navButton(title: i + 1 >= list.count ? "إنهاء" : "تخطَّ", icon: "chevron.left", iconFirst: false,
                      enabled: !done) { goTo(i + 1, dir: 1) }
            Spacer()
            navButton(title: "السابق", icon: "chevron.right", iconFirst: true,
                      enabled: i > 0 && !done) { goTo(i - 1, dir: -1) }
        }
        .frame(width: 358)
        .opacity(guide == nil ? 1 : 0)
    }

    private func navButton(title: String, icon: String, iconFirst: Bool, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if iconFirst { Image(systemName: icon) }
                Text(title).font(AppFont.plex(15, .medium))
                if !iconFirst { Image(systemName: icon) }
            }
            .font(.system(size: 14, weight: .semibold))
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.75)))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
    }

    private func glassCircle(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 44, height: 44)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.7)))
        }
        .buttonStyle(.plain)
    }

    // MARK: In-place guide

    @State private var guidePulse = false

    private func guideLayer(_ g: Int, counterTop: CGFloat) -> some View {
        let heads = ["المس أي مكان للعدّ", "اسحب للأعلى للتالي، وللأسفل للسابق", "اضغط هنا لكل الأذكار"]
        let dotY = counterTop + 60
        return ZStack(alignment: .topLeading) {
            if g == 0 {
                ForEach(0..<2, id: \.self) { k in
                    Circle().stroke(Color.white.opacity(0.95), lineWidth: 1.5)
                        .frame(width: 80, height: 80)
                        .scaleEffect(guidePulse ? 1.6 : 0.6)
                        .opacity(guidePulse ? 0 : 1)
                        .animation(.easeOut(duration: 1.6).repeatForever(autoreverses: false).delay(Double(k) * 0.8), value: guidePulse)
                        .position(x: 195, y: dotY)
                        .allowsHitTesting(false)
                }
                whiteDot.position(x: 195, y: dotY)
            }
            if g == 1 {
                Chevron(up: true).stroke(Color.white.opacity(0.95), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .frame(width: 34, height: 34)
                    .shadow(color: caramel.opacity(0.35), radius: 3)
                    .position(x: 195, y: dotY - 62)
                    .allowsHitTesting(false)
                whiteDot
                    .offset(y: guidePulse ? -70 : 0)
                    .opacity(guidePulse ? 0 : 1)
                    .animation(.timingCurve(0.4, 0, 0.2, 1, duration: 1.9).repeatForever(autoreverses: false), value: guidePulse)
                    .position(x: 195, y: dotY)
            }
            if g == 2 {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.95), lineWidth: 1.5)
                    .shadow(color: .white.opacity(0.7), radius: 8)
                    .frame(width: 194, height: 50)
                    .opacity(guidePulse ? 0.45 : 1)
                    .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: guidePulse)
                    .position(x: 390 - 13 - 97, y: 51 + 25)
                    .allowsHitTesting(false)
            }
            HStack(spacing: 10) {
                Text(heads[g]).font(AppFont.plex(15, .semibold)).foregroundColor(ink)
                Button { finishGuide() } label: {
                    Text("تخطَّ").font(AppFont.plex(13)).underline().foregroundColor(ink.opacity(0.75))
                        .frame(height: 32)
                }
                .buttonStyle(.plain)
            }
            .environment(\.layoutDirection, .rightToLeft)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .background(Color(hex: 0xFFFBF6, 0.85), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.9)))
            .shadow(color: Color(hex: 0x5A3214, 0.16), radius: 15, y: 10)
            .fixedSize()
            .position(x: 195, y: g == 2 ? 132 : dotY + 92)
        }
        .frame(width: 390, height: 844)
        .onAppear { guidePulse = false; DispatchQueue.main.async { guidePulse = true } }
        .id(g)
    }

    private var whiteDot: some View {
        Circle()
            .fill(RadialGradient(colors: [.white, .white.opacity(0.75), .white.opacity(0.4)],
                                 center: UnitPoint(x: 0.4, y: 0.35), startRadius: 0, endRadius: 14))
            .frame(width: 28, height: 28)
            .shadow(color: .white.opacity(0.8), radius: 10)
            .shadow(color: caramel.opacity(0.25), radius: 5, y: 2)
            .allowsHitTesting(false)
    }

    private func finishGuideStep(_ next: Int) {
        guide = next
    }

    private func finishGuide() {
        guide = nil
        state.settings.adhkarGuideSeen = true
        schedule()
    }

    // MARK: Logic

    private var autoActive: Bool {
        let cur = list[min(i, list.count - 1)]
        return state.settings.adhkarAuto && !done && !pending && !listOpen && guide == nil && cur.count == 1
    }

    private func readMs(_ text: String) -> Double {
        let words = text.split(whereSeparator: { $0 == " " || $0 == "\n" })
            .filter { w in w.unicodeScalars.contains { $0.value >= 0x0621 && $0.value <= 0x064A } }.count
        let rate = [2.8, 3.8, 5.0][max(0, min(2, state.settings.readSpeed))]
        return max(3000, (Double(words) / rate * 1000).rounded())
    }

    private var advanceDelay: Double {
        [0.45, 0.8, 1.4][max(0, min(2, state.settings.advanceSpeed))]
    }

    private func schedule() {
        readWork?.cancel()
        readProgress = 0
        guard autoActive else { return }
        let at = i
        let ms = readMs(list[i].text)
        DispatchQueue.main.async {
            withAnimation(.linear(duration: ms / 1000)) { readProgress = 1 }
        }
        let w = DispatchWorkItem { if i == at && autoActive { count() } }
        readWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + ms / 1000, execute: w)
    }

    private func goTo(_ k: Int, dir: CGFloat) {
        advanceWork?.cancel()
        taps += 1
        if k >= list.count {
            withAnimation(.easeInOut(duration: 0.3)) { done = true; pending = false }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            schedule()
            return
        }
        slide = 40 * dir
        withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
            i = max(0, k)
            n = 0
            done = false
            pending = false
            slide = 0
        }
        schedule()
    }

    private func count() {
        if guide == 0 { finishGuideStep(1) }
        if pending { return }                       // taps during the pause never spill into the next dhikr
        if done { goTo(0, dir: 1); return }
        let cur = list[i]
        taps += 1
        ripple = false
        withAnimation(.easeOut(duration: 0.55)) { ripple = true }
        let m = n + 1
        if m >= cur.count {
            n = m
            withAnimation(.easeOut(duration: 0.25)) { pending = true }
            readWork?.cancel()
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            let at = i
            let w = DispatchWorkItem { if i == at { goTo(at + 1, dir: 1) } }
            advanceWork = w
            DispatchQueue.main.asyncAfter(deadline: .now() + advanceDelay, execute: w)
        } else {
            n = m
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    private func hintText(_ cur: Dhikr) -> String {
        if guide != nil { return "" }
        if done { return "المس للبدء من جديد" }
        if pending { return "تمّ" }
        if cur.count == 1 {
            return state.settings.adhkarAuto ? "ينتقل وحده بعد قراءته · المس لتسبقه" : "اقرأه ثم المس للتالي · اسحب للتنقل"
        }
        return "المس للعدّ · اسحب للتنقل"
    }
}

func repeatText(_ c: Int) -> String {
    switch c {
    case 1: return "مرة واحدة"
    case 100: return "100 مرة"
    default: return "\(c) مرات"
    }
}

/// Letters without diacritics, used to size the card and the text.
func baseLength(_ s: String) -> Int {
    s.unicodeScalars.filter { v in
        !((0x064B...0x065F).contains(v.value) || v.value == 0x0670 || (0x06D6...0x06ED).contains(v.value))
    }.count
}

/// Calm drifting light, like meditation apps. Stays still when Reduce Motion is on.
private struct Orbs: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var t = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            orb(Color(hex: 0xFFD6AA, 0.95), 360, blur: 18).position(x: -110 + 180 + (t ? 40 : 0), y: -90 + 180 + (t ? 30 : 0))
            orb(Color(hex: 0xECB4C4, 0.85), 420, blur: 22).position(x: 390 + 150 - 210 - (t ? 50 : 0), y: 300 + 210 - (t ? 40 : 0))
            orb(Color(hex: 0xC4B6E2, 0.9), 440, blur: 24).position(x: -80 + 220 + (t ? 30 : 0), y: 844 + 160 - 220 - (t ? 50 : 0))
            orb(Color(hex: 0xFFF8EC, 0.9), 340, blur: 0)
                .scaleEffect(t ? 1.08 : 0.9)
                .opacity(t ? 1 : 0.55)
                .position(x: 25 + 170, y: 150 + 170)
        }
        .frame(width: 390, height: 844)
        .clipped()
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) { t = true }
        }
    }

    private func orb(_ c: Color, _ d: CGFloat, blur: CGFloat) -> some View {
        Circle()
            .fill(RadialGradient(colors: [c, c.opacity(0)], center: .center, startRadius: 0, endRadius: d * 0.34))
            .frame(width: d, height: d)
            .blur(radius: blur)
    }
}

/// The overview opened from the title: speeds, auto mode and every dhikr with a jump.
private struct Overview: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    let i: Int
    let done: Bool
    let go: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("أذكار الصباح").font(AppFont.plex(22, .semibold))
                Spacer()
                Button { dismiss() } label: {
                    Text("تم").font(AppFont.plex(15, .medium)).foregroundColor(cream)
                        .padding(.horizontal, 18).frame(height: 44)
                        .background(Capsule().fill(caramel))
                }
                .buttonStyle(.plain)
            }
            Text("سرعة الانتقال بعد اكتمال الذكر").font(AppFont.plex(14, .medium)).foregroundColor(ink.opacity(0.82))
            choices([("أسرع", "نصف ثانية"), ("متوازن", "ثانية تقريباً"), ("هادئ", "ثانية ونصف")],
                    selected: state.settings.advanceSpeed) { state.settings.advanceSpeed = $0 }
            Toggle(isOn: $state.settings.adhkarAuto) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("انتقال تلقائي").font(AppFont.plex(15, .semibold))
                    Text("للأذكار التي تُقال مرة واحدة، بعد وقت قراءتها").font(AppFont.plex(12.5)).foregroundColor(ink.opacity(0.8))
                }
            }
            .tint(caramel)
            if state.settings.adhkarAuto {
                Text("سرعة قراءتك").font(AppFont.plex(14, .medium)).foregroundColor(ink.opacity(0.82))
                choices([("هادئ", "على مهل"), ("متوسط", "عادية"), ("سريع", "معتاد عليها")],
                        selected: state.settings.readSpeed) { state.settings.readSpeed = $0 }
            }
            Divider()
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(morningAdhkar.enumerated()), id: \.offset) { k, x in
                            row(k, x).id(k)
                        }
                    }
                }
                .onAppear { proxy.scrollTo(i, anchor: .center) }
            }
        }
        .foregroundColor(ink)
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .background(Color(hex: 0xFFFAF4).ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func choices(_ items: [(String, String)], selected: Int, pick: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 8) {
            ForEach(0..<items.count, id: \.self) { k in
                let on = k == selected
                Button { pick(k) } label: {
                    VStack(spacing: 2) {
                        Text(items[k].0).font(AppFont.plex(15, .semibold))
                        Text(items[k].1).font(AppFont.plex(12)).opacity(0.85)
                    }
                    .foregroundColor(on ? cream : ink)
                    .frame(maxWidth: .infinity).frame(height: 56)
                    .background(RoundedRectangle(cornerRadius: 16).fill(on ? caramel : Color.clear))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(on ? Color.clear : ink.opacity(0.25)))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func row(_ k: Int, _ x: Dhikr) -> some View {
        let st = done || k < i ? 0 : k == i ? 1 : 2
        return Button { go(k) } label: {
            HStack(spacing: 12) {
                ZStack {
                    if st == 0 { Circle().fill(caramel) }
                    else if st == 1 { Circle().strokeBorder(caramel, lineWidth: 2) }
                    else { Circle().strokeBorder(ink.opacity(0.3), lineWidth: 1) }
                    Text(st == 0 ? "✓" : "\(k + 1)").font(AppFont.plex(13, .semibold))
                        .foregroundColor(st == 0 ? cream : st == 1 ? caramel : ink.opacity(0.75))
                }
                .frame(width: 28, height: 28)
                Text(x.text).font(AppFont.plex(15)).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                Text(repeatText(x.count)).font(AppFont.plex(13)).foregroundColor(ink.opacity(0.8))
            }
            .padding(.horizontal, 4)
            .frame(minHeight: 56)
            .background(RoundedRectangle(cornerRadius: 14).fill(st == 1 ? caramel.opacity(0.1) : Color.clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(Rectangle().fill(ink.opacity(0.08)).frame(height: 1), alignment: .bottom)
    }
}
