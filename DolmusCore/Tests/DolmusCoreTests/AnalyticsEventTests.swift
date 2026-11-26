import Testing
@testable import DolmusCore

@Suite struct AnalyticsEventTests {
    /// Her olaydan bir örnek: ad ve parametre kurallarını hepsinde birden denemek için.
    static let samples: [AnalyticsEvent] = [
        .screenView("Harita"),
        .placeView("Konak"),
        .hatView(id: "123", name: "Bornova - Konak", source: .map),
        .favorite(id: "123", name: "Bornova - Konak", added: true),
        .favorite(id: "123", name: "Bornova - Konak", added: false),
        .eventView(title: "Konser", category: "Müzik"),
        .eventAction(title: "Konser", action: .directions),
        .reviewRequest(attempt: 1),
        .journeyStart(from: "Bornova Metro", to: "Şirinyer", rides: 2),
        .journeyEnd(reason: .arrived),
        .deepLinkOpen(.journey, source: .url),
    ] + AnalyticsEvent.routeSearch(from: "Konak", to: "Bornova", results: 0)

    static let androidNames: Set = [
        "screen_view", "route_search", "route_no_result", "place_view", "hat_view",
        "favorite_add", "favorite_remove", "event_view", "event_action", "review_request",
    ]
    /// Android'de karşılığı olmayanlar; eklemeden önce bilerek buraya yazılır.
    static let iosOnlyNames: Set = ["journey_start", "journey_end", "deep_link_open"]

    // MARK: Android'le aynı adlar ve parametreler (`lib/analytics.dart`)

    @Test("Android'deki bütün olay adları var; fazlası yalnızca iOS'a özgü olanlar")
    func sameEventNamesAsAndroid() {
        #expect(Set(Self.samples.map(\.name)) == Self.androidNames.union(Self.iosOnlyNames))
        #expect(Self.androidNames.isDisjoint(with: Self.iosOnlyNames))
    }

    @Test("Ekran görüntüleme: ad hem screen_name hem screen_class")
    func screenView() {
        let event = AnalyticsEvent.screenView("Hatlar")
        #expect(event.name == "screen_view")
        #expect(event.parameters == ["screen_name": "Hatlar", "screen_class": "Hatlar"])
    }

    @Test("Sonuçlu arama tek olay, found 1")
    func routeSearchFound() {
        let events = AnalyticsEvent.routeSearch(from: "Konak", to: "Bornova", results: 3)
        #expect(events.count == 1)
        #expect(events[0].name == "route_search")
        #expect(events[0].parameters == ["from": "Konak", "to": "Bornova", "results": 3, "found": 1])
    }

    @Test("Sonuçsuz arama: route_search (found 0) ve ardından route_no_result")
    func routeSearchNotFound() {
        let events = AnalyticsEvent.routeSearch(from: "Konak", to: "Gaziemir", results: 0)
        #expect(events.map(\.name) == ["route_search", "route_no_result"])
        #expect(events[0].parameters == ["from": "Konak", "to": "Gaziemir", "results": 0, "found": 0])
        #expect(events[1].parameters == ["from": "Konak", "to": "Gaziemir"])
    }

    @Test("Yer ve hat olayları")
    func placeAndHat() {
        #expect(AnalyticsEvent.placeView("Alsancak").parameters == ["place": "Alsancak"])

        let map = AnalyticsEvent.hatView(id: "45", name: "Buca - Konak", source: .map)
        #expect(map.name == "hat_view")
        #expect(map.parameters == ["hat_id": "45", "hat_name": "Buca - Konak", "where": "map"])
        #expect(AnalyticsEvent.hatView(id: "45", name: "Buca - Konak", source: .detail).parameters["where"] == "detail")
    }

    @Test("Favori eklemek ve çıkarmak iki ayrı olay")
    func favorite() {
        let added = AnalyticsEvent.favorite(id: "45", name: "Buca - Konak", added: true)
        let removed = AnalyticsEvent.favorite(id: "45", name: "Buca - Konak", added: false)
        #expect(added.name == "favorite_add")
        #expect(removed.name == "favorite_remove")
        #expect(added.parameters == ["hat_id": "45", "hat_name": "Buca - Konak"])
        #expect(removed.parameters == added.parameters)
    }

    @Test("Etkinlik olayları; kategorisiz etkinlikte \"-\"")
    func events() {
        #expect(AnalyticsEvent.eventView(title: "Sergi", category: "SERGİ").parameters
            == ["event_title": "Sergi", "event_category": "SERGİ"])
        #expect(AnalyticsEvent.eventView(title: "Sergi", category: nil).parameters["event_category"] == "-")
        #expect(AnalyticsEvent.eventAction(title: "Sergi", action: .map).parameters
            == ["event_title": "Sergi", "action": "map"])
        #expect(AnalyticsEvent.eventAction(title: "Sergi", action: .directions).parameters["action"] == "directions")
    }

    @Test("Değerlendirme isteği deneme sayısını tamsayı olarak taşır")
    func reviewRequest() {
        let event = AnalyticsEvent.reviewRequest(attempt: 2)
        #expect(event.name == "review_request")
        #expect(event.parameters == ["attempt": 2])
    }

    // MARK: Yalnızca iOS'ta olanlar

    @Test("Yolculuk başladı: uçların adları ve dolmuş sayısı")
    func journeyStart() {
        let event = AnalyticsEvent.journeyStart(from: "Bornova Metro", to: "Şirinyer", rides: 2)
        #expect(event.name == "journey_start")
        #expect(event.parameters == ["from": "Bornova Metro", "to": "Şirinyer", "rides": 2])
    }

    @Test("Yolculuk bitti: her neden kendi adıyla", arguments: AnalyticsEvent.JourneyEndReason.allCases)
    func journeyEnd(reason: AnalyticsEvent.JourneyEndReason) {
        let event = AnalyticsEvent.journeyEnd(reason: reason)
        #expect(event.name == "journey_end")
        #expect(event.parameters == ["reason": .string(reason.rawValue)])
    }

    @Test("Adresle açılış: her hedefin adı ve kaynağı", arguments: [
        (DeepLink.commute(.toHome), "commute_home"),
        (.commute(.toWork), "commute_work"),
        (.hat(id: "45"), "hat"),
        (.tripPlanner, "plan"),
        (.goHome, "go_home"),
        (.settings, "settings"),
        (.journey, "journey"),
    ])
    func deepLinkOpen(link: DeepLink, target: String) {
        let event = AnalyticsEvent.deepLinkOpen(link, source: .control)
        #expect(event.name == "deep_link_open")
        #expect(event.parameters == ["target": .string(target), "source": "control"])
        #expect(AnalyticsEvent.isValidName(target))
    }

    // MARK: Kırpma

    @Test("100 UTF-16 birimine kadar dokunulmaz, fazlası kırpılır")
    func clipsLongText() {
        let exact = String(repeating: "a", count: 100)
        #expect(AnalyticsEvent.clipped(exact) == exact)
        #expect(AnalyticsEvent.clipped(String(repeating: "a", count: 150)) == exact)
    }

    @Test("Türkçe harfler tek birim sayılır")
    func turkishLetters() {
        let text = String(repeating: "ş", count: 120)
        #expect(AnalyticsEvent.clipped(text) == String(repeating: "ş", count: 100))
    }

    @Test("Emoji ortadan bölünmez: sığmayan karakter bütünüyle düşer")
    func doesNotSplitCharacters() {
        let family = "👨‍👩‍👧"  // tek karakter, 8 UTF-16 birimi
        #expect(family.count == 1 && family.utf16.count == 8)
        let text = String(repeating: "a", count: 96) + family + "b"
        #expect(AnalyticsEvent.clipped(text) == String(repeating: "a", count: 96))
    }

    @Test("Kırpma bütün dizgi parametrelerine uygulanır, tamsayılara dokunmaz")
    func clipsEveryStringParameter() {
        let long = String(repeating: "x", count: 130)
        let events = AnalyticsEvent.routeSearch(from: long, to: long, results: 0)
        for event in events {
            for (key, value) in event.parameters {
                if case .string(let text) = value {
                    #expect(text.utf16.count == 100, "\(event.name).\(key)")
                }
            }
        }
        #expect(events[0].parameters["results"] == 0)
    }

    // MARK: Ad kuralları

    @Test("Bütün olay ve parametre adları Firebase'in kurallarına uyar")
    func namesFollowFirebaseRules() {
        for event in Self.samples {
            #expect(AnalyticsEvent.isValidName(event.name), "\(event.name)")
            for key in event.parameters.keys {
                #expect(AnalyticsEvent.isValidName(key), "\(event.name).\(key)")
            }
        }
    }

    @Test("Ad kuralı geçersiz adları yakalar", arguments: [
        "", "1route", "_route", "route-search", "rota_ş", "route search",
        "firebase_route", "google_route", "ga_route",
        String(repeating: "a", count: 41),
    ])
    func rejectsInvalidNames(name: String) {
        #expect(!AnalyticsEvent.isValidName(name))
    }

    @Test("Ad kuralı geçerli adları kabul eder", arguments: [
        "a", "route_search", "hat_view2", String(repeating: "a", count: 40),
    ])
    func acceptsValidNames(name: String) {
        #expect(AnalyticsEvent.isValidName(name))
    }
}
