//
//  AnalyticsScreen.swift
//  IzmirDolmus
//
//  Created by Baran Göcen on 25.11.2026.
//

import DolmusCore
import SwiftUI

extension AppTab {
    /// Android'deki sekme adları (`_tabNames`).
    var screenName: String {
        switch self {
        case .home: "Anasayfa"
        case .map: "Harita"
        case .hats: "Hatlar"
        case .favorites: "Favoriler"
        case .settings: "Ayarlar"
        }
    }
}

extension Route {
    /// Android'deki route adları (`RouteSettings(name:)`); lisanslar yalnızca iOS'ta.
    var screenName: String {
        switch self {
        case .hat: "HatDetay"
        case .events: "Etkinlikler"
        case .event: "EtkinlikDetay"
        case .licenses: "Lisanslar"
        }
    }
}

extension View {
    /// Bu ekran her göründüğünde `screen_view` gönderir.
    func analyticsScreen(_ name: String) -> some View {
        modifier(AnalyticsScreenModifier(name: name))
    }
}

private struct AnalyticsScreenModifier: ViewModifier {
    let name: String
    @Environment(\.analytics) private var analytics

    func body(content: Content) -> some View {
        content.onAppear { analytics.log(.screenView(name)) }
    }
}
