//
//  FirebaseTracker.swift
//  IzmirDolmus
//
//  Created by Baran Göcen on 25.11.2026.
//

import DolmusCore
import FirebaseAnalytics

/// Olayları Firebase Analytics'e gönderir. Yalnızca `FirebaseApp.configure()` çağrıldıysa
/// kullanılır (bkz. `AppEnvironment.analytics`).
nonisolated struct FirebaseTracker: AnalyticsTracker {
    func log(_ event: AnalyticsEvent) {
        Analytics.logEvent(event.name, parameters: event.parameters.mapValues(\.firebaseValue))
    }

    /// Değer SDK'da kalıcıdır: bir sonraki açılışta rıza akışı bitene kadar da geçerli.
    func setAnalyticsStorage(allowed: Bool) {
        Analytics.setConsent([.analyticsStorage: allowed ? .granted : .denied])
    }
}

nonisolated private extension AnalyticsEvent.Value {
    /// SDK'nın beklediği tip: `String` ya da `Int` (Objective-C'de `NSString`, `NSNumber`).
    var firebaseValue: Any {
        switch self {
        case .string(let text): text
        case .int(let number): number
        }
    }
}

