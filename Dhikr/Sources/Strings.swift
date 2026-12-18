import Foundation

/// The few interface strings, in Arabic and English. Adhkar and the verse are never translated.
struct L {
    let ar: Bool

    var reminderEvery: String { ar ? "التذكير كل" : "Remind every" }
    var minute: String { ar ? "دقيقة" : "minute" }
    var stop: String { ar ? "إيقاف التذكير" : "Stop reminders" }
    var start: String { ar ? "ابدأ التذكير" : "Start reminders" }
    var setWindow: String { ar ? "حدّد وقت التذكير" : "Set reminder hours" }
    var setWindowHint: String { ar ? "حدّد وقت التذكير من هنا" : "Set your reminder hours here" }
    var reminderHours: String { ar ? "وقت التذكير" : "Reminder hours" }
    var reminderHoursNote: String { ar ? "يذكّرك بين هذين الوقتين كل يوم" : "You are reminded between these times every day" }
    var from: String { ar ? "من" : "From" }
    var to: String { ar ? "إلى" : "To" }
    var done: String { ar ? "تم" : "Done" }
    var allDay: String { ar ? "طوال اليوم" : "All day" }
    func remindsFor(_ d: String) -> String { ar ? "يذكّرك \(d) في اليوم" : "Reminds you \(d) a day" }
    func startsAt(_ t: String) -> String { ar ? "يبدأ \(t)" : "Starts \(t)" }
    func restUntil(_ name: String, _ t: String) -> String { ar ? "\(name) · حتى \(t)" : "\(name) · until \(t)" }

    var settings: String { ar ? "الإعدادات" : "Settings" }
    var restTimes: String { ar ? "أوقات الراحة" : "Rest times" }
    var addRest: String { ar ? "إضافة وقت راحة" : "Add a rest time" }
    var restNote: String { ar ? "يتوقف التذكير خلالها، ثم يكمل تلقائياً." : "Reminders pause during it, then resume." }
    var restTime: String { ar ? "وقت الراحة" : "Rest time" }
    var name: String { ar ? "الاسم" : "Name" }
    var namePlaceholder: String { ar ? "اكتب اسماً، مثل: الغداء" : "Type a name, e.g. Lunch" }
    var nap: String { ar ? "القيلولة" : "Nap" }
    var rest: String { ar ? "راحة" : "Rest" }
    var delete: String { ar ? "حذف" : "Delete" }
    var whereAlert: String { ar ? "أين يصلك التنبيه؟" : "Where should alerts arrive?" }
    var phone: String { ar ? "الجوال" : "Phone" }
    var band: String { ar ? "السوار" : "Band" }
    var both: String { ar ? "الاثنين" : "Both" }
    var phoneNote: String { ar ? "يهتز الجوال بنمط مختلف في كل تذكير، بلا أي إشعار." : "The phone vibrates with a different pattern each time, with no notification." }
    var bandNote: String { ar ? "يصل للسوار تنبيه صامت فيه الذكر، ويُحذف تلقائياً بعد ثوانٍ. فعّل «منبه الذكر» في إشعارات تطبيق السوار." : "Your band gets a silent alert with the dhikr, removed after a few seconds. Enable this app in your band app's notifications." }
    var bothNote: String { ar ? "يهتز الجوال، ويصل للسوار تنبيه صامت فيه الذكر يُحذف تلقائياً بعد ثوانٍ." : "The phone vibrates, and the band gets a silent alert that is removed after a few seconds." }
    var notificationsOff: String { ar ? "الإشعارات مغلقة — اضغط لتفعيلها" : "Notifications are off — tap to turn them on" }
    var vibration: String { ar ? "الاهتزاز" : "Vibration" }
    var vary: String { ar ? "تنويع الاهتزاز" : "Vary vibration" }
    var varyNote: String { ar ? "نمط مختلف كل مرة حتى لا تعتاده" : "A different pattern each time so you don't get used to it" }
    var tryNow: String { ar ? "جرّب الآن" : "Try now" }
    var language: String { ar ? "اللغة" : "Language" }
    var morningAdhkar: String { ar ? "أذكار الصباح" : "Morning adhkar" }
    var closingNote: String { ar ? "اترك التطبيق في الخلفية ولا تغلقه من قائمة التطبيقات ليستمر التذكير والجوال مقفل." : "Leave the app in the background and don't close it from the app switcher, so reminders continue while the phone is locked." }

    var stoppedTitle: String { ar ? "توقّف التذكير" : "Reminders stopped" }
    var stoppedBody: String { ar ? "افتح منبه الذكر ليستأنف" : "Open the app to resume" }
}
