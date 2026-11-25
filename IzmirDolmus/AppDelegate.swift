//
//  AppDelegate.swift
//  IzmirDolmus
//
//  Created by Baran Göcen on 25.11.2026.
//

import FirebaseCore
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        if AppEnvironment.collectsAnalytics {
            FirebaseApp.configure()
        }
        return true
    }
}
