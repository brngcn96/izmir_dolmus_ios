//
//  AnalyticsTracker.swift
//  IzmirDolmus
//
//  Created by Baran Göcen on 25.11.2026.
//

import DolmusCore
import SwiftUI

/// Analitik olaylarını bir yere gönderen nesne. Ekranlar hangisinin geldiğini bilmez:
/// Firebase'e gönderen de olabilir, hiçbir şey yapmayan da (bkz. `AppEnvironment.analytics`).
nonisolated protocol AnalyticsTracker: Sendable {
    func log(_ event: AnalyticsEvent)
    /// Analitik için cihazda kimlik saklama izni (`analytics_storage`); bkz. `AnalyticsConsent`.
    func setAnalyticsStorage(allowed: Bool)
}

extension AnalyticsTracker {
    /// Birden çok olay; ör. sonuçsuz arama `route_search` ve `route_no_result` döner.
    func log(_ events: [AnalyticsEvent]) {
        events.forEach(log)
    }
}

/// Hiçbir şey göndermeyen izleyici: Debug'da (DebugView açık değilken), UI testlerinde
/// ve önizlemelerde.
nonisolated struct DisabledTracker: AnalyticsTracker {
    func log(_ event: AnalyticsEvent) {}
    func setAnalyticsStorage(allowed: Bool) {}
}

extension EnvironmentValues {
    /// Ekranların olay gönderdiği izleyici. Gerçeği kökte (`IzmirDolmusApp`) verilir;
    /// verilmediği yerde (önizleme) hiçbir şey gönderilmez.
    @Entry var analytics: any AnalyticsTracker = DisabledTracker()
}

