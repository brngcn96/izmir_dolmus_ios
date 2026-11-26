import Foundation

/// Bir analitik olayı: adı ve parametreleri. Firebase'i tanımaz; uygulamadaki izleyici
/// bu değeri SDK'nın beklediği sözlüğe çevirip gönderir.
///
/// Olaylar Android'deki `Track` sınıfıyla (`lib/analytics.dart`) aynı adları ve
/// parametreleri kullanır. Böylece iki platform GA4'te aynı raporda toplanır ve
/// `platform` boyutuyla ayrılır. Konum koordinatı gönderilmez, yalnızca yer ve hat adları.
public struct AnalyticsEvent: Sendable, Hashable {
    /// Firebase'in kabul ettiği değer tipleri (String, Int, Double). Android yalnızca
    /// dizgi ve tamsayı gönderiyor; burada da o ikisi var.
    public enum Value: Sendable, Hashable, ExpressibleByStringLiteral, ExpressibleByIntegerLiteral {
        case string(String)
        case int(Int)

        public init(stringLiteral value: String) { self = .string(value) }
        public init(integerLiteral value: Int) { self = .int(value) }
    }

    public let name: String
    public let parameters: [String: Value]

    /// Dizgi değerler `maxValueLength`'e kırpılır (Android'de `_clip`).
    init(_ name: String, _ parameters: [String: Value] = [:]) {
        assert(Self.isValidName(name), "Geçersiz olay adı: \(name)")
        assert(parameters.keys.allSatisfy(Self.isValidName), "Geçersiz parametre adı: \(parameters.keys)")
        self.name = name
        self.parameters = parameters.mapValues { value in
            guard case .string(let text) = value else { return value }
            return .string(Self.clipped(text))
        }
    }
}

// MARK: - Olaylar (Android'deki `Track` ile aynı)

extension AnalyticsEvent {
    /// Sekme ya da itilen ekran görüntülendi. Android `screen_class`'a da aynı adı yazar.
    public static func screenView(_ name: String) -> AnalyticsEvent {
        AnalyticsEvent("screen_view", ["screen_name": .string(name), "screen_class": .string(name)])
    }

    /// Nereden → Nereye araması; `results` bulunan rota sayısı. Sonuç yoksa ardından
    /// `route_no_result` da gelir: Android'de olduğu gibi iki ayrı olay.
    public static func routeSearch(from: String, to: String, results: Int) -> [AnalyticsEvent] {
        let search = AnalyticsEvent("route_search", [
            "from": .string(from),
            "to": .string(to),
            "results": .int(results),
            "found": .int(results > 0 ? 1 : 0),
        ])
        guard results == 0 else { return [search] }
        return [search, AnalyticsEvent("route_no_result", ["from": .string(from), "to": .string(to)])]
    }

    /// Bir yer seçildi (arama, son aramalar, Ev/İş, etkinlik): yakın hatlar açıldı.
    public static func placeView(_ place: String) -> AnalyticsEvent {
        AnalyticsEvent("place_view", ["place": .string(place)])
    }

    /// Hattın nerede görüntülendiği (Android'de `where` parametresi).
    public enum HatViewSource: String, Sendable {
        /// Haritada çizildi.
        case map
        /// Hat detay ekranı açıldı.
        case detail
    }

    public static func hatView(id: String, name: String, source: HatViewSource) -> AnalyticsEvent {
        AnalyticsEvent("hat_view", ["hat_id": .string(id), "hat_name": .string(name), "where": .string(source.rawValue)])
    }

    public static func favorite(id: String, name: String, added: Bool) -> AnalyticsEvent {
        AnalyticsEvent(added ? "favorite_add" : "favorite_remove", ["hat_id": .string(id), "hat_name": .string(name)])
    }

    /// Kategorisi olmayan etkinlikte Android "-" gönderir.
    public static func eventView(title: String, category: String?) -> AnalyticsEvent {
        AnalyticsEvent("event_view", ["event_title": .string(title), "event_category": .string(category ?? "-")])
    }

    /// Etkinlik kartındaki iki eylem.
    public enum EventAction: String, Sendable {
        /// Haritada göster.
        case map
        /// Yol tarifi.
        case directions
    }

    public static func eventAction(title: String, action: EventAction) -> AnalyticsEvent {
        AnalyticsEvent("event_action", ["event_title": .string(title), "action": .string(action.rawValue)])
    }

    /// Değerlendirme istendi; `attempt` kaçıncı deneme olduğu (bkz. `ReviewPolicy`).
    public static func reviewRequest(attempt: Int) -> AnalyticsEvent {
        AnalyticsEvent("review_request", ["attempt": .int(attempt)])
    }
}

// MARK: - Yalnızca iOS'ta olan olaylar (Android'de karşılığı yok)

extension AnalyticsEvent {
    /// Yolculuk modu başladı; `rides` binilecek dolmuş sayısı.
    public static func journeyStart(from: String, to: String, rides: Int) -> AnalyticsEvent {
        AnalyticsEvent("journey_start", ["from": .string(from), "to": .string(to), "rides": .int(rides)])
    }

    /// Yolculuğun nasıl bittiği.
    public enum JourneyEndReason: String, Sendable, CaseIterable {
        /// Varış noktasına gelindi.
        case arrived
        /// Kullanıcı yolculuğu bitirdi.
        case stopped
        /// Canlı Etkinlik kilit ekranından kaldırıldı (ya da sistem bitirdi).
        case dismissed
        /// Azami süre doldu.
        case timeout
        /// Yerine yeni bir yolculuk başlatıldı.
        case replaced
    }

    public static func journeyEnd(reason: JourneyEndReason) -> AnalyticsEvent {
        AnalyticsEvent("journey_end", ["reason": .string(reason.rawValue)])
    }

    /// Uygulamayı kendi adresiyle açan şey.
    public enum DeepLinkSource: String, Sendable {
        /// `izmirdolmus://` adresi: widget ya da Live Activity.
        case url
        /// Denetim Merkezi kontrolü.
        case control
    }

    /// Uygulama bir widget'tan, Live Activity'den ya da Denetim Merkezi'nden açıldı.
    public static func deepLinkOpen(_ link: DeepLink, source: DeepLinkSource) -> AnalyticsEvent {
        AnalyticsEvent("deep_link_open", ["target": .string(link.analyticsTarget), "source": .string(source.rawValue)])
    }
}

extension DeepLink {
    /// `deep_link_open` olayındaki `target`.
    var analyticsTarget: String {
        switch self {
        case .commute(.toHome): "commute_home"
        case .commute(.toWork): "commute_work"
        case .hat: "hat"
        case .tripPlanner: "plan"
        case .goHome: "go_home"
        case .settings: "settings"
        case .journey: "journey"
        }
    }
}

// MARK: - Firebase'in kuralları

extension AnalyticsEvent {
    /// Standart GA4 property'sinde bir dizgi parametrenin en uzun hâli.
    static let maxValueLength = 100
    static let maxNameLength = 40
    static let reservedPrefixes = ["firebase_", "google_", "ga_"]

    /// Olay ve parametre adları: 1–40 karakter, harfle başlar, yalnızca ASCII harf,
    /// rakam ve `_`; ayrılmış önekler kullanılamaz (Firebase'in `logEvent` belgesi).
    static func isValidName(_ name: String) -> Bool {
        guard let first = name.unicodeScalars.first, name.unicodeScalars.count <= maxNameLength else { return false }
        let isLetter = { (scalar: Unicode.Scalar) in scalar.isASCII && scalar.properties.isAlphabetic }
        guard isLetter(first),
              name.unicodeScalars.allSatisfy({ isLetter($0) || ("0"..."9").contains($0) || $0 == "_" })
        else { return false }
        return !reservedPrefixes.contains { name.hasPrefix($0) }
    }

    /// İlk `maxValueLength` UTF-16 birimi; bir karakteri (emoji, birleşik harf) ortadan
    /// bölmez. UTF-16 sayılır çünkü Dart'taki `String.length` (Android'in kırpması) ve
    /// Objective-C'deki `NSString.length` de böyle sayar.
    static func clipped(_ text: String) -> String {
        guard text.utf16.count > maxValueLength else { return text }
        var result = ""
        var length = 0
        for character in text {
            let width = character.utf16.count
            guard length + width <= maxValueLength else { break }
            result.append(character)
            length += width
        }
        return result
    }
}
