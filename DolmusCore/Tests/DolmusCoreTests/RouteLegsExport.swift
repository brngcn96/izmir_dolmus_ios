import Testing
@testable import DolmusCore

/// `JourneyModeTests.routeLegs`'in üreticisi: Bornova Metro → Şirinyer önerilen tarifini
/// uygulamanın planlayıcısıyla (`JourneyPlanner.build`) hesaplayıp UI testine
/// yapıştırılacak Swift dizisini basar. Varsayılan olarak kapalı; veri değişince
/// `.disabled` özelliğini geçici olarak kaldırıp `cd DolmusCore && swift test --filter
/// RouteLegsExport` ile koş, çıktıyı `routeLegs`'e yapıştır.
@Suite struct RouteLegsExport {
    @Test(.disabled("Elle koşulur: JourneyModeTests.routeLegs'i yeniden üretir"))
    func export() async throws {
        let data = try await Bundled.data.value
        let planner = await JourneyPlanner.build(from: data)
        let journeys = await planner.planTrip(
            from: Coordinate(latitude: 38.4581, longitude: 27.2125),
            to: Coordinate(latitude: 38.3953, longitude: 27.1500),
            data: data
        )
        let journey = try #require(journeys.first)
        func point(_ c: Coordinate) -> String { "(\(c.latitude), \(c.longitude))" }
        for leg in journey.legs {
            switch leg {
            case .walk(let walk):
                print("(\"walk\", [\((walk.path ?? [walk.from, walk.to]).map(point).joined(separator: ", "))]),")
            case .ride(let ride):
                print("// \(ride.hatID) \(ride.hatName)")
                print("(\"ride\", [\(ride.ridePoints.map(point).joined(separator: ", "))]),")
            }
        }
    }
}
