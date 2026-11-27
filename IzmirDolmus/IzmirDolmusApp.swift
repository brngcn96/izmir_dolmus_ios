import SwiftUI

@main
struct IzmirDolmusApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store = DataStore()
    @State private var router = Router()
    @State private var user = UserStore()
    @State private var fares = FareStore()
    @State private var events = EventsStore()
    @State private var feedback = FeedbackStore()
    @State private var journeySession = JourneySession()
    @State private var review = ReviewStore()
    @State private var ads = AdsController()
    @State private var updates = UpdateChecker()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(router)
                .environment(user)
                .environment(fares)
                .environment(events)
                .environment(feedback)
                .environment(journeySession)
                .environment(review)
                .environment(ads)
                .environment(updates)
                .environment(\.analytics, AppEnvironment.analytics)
        }
    }
}
