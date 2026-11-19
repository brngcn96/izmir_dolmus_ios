import Compression
import Foundation

/// Cihaz içi yaya ağı (OSM sokak, kaldırım, patika) ve en kısa yürüme yolu
/// (Flutter'daki `WalkGraph`'ın portu; sonuçlar altın dosya testleriyle eşit).
///
/// Veri: `walk_graph.bin`, Flutter repo'sundaki `tools/build_walk_graph.py`
/// üretir. Yalnızca dolmuş hatlarının ~1-2 km çevresi var; dışında `route`
/// `nil` döner ve çağıran düz çizgiye düşer. Ağ yönsüzdür (yaya tek yön
/// kuralına bağlı değil). Kenar maliyeti uzunluk × ceza (ana arter biraz
/// cezalı); dönen mesafe gerçek uzunluktur.
///
/// Biçim (gzip'li, little-endian): `"WLK1"`, `u32` düğüm, kenar ve ara nokta
/// sayıları; düğümler `(i32 lat×1e6, i32 lng×1e6)`; kenarlar 19 bayt
/// `(u32 u, u32 v, u32 uzunluk dm, u8 ceza×10, u32 ara nokta başı, u16 ara nokta sayısı)`;
/// ara noktalar düğümler gibi.
///
/// Değişmez; yüklendikten sonra her yerden aynı anda kullanılabilir.
public final class WalkGraph: Sendable {
    private let nodeLat: [Int32]
    private let nodeLng: [Int32]
    private let edgeU: [UInt32]
    private let edgeV: [UInt32]
    /// Desimetre.
    private let edgeLength: [UInt32]
    /// Ceza × 10.
    private let edgeCost: [UInt8]
    private let edgeGeomStart: [UInt32]
    private let edgeGeomCount: [UInt16]
    /// Ara noktalar (lat, lng × 1e6) art arda.
    private let geom: [Int32]
    /// CSR komşuluk: `adjacencyEdge[adjacencyStart[v]..<adjacencyStart[v + 1]]`.
    private let adjacencyStart: [UInt32]
    private let adjacencyEdge: [UInt32]
    /// Hücre → o hücreden geçen kenarlar.
    private let grid: [Int: [UInt32]]

    /// ~200 m'lik ızgara (derece).
    private static let cell = 0.002
    private static let metersPerDegreeLatitude = 111_320.0

    private static func key(_ i: Int, _ j: Int) -> Int { i * 1_000_003 + j }
    private static func cellIndex(_ degrees: Double) -> Int { Int((degrees / cell).rounded(.down)) }

    // MARK: Yükleme

    public enum ParseError: Error {
        case gzip
        case format
    }

    /// Uygulama boyunca tek ağ: ilk erişimde arka planda yüklenir, yüklenemezse
    /// `nil` (yürüyüşler düz çizgiye düşer). Açılışta erişilirse ilk yol
    /// tarifinde bekleme olmaz.
    public static let shared: Task<WalkGraph?, Never> = Task { await loadBundled() }

    /// Paketteki ağ; dosya yoksa ya da bozuksa `nil`.
    @concurrent
    public static func loadBundled() async -> WalkGraph? {
        guard let url = Bundle.module.url(forResource: "walk_graph", withExtension: "bin"),
              let data = try? Data(contentsOf: url)
        else { return nil }
        return try? WalkGraph(gzipped: data)
    }

    /// gzip'li ikili veriden ağ (testler küçük ağlarla da kurar).
    public convenience init(gzipped data: Data) throws {
        try self.init(raw: Self.gunzip(data))
    }

    init(raw: Data) throws {
        let bytes = [UInt8](raw)
        guard bytes.count >= 16, bytes[0..<4].elementsEqual(Array("WLK1".utf8)) else { throw ParseError.format }
        func u32(_ o: Int) -> UInt32 {
            UInt32(bytes[o]) | UInt32(bytes[o + 1]) << 8 | UInt32(bytes[o + 2]) << 16 | UInt32(bytes[o + 3]) << 24
        }
        func i32(_ o: Int) -> Int32 { Int32(bitPattern: u32(o)) }
        let nodeCount = Int(u32(4)), edgeCount = Int(u32(8)), geomCount = Int(u32(12))
        guard bytes.count >= 16 + nodeCount * 8 + edgeCount * 19 + geomCount * 8 else { throw ParseError.format }
        var o = 16
        var nodeLat = [Int32](repeating: 0, count: nodeCount)
        var nodeLng = [Int32](repeating: 0, count: nodeCount)
        for i in 0..<nodeCount {
            nodeLat[i] = i32(o)
            nodeLng[i] = i32(o + 4)
            o += 8
        }
        var edgeU = [UInt32](repeating: 0, count: edgeCount)
        var edgeV = [UInt32](repeating: 0, count: edgeCount)
        var edgeLength = [UInt32](repeating: 0, count: edgeCount)
        var edgeCost = [UInt8](repeating: 0, count: edgeCount)
        var edgeGeomStart = [UInt32](repeating: 0, count: edgeCount)
        var edgeGeomCount = [UInt16](repeating: 0, count: edgeCount)
        for i in 0..<edgeCount {
            edgeU[i] = u32(o)
            edgeV[i] = u32(o + 4)
            edgeLength[i] = u32(o + 8)
            edgeCost[i] = bytes[o + 12]
            edgeGeomStart[i] = u32(o + 13)
            edgeGeomCount[i] = UInt16(bytes[o + 17]) | UInt16(bytes[o + 18]) << 8
            o += 19
        }
        var geom = [Int32](repeating: 0, count: geomCount * 2)
        for i in 0..<(geomCount * 2) {
            geom[i] = i32(o)
            o += 4
        }
        for e in 0..<edgeCount {
            guard Int(edgeU[e]) < nodeCount, Int(edgeV[e]) < nodeCount,
                  Int(edgeGeomStart[e]) + Int(edgeGeomCount[e]) <= geomCount
            else { throw ParseError.format }
        }

        // CSR komşuluk (yönsüz).
        var degree = [UInt32](repeating: 0, count: nodeCount + 1)
        for e in 0..<edgeCount {
            degree[Int(edgeU[e]) + 1] += 1
            degree[Int(edgeV[e]) + 1] += 1
        }
        for i in 0..<nodeCount {
            degree[i + 1] += degree[i]
        }
        var fill = degree
        var adjacency = [UInt32](repeating: 0, count: edgeCount * 2)
        for e in 0..<edgeCount {
            adjacency[Int(fill[Int(edgeU[e])])] = UInt32(e)
            fill[Int(edgeU[e])] += 1
            adjacency[Int(fill[Int(edgeV[e])])] = UInt32(e)
            fill[Int(edgeV[e])] += 1
        }

        // Izgara: kenarın her noktasının hücresine (uzun parçalarda aradakilere de).
        var grid: [Int: [UInt32]] = [:]
        func addCell(_ lat: Double, _ lng: Double, _ e: UInt32) {
            let k = Self.key(Self.cellIndex(lat), Self.cellIndex(lng))
            if grid[k]?.last != e {
                grid[k, default: []].append(e)
            }
        }
        for e in 0..<edgeCount {
            var points: [(Double, Double)] = [(Double(nodeLat[Int(edgeU[e])]) / 1e6, Double(nodeLng[Int(edgeU[e])]) / 1e6)]
            let start = Int(edgeGeomStart[e])
            for g in 0..<Int(edgeGeomCount[e]) {
                points.append((Double(geom[(start + g) * 2]) / 1e6, Double(geom[(start + g) * 2 + 1]) / 1e6))
            }
            points.append((Double(nodeLat[Int(edgeV[e])]) / 1e6, Double(nodeLng[Int(edgeV[e])]) / 1e6))
            for s in 0..<(points.count - 1) {
                let a = points[s], b = points[s + 1]
                let steps = max(1, Int((max(abs(b.0 - a.0), abs(b.1 - a.1)) / Self.cell).rounded(.up))) * 2
                for k in 0...steps {
                    addCell(
                        a.0 + (b.0 - a.0) * Double(k) / Double(steps),
                        a.1 + (b.1 - a.1) * Double(k) / Double(steps),
                        UInt32(e)
                    )
                }
            }
        }

        self.nodeLat = nodeLat
        self.nodeLng = nodeLng
        self.edgeU = edgeU
        self.edgeV = edgeV
        self.edgeLength = edgeLength
        self.edgeCost = edgeCost
        self.edgeGeomStart = edgeGeomStart
        self.edgeGeomCount = edgeGeomCount
        self.geom = geom
        self.adjacencyStart = degree
        self.adjacencyEdge = adjacency
        self.grid = grid
    }

    /// gzip (RFC 1952): başlığı atlar, DEFLATE gövdesini açar; açılmış boyut
    /// dosyanın son 4 baytında.
    static func gunzip(_ data: Data) throws -> Data {
        let bytes = [UInt8](data)
        guard bytes.count >= 18, bytes[0] == 0x1F, bytes[1] == 0x8B, bytes[2] == 8 else { throw ParseError.gzip }
        let flags = bytes[3]
        var o = 10
        if flags & 0x04 != 0 {  // FEXTRA
            guard o + 2 <= bytes.count else { throw ParseError.gzip }
            o += 2 + (Int(bytes[o]) | Int(bytes[o + 1]) << 8)
        }
        for flag in [UInt8(0x08), 0x10] where flags & flag != 0 {  // FNAME, FCOMMENT: sıfırla biter
            while o < bytes.count, bytes[o] != 0 { o += 1 }
            o += 1
        }
        if flags & 0x02 != 0 { o += 2 }  // FHCRC
        let n = bytes.count
        let size = Int(bytes[n - 4]) | Int(bytes[n - 3]) << 8 | Int(bytes[n - 2]) << 16 | Int(bytes[n - 1]) << 24
        guard o < n - 8, size > 0 else { throw ParseError.gzip }
        var output = [UInt8](repeating: 0, count: size)
        let written = bytes.withUnsafeBufferPointer { source in
            output.withUnsafeMutableBufferPointer { destination in
                compression_decode_buffer(
                    destination.baseAddress!, size,
                    source.baseAddress! + o, n - 8 - o,
                    nil, COMPRESSION_ZLIB
                )
            }
        }
        guard written == size else { throw ParseError.gzip }
        return Data(output)
    }

    // MARK: Geometri yardımcıları (yerel düzlem, metre)

    private func position(_ v: Int) -> Coordinate {
        Coordinate(latitude: Double(nodeLat[v]) / 1e6, longitude: Double(nodeLng[v]) / 1e6)
    }

    /// Kenarın noktaları (u → ara noktalar → v).
    private func edgePoints(_ e: Int) -> [Coordinate] {
        var points = [position(Int(edgeU[e]))]
        let start = Int(edgeGeomStart[e])
        for g in 0..<Int(edgeGeomCount[e]) {
            points.append(Coordinate(
                latitude: Double(geom[(start + g) * 2]) / 1e6,
                longitude: Double(geom[(start + g) * 2 + 1]) / 1e6
            ))
        }
        points.append(position(Int(edgeV[e])))
        return points
    }

    private func penalty(_ e: Int) -> Double { Double(edgeCost[e]) / 10.0 }
    private func length(_ e: Int) -> Double { Double(edgeLength[e]) / 10.0 }
    private func other(_ e: Int, _ v: Int) -> Int { Int(edgeU[e]) == v ? Int(edgeV[e]) : Int(edgeU[e]) }

    private static func distance(_ a: Coordinate, _ b: Coordinate) -> Double {
        let mLng = metersPerDegreeLatitude * cos(a.latitude * Double.pi / 180)
        let dy = (a.latitude - b.latitude) * metersPerDegreeLatitude
        let dx = (a.longitude - b.longitude) * mLng
        return (dx * dx + dy * dy).squareRoot()
    }

    /// Bir noktanın ağa izdüşümü.
    struct Snap {
        let edge: Int
        /// Kenar içindeki parça (`points[seg]` → `points[seg + 1]`).
        let seg: Int
        let point: Coordinate
        /// u'dan uzaklık (m), kayıtlı uzunluğa oranlanmış.
        var along: Double
        /// Noktaya uzaklık (m).
        let distance: Double
    }

    /// `p`'ye en yakın kenar noktası; `maxDistance` içinde yoksa `nil`.
    func snap(_ p: Coordinate, maxDistance: Double) -> Snap? {
        let mLat = Self.metersPerDegreeLatitude
        let ci = Self.cellIndex(p.latitude), cj = Self.cellIndex(p.longitude)
        let r = Int((maxDistance / (Self.cell * mLat * 0.78)).rounded(.up))
        let mLng = mLat * cos(p.latitude * Double.pi / 180)
        var best: Snap?
        var seen: Set<UInt32> = []
        for di in -r...r {
            for dj in -r...r {
                guard let list = grid[Self.key(ci + di, cj + dj)] else { continue }
                for edge in list where seen.insert(edge).inserted {
                    let e = Int(edge)
                    let points = edgePoints(e)
                    var acc = 0.0
                    for s in 0..<(points.count - 1) {
                        let a = points[s], b = points[s + 1]
                        let ax = (a.longitude - p.longitude) * mLng, ay = (a.latitude - p.latitude) * mLat
                        let bx = (b.longitude - p.longitude) * mLng, by = (b.latitude - p.latitude) * mLat
                        let dx = bx - ax, dy = by - ay
                        let l2 = dx * dx + dy * dy
                        var t = l2 == 0 ? 0.0 : -(ax * dx + ay * dy) / l2
                        t = min(max(t, 0), 1)
                        let cx = ax + t * dx, cy = ay + t * dy
                        let d = (cx * cx + cy * cy).squareRoot()
                        let segLength = l2.squareRoot()
                        if d <= maxDistance, best == nil || d < best!.distance {
                            best = Snap(
                                edge: e,
                                seg: s,
                                point: Coordinate(
                                    latitude: a.latitude + t * (b.latitude - a.latitude),
                                    longitude: a.longitude + t * (b.longitude - a.longitude)
                                ),
                                along: acc + t * segLength,
                                distance: d
                            )
                        }
                        acc += segLength
                    }
                }
            }
        }
        guard var best else { return nil }
        // Geometri sadeleştirilmiş olabilir: u'dan uzaklık kayıtlı uzunluğa oranlanır.
        let points = edgePoints(best.edge)
        var geomLength = 0.0
        for s in 0..<(points.count - 1) {
            geomLength += Self.distance(points[s], points[s + 1])
        }
        if geomLength > 0 {
            best.along = best.along * length(best.edge) / geomLength
        }
        return best
    }

    // MARK: En kısa yürüme yolu (A*)

    /// `a` → `b` yaya yolu: geometri ve gerçek uzunluk (m). Ağ kapsamı dışı, yola
    /// çok uzak ya da bağlantı yoksa `nil`.
    public func route(
        from a: Coordinate, to b: Coordinate, maxSnap: Double = 250, maxSettled: Int = 250_000
    ) -> (points: [Coordinate], meters: Double)? {
        guard let sa = snap(a, maxDistance: maxSnap), let sb = snap(b, maxDistance: maxSnap) else { return nil }
        let n = nodeLat.count
        var g = [Double](repeating: .infinity, count: n)
        var prevEdge = [Int32](repeating: -1, count: n)
        var done = [Bool](repeating: false, count: n)
        var settled = 0
        var heap = MinHeap()
        let mLat = Self.metersPerDegreeLatitude
        let mLng = mLat * cos(b.latitude * Double.pi / 180)
        func h(_ v: Int) -> Double {
            let dy = (Double(nodeLat[v]) / 1e6 - b.latitude) * mLat
            let dx = (Double(nodeLng[v]) / 1e6 - b.longitude) * mLng
            return (dx * dx + dy * dy).squareRoot()
        }

        // Kaynaklar: başlangıç kenarının iki ucu.
        let ea = sa.edge
        func seed(_ v: Int, _ c: Double) {
            if c < g[v] {
                g[v] = c
                heap.push(v, c + h(v))
            }
        }
        seed(Int(edgeU[ea]), sa.along * penalty(ea))
        seed(Int(edgeV[ea]), (length(ea) - sa.along) * penalty(ea))

        // Hedef: bitiş kenarının iki ucu ve uç maliyetleri.
        let eb = sb.edge
        let targetU = Int(edgeU[eb]), targetV = Int(edgeV[eb])
        let extraU = sb.along * penalty(eb), extraV = (length(eb) - sb.along) * penalty(eb)

        var best = Double.infinity
        var bestEnd = -2  // -1: aynı kenar üzerinde doğrudan
        if ea == eb {
            best = abs(sa.along - sb.along) * penalty(ea)
            bestEnd = -1
        }
        while let (v, f) = heap.pop() {
            if f >= best { break }
            if done[v] { continue }
            done[v] = true
            settled += 1
            if settled > maxSettled { break }
            if v == targetU, g[v] + extraU < best {
                best = g[v] + extraU
                bestEnd = v
            }
            if v == targetV, g[v] + extraV < best {
                best = g[v] + extraV
                bestEnd = v
            }
            for k in Int(adjacencyStart[v])..<Int(adjacencyStart[v + 1]) {
                let e = Int(adjacencyEdge[k])
                let w = other(e, v)
                if done[w] { continue }
                let c = g[v] + length(e) * penalty(e)
                if c < g[w] {
                    g[w] = c
                    prevEdge[w] = Int32(e)
                    heap.push(w, c + h(w))
                }
            }
        }
        if bestEnd == -2 { return nil }

        // Geometri.
        let pointsA = edgePoints(ea), pointsB = edgePoints(eb)
        var out = [a, sa.point]
        var meters = Self.distance(a, sa.point)
        if bestEnd == -1 {
            // Aynı kenar: iki izdüşüm arasındaki parça.
            let forward = sa.along <= sb.along
            let lo = forward ? sa : sb, hi = forward ? sb : sa
            if lo.seg < hi.seg {
                let middle = pointsA[(lo.seg + 1)..<(hi.seg + 1)]
                out += forward ? Array(middle) : middle.reversed()
            }
            meters += abs(sa.along - sb.along)
        } else {
            // Düğüm zinciri: bestEnd'den kaynağa geri yürü.
            var chain: [Int] = []  // kenarlar, sondan başa
            var v = bestEnd
            while prevEdge[v] != -1 {
                let e = Int(prevEdge[v])
                chain.append(e)
                v = other(e, v)
            }
            let startNode = v
            // Başlangıç kenarında izdüşümden startNode'a.
            if startNode == Int(edgeU[ea]) {
                out += pointsA[1..<(sa.seg + 1)].reversed()
                out.append(pointsA[0])
                meters += sa.along
            } else {
                out += pointsA[(sa.seg + 1)...]
                meters += length(ea) - sa.along
            }
            var current = startNode
            for e in chain.reversed() {
                let points = edgePoints(e)
                if Int(edgeU[e]) == current {
                    out += points.dropFirst()
                    current = Int(edgeV[e])
                } else {
                    out += points.reversed().dropFirst()
                    current = Int(edgeU[e])
                }
                meters += length(e)
            }
            // Bitiş kenarında bestEnd'den izdüşüme.
            if bestEnd == targetU {
                out += pointsB[1..<(sb.seg + 1)]
                meters += sb.along
            } else {
                out += pointsB[(sb.seg + 1)..<(pointsB.count - 1)].reversed()
                meters += length(eb) - sb.along
            }
        }
        out.append(sb.point)
        out.append(b)
        meters += Self.distance(sb.point, b)
        return (out, meters)
    }

    // MARK: Hatta en kısa yürüyüş (çok hedefli Dijkstra)

    /// `a`'dan yürüyerek ulaşılan, `isTarget`'ı sağlayan en yakın düğüme yaya
    /// yolu: geometri (`a` → düğüm) ve düğümün konumu. `maxCost` (ağırlıklı
    /// metre) içinde hedef yoksa `nil`. "Dolmuş hattına en kısa yürüyüşle
    /// nerede binerim" sorusu için.
    public func routeToAny(
        from a: Coordinate,
        maxSnap: Double = 250,
        maxCost: Double = 1500,
        isTarget: (Coordinate) -> Bool
    ) -> (points: [Coordinate], node: Coordinate)? {
        guard let sa = snap(a, maxDistance: maxSnap) else { return nil }
        // Nokta zaten hattın üstündeki yolda (ör. cadde ortası): köşeye yürütme.
        if isTarget(sa.point) { return ([a, sa.point], sa.point) }
        var g: [Int: Double] = [:]
        var prevEdge: [Int: Int] = [:]
        var done: Set<Int> = []
        var heap = MinHeap()
        let ea = sa.edge
        func seed(_ v: Int, _ c: Double) {
            if c < g[v, default: .infinity] {
                g[v] = c
                heap.push(v, c)
            }
        }
        seed(Int(edgeU[ea]), sa.along * penalty(ea))
        seed(Int(edgeV[ea]), (length(ea) - sa.along) * penalty(ea))
        var found = -1
        while let (v, c) = heap.pop() {
            if c > maxCost { break }
            if !done.insert(v).inserted { continue }
            if isTarget(position(v)) {
                found = v
                break
            }
            for k in Int(adjacencyStart[v])..<Int(adjacencyStart[v + 1]) {
                let e = Int(adjacencyEdge[k])
                let w = other(e, v)
                if done.contains(w) { continue }
                let nc = c + length(e) * penalty(e)
                if nc < g[w, default: .infinity] {
                    g[w] = nc
                    prevEdge[w] = e
                    heap.push(w, nc)
                }
            }
        }
        if found < 0 { return nil }
        var chain: [Int] = []
        var v = found
        while let e = prevEdge[v] {
            chain.append(e)
            v = other(e, v)
        }
        let startNode = v
        let pointsA = edgePoints(ea)
        var out = [a, sa.point]
        if startNode == Int(edgeU[ea]) {
            out += pointsA[1..<(sa.seg + 1)].reversed()
            out.append(pointsA[0])
        } else {
            out += pointsA[(sa.seg + 1)...]
        }
        var current = startNode
        for e in chain.reversed() {
            let points = edgePoints(e)
            if Int(edgeU[e]) == current {
                out += points.dropFirst()
                current = Int(edgeV[e])
            } else {
                out += points.reversed().dropFirst()
                current = Int(edgeU[e])
            }
        }
        return (out, position(found))
    }
}

/// İkili yığın (düğüm, öncelik). Eşit önceliklerde Flutter'dakiyle aynı sırayı
/// versin diye aynı algoritma.
private struct MinHeap {
    private var nodes: [Int] = []
    private var priorities: [Double] = []

    mutating func push(_ v: Int, _ p: Double) {
        nodes.append(v)
        priorities.append(p)
        var i = nodes.count - 1
        while i > 0 {
            let parent = (i - 1) >> 1
            if priorities[parent] <= priorities[i] { break }
            swapAt(i, parent)
            i = parent
        }
    }

    mutating func pop() -> (Int, Double)? {
        guard let rv = nodes.first, let rp = priorities.first else { return nil }
        let lv = nodes.removeLast(), lp = priorities.removeLast()
        if !nodes.isEmpty {
            nodes[0] = lv
            priorities[0] = lp
            var i = 0
            let n = nodes.count
            while true {
                let l = i * 2 + 1, r = l + 1
                var m = i
                if l < n, priorities[l] < priorities[m] { m = l }
                if r < n, priorities[r] < priorities[m] { m = r }
                if m == i { break }
                swapAt(i, m)
                i = m
            }
        }
        return (rv, rp)
    }

    private mutating func swapAt(_ a: Int, _ b: Int) {
        nodes.swapAt(a, b)
        priorities.swapAt(a, b)
    }
}
