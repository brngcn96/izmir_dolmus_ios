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

    /// `event`'i bu view ilk göründüğünde bir kez gönderir: geri dönüşte ya da sekmeye
    /// dönünce tekrar göndermez (`onAppear` her görünüşte çalışır). View yığından
    /// çıkıp yeniden açılırsa yeni bir view'dır, yine gönderir.
    func analyticsOnFirstAppear(_ event: AnalyticsEvent) -> some View {
        modifier(FirstAppearEventModifier(event: event))
    }
}

private struct AnalyticsScreenModifier: ViewModifier {
    let name: String
    @Environment(\.analytics) private var analytics

    func body(content: Content) -> some View {
        content.onAppear { analytics.log(.screenView(name)) }
    }
}

private struct FirstAppearEventModifier: ViewModifier {
    let event: AnalyticsEvent
    @Environment(\.analytics) private var analytics
    /// View'ın kimliği sürdükçe (yığında durdukça) korunur.
    @State private var didLog = false

    func body(content: Content) -> some View {
        content.onAppear {
            guard !didLog else { return }
            didLog = true
            analytics.log(event)
        }
    }
}
