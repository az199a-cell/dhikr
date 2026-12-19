import SwiftUI
import UIKit

private func dateFrom(_ minute: Int) -> Date {
    Calendar.current.date(bySettingHour: (minute / 60) % 24, minute: minute % 60, second: 0, of: Date()) ?? Date()
}

private func minuteFrom(_ date: Date) -> Int { Schedule.minuteOfDay(date) }

/// «وقت التذكير»: from and to with native wheels. Saving it the first time starts the reminders.
struct WindowSheet: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var from = Date()
    @State private var to = Date()

    var body: some View {
        let l = state.l
        let pal = Palette.of(.day)
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text(l.reminderHours).font(AppFont.plex(20, .medium))
                Text(l.reminderHoursNote).font(AppFont.plex(14)).foregroundColor(pal.groundMuted)
            }
            // Stacked, not side by side: a wheel time picker has a fixed minimum width,
            // and two in one row are wider than the phone, which cut the sheet off.
            VStack(spacing: 12) {
                wheel(l.from, $from, pal)
                wheel(l.to, $to, pal)
            }
            let len = (minuteFrom(to) - minuteFrom(from) + 1440) % 1440
            Text(len == 0 ? l.allDay : l.remindsFor(Fmt.duration(len, ar: state.ar)))
                .font(AppFont.plex(14))
                .foregroundColor(pal.groundMuted)
                .frame(maxWidth: .infinity)
            Button {
                var s = state.settings
                s.windowStart = minuteFrom(from)
                s.windowEnd = minuteFrom(to)
                if !s.windowSet {
                    s.windowSet = true
                    s.running = true
                    ReminderEngine.shared.requestNotifications()
                }
                state.settings = s
                dismiss()
            } label: {
                Text(l.done).font(AppFont.plex(17, .medium))
                    .foregroundColor(pal.onMain)
                    .frame(maxWidth: .infinity).frame(height: 56)
                    .background(Capsule().fill(pal.main))
            }
            .buttonStyle(.plain)
        }
        .foregroundColor(pal.groundInk)
        .padding(.horizontal, 20)
        .padding(.top, 28)
        .padding(.bottom, 12)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(pal.sheet.ignoresSafeArea())
        .environment(\.layoutDirection, state.ar ? .rightToLeft : .leftToRight)
        .presentationDetents([.height(650)])
        .presentationDragIndicator(.visible)
        .onAppear {
            from = dateFrom(state.settings.windowStart)
            to = dateFrom(state.settings.windowEnd)
        }
    }

    private func wheel(_ title: String, _ value: Binding<Date>, _ pal: Palette) -> some View {
        VStack(spacing: 2) {
            Text(title).font(AppFont.plex(14)).foregroundColor(pal.groundMuted).padding(.top, 10)
            DatePicker(title, selection: value, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .environment(\.locale, Locale(identifier: state.ar ? "ar@numbers=latn" : "en_US"))
                .environment(\.layoutDirection, .leftToRight)
                .frame(maxWidth: .infinity)
                .frame(height: 150)
                .clipped()
        }
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(pal.btnLine, lineWidth: 1))
    }
}

struct SettingsView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    var openAdhkar: () -> Void
    @State private var editing: RestPeriod?
    @State private var notificationsOK = true

    var body: some View {
        let l = state.l
        let pal = Palette.of(.day)
        NavigationStack {
            List {
                Section {
                    Button(action: openAdhkar) {
                        HStack {
                            Image(systemName: "sun.horizon").foregroundColor(pal.accent)
                            Text(l.morningAdhkar).font(AppFont.plex(16, .medium))
                            Spacer()
                            Image(systemName: state.ar ? "chevron.left" : "chevron.right").foregroundColor(pal.groundMuted)
                        }
                    }
                }

                Section {
                    ForEach(state.settings.rests) { r in
                        Button { editing = r } label: {
                            HStack {
                                Text(r.name.isEmpty ? l.rest : r.name).font(AppFont.plex(16))
                                Spacer()
                                Text("\(Fmt.time(r.start, ar: state.ar)) – \(Fmt.time(r.end, ar: state.ar))")
                                    .font(AppFont.plex(15)).foregroundColor(pal.groundMuted)
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                        }
                    }
                    .onDelete { idx in state.settings.rests.remove(atOffsets: idx) }
                    Button {
                        let r = RestPeriod(name: l.rest, start: 13 * 60, end: 14 * 60)
                        state.settings.rests.append(r)
                        editing = r
                    } label: {
                        Label(l.addRest, systemImage: "plus.circle").font(AppFont.plex(16))
                    }
                } header: {
                    Text(l.restTimes).font(AppFont.plex(14, .medium))
                } footer: {
                    Text(l.restNote).font(AppFont.plex(13))
                }

                Section {
                    Picker(l.whereAlert, selection: $state.settings.destination) {
                        Text(l.phone).tag(Destination.phone)
                        Text(l.band).tag(Destination.band)
                        Text(l.both).tag(Destination.both)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: state.settings.destination) { d in
                        if d != .phone { ReminderEngine.shared.requestNotifications { _ in refreshPermission() } }
                    }
                    if state.settings.destination != .phone && !notificationsOK {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                        } label: {
                            Text(l.notificationsOff).font(AppFont.plex(14, .medium)).foregroundColor(.red)
                        }
                    }
                } header: {
                    Text(l.whereAlert).font(AppFont.plex(14, .medium))
                } footer: {
                    Text(state.settings.destination == .phone ? l.phoneNote : state.settings.destination == .band ? l.bandNote : l.bothNote)
                        .font(AppFont.plex(13))
                }

                Section {
                    Toggle(isOn: $state.settings.varyVibration) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(l.vary).font(AppFont.plex(16))
                            Text(l.varyNote).font(AppFont.plex(12.5)).foregroundColor(pal.groundMuted)
                        }
                    }
                    .tint(pal.accent)
                    Button { ReminderEngine.shared.fire(test: true) } label: {
                        Label(l.tryNow, systemImage: "iphone.radiowaves.left.and.right").font(AppFont.plex(16))
                    }
                } header: {
                    Text(l.vibration).font(AppFont.plex(14, .medium))
                }

                Section {
                    Picker(l.language, selection: $state.settings.language) {
                        Text("العربية").tag(AppLanguage.ar)
                        Text("English").tag(AppLanguage.en)
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text(l.language).font(AppFont.plex(14, .medium))
                } footer: {
                    Text(l.closingNote).font(AppFont.plex(13)).padding(.top, 8)
                }
            }
            .scrollContentBackground(.hidden)
            .background(pal.sheet.ignoresSafeArea())
            .tint(pal.accent)
            .foregroundColor(pal.groundInk)
            .navigationTitle(l.settings)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(l.done) { dismiss() }.font(AppFont.plex(16, .medium))
                }
            }
        }
        .environment(\.layoutDirection, state.ar ? .rightToLeft : .leftToRight)
        .sheet(item: $editing) { r in
            RestEditor(rest: r).environmentObject(state)
        }
        .onAppear { refreshPermission() }
    }

    private func refreshPermission() {
        ReminderEngine.shared.notificationsAllowed { ok in notificationsOK = ok }
    }
}

/// Edit one rest: free name with two presets, from/to wheels, a bar preview and its length.
struct RestEditor: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    let rest: RestPeriod
    @State private var name = ""
    @State private var from = Date()
    @State private var to = Date()

    var body: some View {
        let l = state.l
        let pal = Palette.of(.day)
        let s = minuteFrom(from), e = minuteFrom(to)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(l.restTime).font(AppFont.plex(20, .medium))
                Text(l.name).font(AppFont.plex(14)).foregroundColor(pal.groundMuted)
                TextField(l.namePlaceholder, text: $name)
                    .font(AppFont.plex(17))
                    .padding(.horizontal, 14).frame(height: 50)
                    .background(RoundedRectangle(cornerRadius: 14).stroke(pal.btnLine))
                    .onChange(of: name) { v in if v.count > 20 { name = String(v.prefix(20)) } }
                HStack(spacing: 8) {
                    ForEach([l.nap, l.rest], id: \.self) { preset in
                        Button { name = preset } label: {
                            Text(preset).font(AppFont.plex(14, name == preset ? .medium : .regular))
                                .padding(.horizontal, 18).frame(height: 40)
                                .foregroundColor(name == preset ? pal.onAccent : pal.groundInk)
                                .background(Capsule().fill(name == preset ? pal.accent : Color.clear))
                                .overlay(Capsule().stroke(name == preset ? Color.clear : pal.btnLine))
                        }
                        .buttonStyle(.plain)
                    }
                }
                VStack(spacing: 12) {
                    picker(l.from, $from, pal)
                    picker(l.to, $to, pal)
                }
                bar(s, e, pal)
                Text((state.ar ? "مدتها " : "Length ") + Fmt.duration((e - s + 1440) % 1440, ar: state.ar))
                    .font(AppFont.plex(14)).foregroundColor(pal.groundMuted)
                HStack(spacing: 12) {
                    Button(role: .destructive) {
                        state.settings.rests.removeAll { $0.id == rest.id }
                        dismiss()
                    } label: {
                        Text(l.delete).font(AppFont.plex(16, .medium))
                            .frame(maxWidth: .infinity).frame(height: 52)
                            .overlay(Capsule().stroke(Color.red.opacity(0.5)))
                    }
                    Button { save(); dismiss() } label: {
                        Text(l.done).font(AppFont.plex(16, .medium)).foregroundColor(pal.onMain)
                            .frame(maxWidth: .infinity).frame(height: 52)
                            .background(Capsule().fill(pal.main))
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(20)
        }
        .foregroundColor(pal.groundInk)
        .background(pal.sheet.ignoresSafeArea())
        .environment(\.layoutDirection, state.ar ? .rightToLeft : .leftToRight)
        .presentationDetents([.large])
        .onAppear {
            name = rest.name
            from = dateFrom(rest.start)
            to = dateFrom(rest.end)
        }
        .onDisappear { save() }
    }

    private func save() {
        guard let i = state.settings.rests.firstIndex(where: { $0.id == rest.id }) else { return }
        var r = state.settings.rests[i]
        r.name = name.trimmingCharacters(in: .whitespaces)
        r.start = minuteFrom(from)
        r.end = minuteFrom(to)
        if r != state.settings.rests[i] { state.settings.rests[i] = r }
    }

    private func picker(_ title: String, _ v: Binding<Date>, _ pal: Palette) -> some View {
        VStack(spacing: 2) {
            Text(title).font(AppFont.plex(14)).foregroundColor(pal.groundMuted).padding(.top, 8)
            DatePicker(title, selection: v, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel).labelsHidden()
                .environment(\.locale, Locale(identifier: state.ar ? "ar@numbers=latn" : "en_US"))
                .environment(\.layoutDirection, .leftToRight)
                .frame(maxWidth: .infinity)
                .frame(height: 150).clipped()
        }
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(pal.btnLine))
    }

    /// Where this rest sits inside the reminder window.
    private func bar(_ s: Int, _ e: Int, _ pal: Palette) -> some View {
        let set = state.settings
        let len = CGFloat(Schedule.windowLength(set))
        let a = CGFloat((s - set.windowStart + 1440) % 1440) / len
        let b = min(1, CGFloat((e - set.windowStart + 1440) % 1440) / len)
        return GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(pal.groundInk.opacity(0.12))
                if a < 1, b > a {
                    Capsule().fill(pal.accent)
                        .frame(width: g.size.width * (b - a))
                        .offset(x: g.size.width * a)
                }
            }
        }
        .frame(height: 10)
    }
}
