import SwiftUI

/// The home screen, drawn on the 390×844 design canvas and scaled to the device.
struct HomeView: View {
    @EnvironmentObject var state: AppState
    @State private var showWindow = false
    @State private var showSettings = false
    @State private var showAdhkar = false

    var body: some View {
        let pal = Palette.of(state.phase)
        GeometryReader { geo in
            let s = min(geo.size.width / 390, geo.size.height / 844)
            let horizon = (geo.size.height - 844 * s) / 2 + 540 * s
            ZStack(alignment: .top) {
                LinearGradient(stops: pal.sky, startPoint: .top, endPoint: .bottom)
                pal.ground.frame(height: max(0, geo.size.height - horizon)).frame(maxHeight: .infinity, alignment: .bottom)
                HomeCanvas(showWindow: $showWindow, showSettings: $showSettings, showAdhkar: $showAdhkar)
                    .frame(width: 390, height: 844)
                    .scaleEffect(s)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
        .ignoresSafeArea()
        .sheet(isPresented: $showWindow) {
            WindowSheet().environmentObject(state)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(openAdhkar: {
                showSettings = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { showAdhkar = true }
            }).environmentObject(state)
        }
        .fullScreenCover(isPresented: $showAdhkar) {
            AdhkarView().environmentObject(state)
        }
    }
}

private struct HomeCanvas: View {
    @EnvironmentObject var state: AppState
    @Binding var showWindow: Bool
    @Binding var showSettings: Bool
    @Binding var showAdhkar: Bool
    @State private var pulse = false

    private let LY: CGFloat = 540

    var body: some View {
        let pal = Palette.of(state.phase)
        let set = state.settings
        let ar = state.ar
        let l = state.l
        let minute = Schedule.minuteOfDay(state.now)
        let len = Schedule.windowLength(set)
        let passed = Schedule.passed(minute, set)
        let inside = set.windowSet && passed < len
        let pct = inside ? CGFloat(passed) / CGFloat(len) : 0
        let x = X(pct, ar)

        ZStack(alignment: .topLeading) {
            LinearGradient(stops: pal.sky, startPoint: .top, endPoint: .bottom)
                .frame(width: 390, height: 844)

            if state.phase == .night { Stars() }

            LinearGradient(colors: [pal.haze.opacity(0), pal.haze], startPoint: .top, endPoint: .bottom)
                .frame(width: 390, height: 110).position(x: 195, y: 430 + 55)
            pal.ground.frame(width: 390, height: 304).position(x: 195, y: 540 + 152)

            header(pal, ar: ar).position(x: 195, y: 58 + 22)

            Button { showAdhkar = true } label: {
                Text("﴿والذاكرينَ اللَّهَ كثيرًا والذاكراتِ أعدَّ اللَّهُ لهم مغفرةً وأجرًا عظيمًا﴾")
                    .font(AppFont.quran(29))
                    .lineSpacing(14)
                    .multilineTextAlignment(.center)
                    .foregroundColor(pal.verse)
                    .shadow(color: pal.verseShadow, radius: 6, y: 1)
                    .environment(\.layoutDirection, .rightToLeft)
                    .frame(width: 350, height: 250)
            }
            .buttonStyle(.plain)
            .accessibilityHint(l.morningAdhkar)
            .position(x: 195, y: 128 + 125)

            // Sun glow, faded out at the horizon so nothing leaks into the ground
            RadialGradient(colors: [pal.glow, pal.glow.opacity(0.3), .clear], center: .center, startRadius: 0, endRadius: 70)
                .frame(width: 140, height: 140)
                .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.42),
                                             .init(color: .clear, location: 0.52)], startPoint: .top, endPoint: .bottom))
                .position(x: x, y: LY)
                .allowsHitTesting(false)

            DayLine(settings: set, pct: pct, ar: ar, pal: pal, y: LY)
                .frame(width: 390, height: 844)
                .allowsHitTesting(false)

            restLabels(set, pal, ar: ar)

            Circle().stroke(pal.ring, lineWidth: 1.5)
                .frame(width: 44, height: 44)
                .scaleEffect(pulse ? 1.5 : 0.9)
                .opacity(pulse ? 0 : 0.9)
                .position(x: x, y: LY)
                .allowsHitTesting(false)

            if state.phase == .night {
                MoonView(age: Sun.moonAge(state.now))
                    .frame(width: 24, height: 24)
                    .shadow(color: Color(hex: 0xF1E9DC, 0.55), radius: 6)
                    .position(x: x, y: LY)
            } else {
                Circle().fill(pal.sun)
                    .frame(width: 24, height: 24)
                    .shadow(color: pal.sunShadow, radius: 13)
                    .position(x: x, y: LY)
            }

            chip(pal, set: set, minute: minute, inside: inside, ar: ar)
                .position(x: min(max(x, 70), 320), y: LY - 46)

            ends(pal, set: set, ar: ar).position(x: 195, y: 550 + 24)

            if !set.windowSet { hint(pal, ar: ar) }

            counter(pal, ar: ar).position(x: 195, y: 636 + 38)

            bottomBar(pal, ar: ar).position(x: 195, y: 844 - 34 - 28)
        }
        .frame(width: 390, height: 844)
        .environment(\.layoutDirection, .leftToRight)
        .onAppear {
            withAnimation(.easeOut(duration: 3.6).repeatForever(autoreverses: false)) { pulse = true }
        }
    }

    private func X(_ q: CGFloat, _ ar: Bool) -> CGFloat { ar ? 370 - 350 * q : 20 + 350 * q }

    // MARK: Header dates

    private func header(_ pal: Palette, ar: Bool) -> some View {
        let hijri = Text(Fmt.hijri(state.now, ar: ar)).font(AppFont.plex(17, .medium))
        let greg = Text(Fmt.gregorian(state.now)).font(AppFont.plex(16, .medium))
        return HStack {
            dateBox(greg, pal)
            Spacer()
            dateBox(hijri, pal)
        }
        .frame(width: 358)
    }

    private func dateBox(_ t: Text, _ pal: Palette) -> some View {
        t.foregroundColor(pal.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .background(pal.dateBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(pal.dateLine, lineWidth: 1))
    }

    // MARK: Chip above the sun

    private func chip(_ pal: Palette, set: Settings, minute: Int, inside: Bool, ar: Bool) -> some View {
        let l = state.l
        let text: String
        if !set.windowSet {
            text = Fmt.time(minute, ar: ar)
        } else if !inside {
            text = l.startsAt(Fmt.short(set.windowStart, ar: ar))
        } else if let r = Schedule.rest(at: minute, set) {
            let name = r.name.trimmingCharacters(in: .whitespaces).isEmpty ? l.rest : r.name
            text = l.restUntil(name, Fmt.time(r.end, ar: ar))
        } else {
            text = Fmt.time(minute, ar: ar)
        }
        return Text(text)
            .font(AppFont.plex(13, .medium))
            .foregroundColor(pal.ink)
            .fixedSize()
            .frame(height: 44)
    }

    // MARK: Window ends with the pencil

    private func ends(_ pal: Palette, set: Settings, ar: Bool) -> some View {
        let start = set.windowSet ? Fmt.short(set.windowStart, ar: ar) : "؟"
        let end = set.windowSet ? Fmt.short(set.windowEnd, ar: ar) : "؟"
        let startView = Button { showWindow = true } label: {
            Text(start).font(AppFont.plex(15, .medium)).foregroundColor(pal.groundInk)
                .frame(minWidth: 64, minHeight: 48)
        }
        let endView = Button { showWindow = true } label: {
            HStack(spacing: 8) {
                if ar {
                    pencil(pal)
                    Text(end).font(AppFont.plex(15, .medium))
                } else {
                    Text(end).font(AppFont.plex(15, .medium))
                    pencil(pal)
                }
            }
            .foregroundColor(pal.groundInk)
            .frame(minWidth: 88, minHeight: 48)
        }
        .accessibilityLabel(state.l.reminderHours)
        return HStack {
            if ar { endView; Spacer(); startView } else { startView; Spacer(); endView }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
        .frame(width: 390)
    }

    private func pencil(_ pal: Palette) -> some View {
        Image(systemName: "pencil")
            .font(.system(size: 15, weight: .medium))
            .frame(width: 30, height: 30)
            .background(Circle().fill(pal.groundInk.opacity(0.08)))
    }

    // MARK: First-use hint

    @State private var blink = false

    private func hint(_ pal: Palette, ar: Bool) -> some View {
        let ringX: CGFloat = ar ? 46 : 344
        return ZStack {
            Circle().stroke(pal.accent, lineWidth: 2)
                .background(Circle().fill(pal.accent.opacity(0.13)))
                .frame(width: 48, height: 48)
                .scaleEffect(blink ? 1.35 : 1)
                .opacity(blink ? 0.1 : 1)
                .position(x: ringX, y: 552 + 24)
                .allowsHitTesting(false)
            Button { showWindow = true } label: {
                Text(state.l.setWindowHint)
                    .font(AppFont.plex(15, .medium))
                    .foregroundColor(pal.onAccent)
                    .padding(.horizontal, 16)
                    .frame(height: 44)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(pal.accent))
                    .shadow(color: .black.opacity(0.22), radius: 10, y: 8)
                    .opacity(blink ? 0.75 : 1)
            }
            .buttonStyle(.plain)
            .fixedSize()
            .position(x: ar ? 112 : 278, y: 470 + 22)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { blink = true }
        }
    }

    // MARK: Interval counter

    private func counter(_ pal: Palette, ar: Bool) -> some View {
        let v = state.settings.interval
        let numText = v == 1 ? (ar ? "1 دقيقة" : "1 minute") : "\(v)"
        return HStack(spacing: 10) {
            Text(state.l.reminderEvery)
                .font(AppFont.plex(17, pal.labelWeight))
                .foregroundColor(pal.groundInk)
                .fixedSize()
            HStack(spacing: 0) {
                RepeatButton(action: { step(+1) }) {
                    Chevron(up: true).stroke(pal.groundInk, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                        .frame(width: 28, height: 28)
                }
                .accessibilityLabel(ar ? "زيادة" : "Increase")
                Text(numText)
                    .font(AppFont.plex(v == 1 ? 30 : 44, .light))
                    .foregroundColor(pal.groundInk)
                    .monospacedDigit()
                    .frame(minWidth: 92, minHeight: 68)
                    .fixedSize()
                RepeatButton(action: { step(-1) }) {
                    Chevron(up: false).stroke(pal.groundInk, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                        .frame(width: 28, height: 28)
                }
                .accessibilityLabel(ar ? "إنقاص" : "Decrease")
            }
        }
        .environment(\.layoutDirection, ar ? .rightToLeft : .leftToRight)
        .frame(width: 350, height: 76)
    }

    private func step(_ d: Int) {
        let v = min(180, max(1, state.settings.interval + d))
        if v != state.settings.interval {
            state.settings.interval = v
            UISelectionFeedbackGenerator().selectionChanged()
        }
    }

    // MARK: Bottom bar

    private func bottomBar(_ pal: Palette, ar: Bool) -> some View {
        let set = state.settings
        let l = state.l
        let running = set.running && set.windowSet
        let label = !set.windowSet ? l.setWindow : running ? l.stop : l.start
        let main = Button {
            if !set.windowSet { showWindow = true; return }
            if !set.running { ReminderEngine.shared.requestNotifications() }
            state.settings.running.toggle()
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        } label: {
            Text(label)
                .font(AppFont.plex(17, .medium))
                .foregroundColor(running ? pal.onMain : pal.groundInk)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(Capsule().fill(running ? pal.main : Color.clear))
                .overlay(Capsule().stroke(running ? Color.clear : pal.main, lineWidth: 1.5))
                .shadow(color: running ? Color(hex: 0x5A3214, 0.28) : .clear, radius: 9, y: 6)
        }
        .buttonStyle(.plain)

        let settingsBtn = glassButton(pal, systemName: "gearshape", label: l.settings) { showSettings = true }
        let testBtn = glassButton(pal, systemName: "iphone.radiowaves.left.and.right", label: l.tryNow) {
            ReminderEngine.shared.fire(test: true)
        }
        return HStack(spacing: 6) {
            if ar { testBtn; main; settingsBtn } else { settingsBtn; main; testBtn }
        }
        .padding(.horizontal, 12)
        .frame(width: 390)
    }

    private func glassButton(_ pal: Palette, systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 20, weight: .regular))
                .foregroundColor(pal.groundInk)
                .frame(width: 48, height: 48)
                .background(Circle().fill(.ultraThinMaterial))
                .background(Circle().fill(pal.iconGlass))
                .overlay(Circle().stroke(Color.white.opacity(0.55), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    // MARK: Rest labels under their gaps

    private func restLabels(_ set: Settings, _ pal: Palette, ar: Bool) -> some View {
        let len = CGFloat(Schedule.windowLength(set))
        return ZStack {
            if set.windowSet {
                ForEach(set.rests) { r in
                    let a = CGFloat((r.start - set.windowStart + 1440) % 1440) / len
                    let b = min(1, CGFloat((r.end - set.windowStart + 1440) % 1440) / len)
                    if a < 1, b > a, (b - a) * 350 >= 56 {
                        Text(r.name.isEmpty ? state.l.rest : r.name)
                            .font(AppFont.plex(12))
                            .foregroundColor(pal.ink.opacity(0.8))
                            .fixedSize()
                            .position(x: X((a + b) / 2, ar), y: LY - 16)
                    }
                }
            }
        }
        .frame(width: 390, height: 844)
        .allowsHitTesting(false)
    }
}

// MARK: - Pieces

struct Chevron: Shape {
    let up: Bool
    func path(in r: CGRect) -> Path {
        var p = Path()
        let s = r.width / 24
        if up {
            p.move(to: CGPoint(x: 5 * s, y: 15.5 * s))
            p.addLine(to: CGPoint(x: 12 * s, y: 8.5 * s))
            p.addLine(to: CGPoint(x: 19 * s, y: 15.5 * s))
        } else {
            p.move(to: CGPoint(x: 5 * s, y: 8.5 * s))
            p.addLine(to: CGPoint(x: 12 * s, y: 15.5 * s))
            p.addLine(to: CGPoint(x: 19 * s, y: 8.5 * s))
        }
        return p
    }
}

/// A 72×72 button that steps once on touch and repeats while held.
struct RepeatButton<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: () -> Label
    @State private var timer: Timer?
    @State private var pressed = false

    var body: some View {
        label()
            .frame(width: 72, height: 72)
            .contentShape(Rectangle())
            .opacity(pressed ? 0.55 : 1)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !pressed else { return }
                        pressed = true
                        action()
                        timer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { _ in
                            timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in action() }
                        }
                    }
                    .onEnded { _ in
                        pressed = false
                        timer?.invalidate()
                        timer = nil
                    }
            )
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
    }
}

struct Stars: View {
    private let pts: [(CGFloat, CGFloat, CGFloat, Double)] = [
        (40, 120, 1.1, 1), (92, 70, 0.7, 0.6), (150, 150, 1.4, 1), (210, 96, 0.6, 0.5), (300, 64, 1.5, 1),
        (350, 160, 0.8, 0.7), (268, 400, 0.7, 0.5), (70, 430, 0.9, 0.5), (330, 446, 0.5, 0.4), (22, 40, 0.6, 0.5),
        (180, 36, 1, 0.8), (365, 330, 1.2, 1),
    ]
    @State private var twinkle = false
    var body: some View {
        ZStack {
            ForEach(0..<pts.count, id: \.self) { i in
                let p = pts[i]
                Circle().fill(Color.white)
                    .frame(width: p.2 * 2, height: p.2 * 2)
                    .opacity(i % 4 == 2 && twinkle ? p.3 * 0.3 : p.3)
                    .position(x: p.0, y: p.1)
            }
        }
        .frame(width: 390, height: 540)
        .frame(width: 390, height: 844, alignment: .top)
        .allowsHitTesting(false)
        .onAppear { withAnimation(.easeInOut(duration: 2.6).repeatForever()) { twinkle = true } }
    }
}

/// The moon as it is tonight: lit fraction from its age, lit side on the right while waxing.
struct MoonView: View {
    let age: Double
    var body: some View {
        Canvas { ctx, size in
            let r = size.width / 2
            let c = CGPoint(x: r, y: r)
            ctx.fill(Path(ellipseIn: CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0x1B2233)))
            let theta = age / 29.530588853 * 2 * Double.pi
            let waxing = age < 29.530588853 / 2
            let k = (1 - cos(theta)) / 2                 // illuminated fraction
            let rx = r * CGFloat(abs(1 - 2 * k))
            let side: CGFloat = waxing ? 1 : -1
            var p = Path()
            let n = 40
            for i in 0...n {                              // lit limb, top to bottom
                let a = -Double.pi / 2 + Double.pi * Double(i) / Double(n)
                let pt = CGPoint(x: c.x + side * r * CGFloat(cos(a)), y: c.y + r * CGFloat(sin(a)))
                if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
            let bulge: CGFloat = k < 0.5 ? side : -side   // crescent bulges toward the lit side
            for i in 0...n {                              // terminator, bottom to top
                let a = Double.pi / 2 - Double.pi * Double(i) / Double(n)
                p.addLine(to: CGPoint(x: c.x + bulge * rx * CGFloat(cos(a)), y: c.y + r * CGFloat(sin(a))))
            }
            p.closeSubpath()
            ctx.fill(p, with: .color(Color(hex: 0xF1E9DC)))
        }
        .accessibilityLabel("القمر")
    }
}

/// The horizon line: a track for the whole window with holes at rest times, and the lit part up to now.
struct DayLine: View {
    let settings: Settings
    let pct: CGFloat
    let ar: Bool
    let pal: Palette
    let y: CGFloat

    var body: some View {
        Canvas { ctx, _ in
            let X: (CGFloat) -> CGFloat = { q in ar ? 370 - 350 * q : 20 + 350 * q }
            let len = CGFloat(Schedule.windowLength(settings))
            let holes: [(CGFloat, CGFloat)] = settings.rests.compactMap { r in
                let a = CGFloat((r.start - settings.windowStart + 1440) % 1440) / len
                let b = min(1, CGFloat((r.end - settings.windowStart + 1440) % 1440) / len)
                return (a < 1 && b > a) ? (a, b) : nil
            }.sorted { $0.0 < $1.0 }
            func pieces(_ a: CGFloat, _ b: CGFloat) -> Path {
                var out = Path()
                var c = a
                let g: CGFloat = 0.012
                for (h0, h1) in holes {
                    if h1 + g <= c || h0 - g >= b { continue }
                    if h0 - g > c { out.move(to: CGPoint(x: X(c), y: y)); out.addLine(to: CGPoint(x: X(h0 - g), y: y)) }
                    c = max(c, h1 + g)
                }
                if c < b { out.move(to: CGPoint(x: X(c), y: y)); out.addLine(to: CGPoint(x: X(b), y: y)) }
                return out
            }
            let round = StrokeStyle(lineWidth: 2, lineCap: .round)
            ctx.stroke(pieces(pct, 1), with: .color(pal.track), style: round)
            if pct > 0 {
                let trailStart: Double = pal.isDark ? 0.5 : 0.7
                let grad = Gradient(stops: [.init(color: pal.fill.opacity(trailStart), location: 0),
                                            .init(color: pal.fill, location: 1)])
                ctx.stroke(pieces(0, pct),
                           with: .linearGradient(grad, startPoint: CGPoint(x: X(0), y: y), endPoint: CGPoint(x: X(pct), y: y)),
                           style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
        }
    }
}
