import Testing
@testable import DolmusCore

@Suite struct AnalyticsConsentTests {
    @Test("GDPR geçerli değilse ya da henüz bilinmiyorsa izin var", arguments: [nil, 0] as [Int?])
    func outsideGDPR(gdprApplies: Int?) {
        #expect(AnalyticsConsent.allowsAnalyticsStorage(gdprApplies: gdprApplies, purposeConsents: nil))
        #expect(AnalyticsConsent.allowsAnalyticsStorage(gdprApplies: gdprApplies, purposeConsents: "0000"))
    }

    @Test("GDPR geçerliyse 1. amacın onayına bakılır")
    func insideGDPR() {
        #expect(AnalyticsConsent.allowsAnalyticsStorage(gdprApplies: 1, purposeConsents: "1111111111"))
        #expect(AnalyticsConsent.allowsAnalyticsStorage(gdprApplies: 1, purposeConsents: "1000000000"))
        #expect(!AnalyticsConsent.allowsAnalyticsStorage(gdprApplies: 1, purposeConsents: "0111111111"))
    }

    @Test("GDPR geçerli ama onay dizgisi yok ya da boşsa izin yok", arguments: [nil, ""] as [String?])
    func missingConsentString(purposeConsents: String?) {
        #expect(!AnalyticsConsent.allowsAnalyticsStorage(gdprApplies: 1, purposeConsents: purposeConsents))
    }
}
