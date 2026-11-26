import Foundation

/// Analitik için cihazda kimlik saklama izni (consent mode'daki `analytics_storage`),
/// UMP'nin kaydettiği IAB TCF rızasından çıkarılır. Google Analytics TCF'ten yalnızca
/// reklam izinlerini (`ad_storage`, `ad_user_data`, `ad_personalization`) kendisi
/// çıkarıyor; bu izni uygulamanın vermesi gerekiyor.
public enum AnalyticsConsent {
    /// GDPR geçerli değilse (ör. Türkiye) izin var. Geçerliyse TCF'in 1. amacı ("cihazda
    /// bilgi saklama ve erişme") onaylandıysa var.
    /// - Parameters:
    ///   - gdprApplies: `IABTCF_gdprApplies`: 1 geçerli, 0 değil; `nil` rıza akışı henüz
    ///     hiç tamamlanmadı demek.
    ///   - purposeConsents: `IABTCF_PurposeConsents`: n. karakter n. amacın onayı ("1"/"0").
    public static func allowsAnalyticsStorage(gdprApplies: Int?, purposeConsents: String?) -> Bool {
        guard gdprApplies == 1 else { return true }
        return purposeConsents?.first == "1"
    }
}
