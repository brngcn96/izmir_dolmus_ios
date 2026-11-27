//
//  UpdateChecker.swift
//  IzmirDolmus
//
//  Created by Baran Göcen on 27.11.2026.
//

import DolmusCore
import FirebaseRemoteConfig
import Foundation
import Observation

/// Zorunlu güncelleme: en düşük geçerli sürüm Firebase Remote Config'te (`ios_min_version`).
/// Firebase yalnızca `AppEnvironment.collectsAnalytics` iken başladığı için ancak o zaman
/// bakar; Debug'da denemek için `-FIRDebugEnabled`.
@Observable
final class UpdateChecker {
    private(set) var isUpdateRequired = false

    private let isEnabled: Bool
    private static let key = "ios_min_version"

    init(isEnabled: Bool = AppEnvironment.collectsAnalytics) {
        self.isEnabled = isEnabled
    }

    /// Açılışta ve uygulama öne her geldiğinde çağrılır.
    func check() async {
        guard isEnabled else { return }
        // `App.init` Firebase başlamadan çalışır; Remote Config'e ancak burada dokunulur.
        let config = RemoteConfig.remoteConfig()
        let settings = RemoteConfigSettings()
        #if DEBUG
        settings.minimumFetchInterval = 0
        #else
        settings.minimumFetchInterval = 3600
        #endif
        config.configSettings = settings
        // Ağ yoksa ya da hata olursa son etkinleştirilen değer kalır (diskte saklanır).
        _ = try? await config.fetchAndActivate()
        let minimum = config.configValue(forKey: Self.key).stringValue
        isUpdateRequired = UpdateRequirement.isRequired(current: Self.currentVersion, minimum: minimum)
    }

    /// Çalışan sürüm (Info.plist'teki `CFBundleShortVersionString`, ör. "1.0.2").
    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}
