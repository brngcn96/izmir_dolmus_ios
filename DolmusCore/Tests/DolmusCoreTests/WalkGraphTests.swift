import Foundation
import Testing
@testable import DolmusCore

/// Yaya ağı: Flutter'daki `test/walk_graph_test.dart`'ın karşılıkları ve paketteki
/// gerçek ağın açılması.
@Suite struct WalkGraphTests {
    /// `tools/build_walk_graph.py` biçiminde küçük bir ağ (sıkıştırılmamış).
    private func build(
        _ nodes: [Coordinate],
        _ edges: [(u: UInt32, v: UInt32, meters: Double, cost: Double, geom: [Coordinate])]
    ) throws -> WalkGraph {
        var bytes = Array("WLK1".utf8)
        func u32(_ x: UInt32) { withUnsafeBytes(of: x.littleEndian) { bytes += $0 } }
        func i32(_ x: Int32) { withUnsafeBytes(of: x.littleEndian) { bytes += $0 } }
        func point(_ c: Coordinate) {
            i32(Int32((c.latitude * 1e6).rounded()))
            i32(Int32((c.longitude * 1e6).rounded()))
        }
        u32(UInt32(nodes.count))
        u32(UInt32(edges.count))
        u32(UInt32(edges.reduce(0) { $0 + $1.geom.count }))
        nodes.forEach(point)
        var geomStart: UInt32 = 0
        for edge in edges {
            u32(edge.u)
            u32(edge.v)
            u32(UInt32((edge.meters * 10).rounded()))
            bytes.append(UInt8((edge.cost * 10).rounded()))
            u32(geomStart)
            withUnsafeBytes(of: UInt16(edge.geom.count).littleEndian) { bytes += $0 }
            geomStart += UInt32(edge.geom.count)
        }
        edges.flatMap(\.geom).forEach(point)
        return try WalkGraph(raw: Data(bytes))
    }

    // Kare blok: A (sol alt), B (sağ alt), C (sağ üst), D (sol üst); kenarlar ~87/111 m.
    let a = Coordinate(latitude: 38.4000, longitude: 27.1000)
    let b = Coordinate(latitude: 38.4000, longitude: 27.1010)
    let c = Coordinate(latitude: 38.4010, longitude: 27.1010)
    let d = Coordinate(latitude: 38.4010, longitude: 27.1000)

    @Test("Blok içinden değil, sokaklardan yürür")
    func walksAroundTheBlock() throws {
        let graph = try build([a, b, c, d], [
            (0, 1, a.meters(to: b), 1, []),
            (1, 2, b.meters(to: c), 1, []),
            (2, 3, c.meters(to: d), 1, []),
            (3, 0, d.meters(to: a), 1, []),
        ])
        let route = try #require(graph.route(
            from: .init(latitude: 38.40001, longitude: 27.10002),
            to: .init(latitude: 38.40099, longitude: 27.10098)
        ))
        #expect(route.meters > a.meters(to: c) * 1.3)  // köşeden döner
        #expect(route.meters < a.meters(to: b) + b.meters(to: c) + 20)
        #expect(route.points.contains { $0 == b || $0 == d })
    }

    @Test("Çok cezalı arter yerine uzun ara sokak seçilir")
    func avoidsPenalizedArtery() throws {
        let graph = try build([a, b, c, d], [
            (0, 1, a.meters(to: b), 4, []),
            (1, 2, b.meters(to: c), 1, []),
            (2, 3, c.meters(to: d), 1, []),
            (3, 0, d.meters(to: a), 1, []),
        ])
        let route = try #require(graph.route(
            from: .init(latitude: 38.40000, longitude: 27.10001),
            to: .init(latitude: 38.40000, longitude: 27.10099)
        ))
        #expect(route.meters > 250)  // dolaştı
    }

    @Test("Ara noktalı kenarın geometrisi korunur; aynı kenarda kısa yol")
    func keepsEdgeGeometry() throws {
        let mid = Coordinate(latitude: 38.4005, longitude: 27.1005)
        let graph = try build([a, c], [(0, 1, a.meters(to: mid) + mid.meters(to: c), 1, [mid])])
        let short = try #require(graph.route(
            from: .init(latitude: 38.40001, longitude: 27.10001),
            to: .init(latitude: 38.40049, longitude: 27.10049)
        ))
        #expect(short.meters < a.meters(to: mid) + 10)
        let full = try #require(graph.route(
            from: .init(latitude: 38.40001, longitude: 27.10001),
            to: .init(latitude: 38.40099, longitude: 27.10099)
        ))
        #expect(full.points.contains { abs($0.latitude - mid.latitude) < 1e-6 })
    }

    @Test("Ağdan uzak nokta: rota yok (düz çizgiye düşülür)")
    func farPointHasNoRoute() throws {
        let graph = try build([a, b], [(0, 1, a.meters(to: b), 1, [])])
        #expect(graph.route(from: .init(latitude: 38.5, longitude: 27.3), to: .init(latitude: 38.40001, longitude: 27.1001)) == nil)
        let fallback = WalkGraph.footRoute(from: .init(latitude: 38.5, longitude: 27.3), to: a, graph: graph)
        #expect(fallback.points.count == 2)
    }

    @Test("Hatta en kısa yürüyüş: ilk hedef düğümde durur, yol üstündeyse köşeye yürütmez")
    func routeToAny() throws {
        let graph = try build([a, b, c, d], [
            (0, 1, a.meters(to: b), 1, []),
            (1, 2, b.meters(to: c), 1, []),
            (2, 3, c.meters(to: d), 1, []),
            (3, 0, d.meters(to: a), 1, []),
        ])
        let start = Coordinate(latitude: 38.40001, longitude: 27.10002)
        let found = try #require(graph.routeToAny(from: start) { $0 == c })
        #expect(found.node == c)
        #expect(found.points.first == start)
        #expect(found.points.last == c)
        // Hedef, izdüşüm noktasının kendisiyse: [a, izdüşüm].
        let onRoad = try #require(graph.routeToAny(from: start) { _ in true })
        #expect(onRoad.points.count == 2)
        #expect(graph.routeToAny(from: start, maxCost: 50) { $0 == c } == nil)
    }

    @Test("Paketteki ağ açılıyor ve İzmir'de sokaktan yürütüyor")
    func bundledGraph() async throws {
        let graph = try #require(await WalkGraph.loadBundled())
        // Bornova Metro çevresinde iki nokta (~400 m).
        let route = try #require(graph.route(
            from: .init(latitude: 38.4581, longitude: 27.2125),
            to: .init(latitude: 38.4560, longitude: 27.2160)
        ))
        #expect(route.points.count > 2)
        #expect(route.meters > 300 && route.meters < 1200)
    }
}
