//
//  UpdateRequiredView.swift
//  IzmirDolmus
//
//  Created by Baran Göcen on 27.11.2026.
//

import SwiftUI

/// Zorunlu güncelleme ekranı: kapatılamaz, uygulamanın App Store sayfasını açar.
struct UpdateRequiredView: View {
    /// App Store Connect › App Information › Apple ID.
    static let appStoreURL = URL(string: "https://apps.apple.com/tr/app/id6830207329")!

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "arrow.down.app.fill")
                .font(.system(size: 64))
                .foregroundStyle(.accent)
                .accessibilityHidden(true)
            Text("Yeni bir sürüm gerekli")
                .font(.figtree(.title2, weight: .bold))
                .multilineTextAlignment(.center)
            Text("Bu sürüm artık desteklenmiyor. Devam etmek için İzmir Dolmuş'u App Store'dan güncelle.")
                .font(.figtree(.body))
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
            Button("App Store'da güncelle") {
                openURL(Self.appStoreURL)
            }
            .buttonStyle(.primary)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.canvas)
    }
}

#Preview {
    UpdateRequiredView()
}
