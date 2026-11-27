import Testing
@testable import DolmusCore

@Suite struct AppVersionTests {
    @Test("Sayısal karşılaştırma; eksik kısımlar 0")
    func ordering() throws {
        let v = { (text: String) in try #require(AppVersion(text)) }
        #expect(try v("1.0.2") < v("1.0.3"))
        #expect(try v("1.0.9") < v("1.0.10"))
        #expect(try v("1.9") < v("2.0"))
        #expect(try v("1.1") == v("1.1.0"))
        #expect(try !(v("1.0.2") < v("1.0.2")))
        #expect(try v(" 1.0.2 ").description == "1.0.2")
    }

    @Test("Geçersiz sürümler", arguments: ["", " ", "abc", "1..2", "1.0.", ".1", "1.0.a", "-1.0"])
    func invalid(text: String) {
        #expect(AppVersion(text) == nil)
    }

    @Test("Eski sürümde güncelleme zorunlu, eşit ya da yenide değil")
    func requirement() {
        #expect(UpdateRequirement.isRequired(current: "1.0.2", minimum: "1.0.3"))
        #expect(UpdateRequirement.isRequired(current: "1.0.2", minimum: "1.1"))
        #expect(!UpdateRequirement.isRequired(current: "1.0.2", minimum: "1.0.2"))
        #expect(!UpdateRequirement.isRequired(current: "1.0.3", minimum: "1.0.2"))
        #expect(!UpdateRequirement.isRequired(current: "1.0.2", minimum: "1.0.0"))
    }

    @Test("Okunamayan değer asla kilitlemez", arguments: [nil, "", "bozuk", "1.0.x"] as [String?])
    func failsOpen(minimum: String?) {
        #expect(!UpdateRequirement.isRequired(current: "1.0.2", minimum: minimum))
    }

    @Test("Çalışan sürüm okunamıyorsa kilitlemez")
    func unreadableCurrent() {
        #expect(!UpdateRequirement.isRequired(current: "", minimum: "9.9.9"))
    }
}
