import Foundation

/// Yol tarifi motoru: yürü → dolmuşa bin → (aktar →) in → yürü (Flutter'daki
/// `JourneyPlanner`'ın portu).
///
/// Dolmuş güzergah üzerinde uygun yerde indirip bindirdiği için biniş/iniş
/// noktası, hattın binilebilir çizgisine en yakın noktadır. Aktarma, iki hattın
/// birbirine 500 m'den yakın geçtiği yerlerde mümkün sayılır. Sefer saati verisi
/// yok; süreler mesafeden tahmin.
///
/// Kurulumu (bütün güzergahların yol boyu mesafeleri ve ızgara dizini) ağırdır;
/// bir kez kurulup saklanır. Değer tipidir ve `Sendable`: ana aktör dışında
/// kurulup orada çalıştırılabilir.
public struct JourneyPlanner: Sendable {
    /// Bir hattın tek yöndeki çizgisi ve çizgi başından her noktaya yol boyu mesafe.
    struct Line: Sendable {
        let hatID: String
        let hatName: String
        let geomIndex: Int
        let yon: String
        let points: [Coordinate]
        /// Kümülatif metre; `points` ile aynı uzunlukta.
        let along: [Double]
        let boardable: [Bool]

        func isBoardable(at index: Int) -> Bool {
            index < boardable.count ? boardable[index] : true
        }
    }

    /// Bir noktanın bir çizgiye izdüşümü.
    struct Projection {
        /// Çizgiye uzaklık (m).
        let distance: Double
        /// Çizgi başından yol boyu konum (m).
        let along: Double
        /// Çizgi üzerindeki en yakın nokta.
        let point: Coordinate
    }

    struct GridHit: Sendable {
        let line: Int
        let point: Int
    }

    let lines: [Line]
    /// Hücre → o hücreden geçen çizgi noktaları.
    let grid: [Int: [GridHit]]

    /// ~300-390 m'lik ızgara hücresi (derece).
    static let cell = 0.0035

    static func cellKey(_ c: Coordinate) -> Int {
        Int((c.latitude / cell).rounded(.down)) * 1_000_000 + Int((c.longitude / cell).rounded(.down))
    }

    public init(data: DolmusData) {
        self.init(hats: data.hats, geomsFor: data.geoms(for:))
    }

    init(hats: [DolmusHat], geomsFor: (String) -> [HatGeom]) {
        var lines: [Line] = []
        var grid: [Int: [GridHit]] = [:]
        for hat in hats {
            for (geomIndex, geom) in geomsFor(hat.id).enumerated() where geom.points.count >= 2 {
                var along = [Double](repeating: 0, count: geom.points.count)
                for index in 1..<geom.points.count {
                    along[index] = along[index - 1] + geom.points[index - 1].meters(to: geom.points[index])
                }
                let lineIndex = lines.count
                lines.append(Line(
                    hatID: hat.id,
                    hatName: hat.name,
                    geomIndex: geomIndex,
                    yon: geom.yon,
                    points: geom.points,
                    along: along,
                    boardable: geom.boardable
                ))
                for (pointIndex, point) in geom.points.enumerated() {
                    grid[Self.cellKey(point), default: []].append(GridHit(line: lineIndex, point: pointIndex))
                }
            }
        }
        self.lines = lines
        self.grid = grid
    }

    // MARK: Planlama

    /// Uygulamadaki akış: planla, yürüme bacaklarını yaya ağında çöz, biniş ve
    /// inişi gerçek yürüyüşe göre kaydır, yeniden sırala, açıkça kötü rotaları
    /// ele ve "önerilen"in açıkça daha kötü olmadığını garanti et.
    ///
    /// Planlayıcının iç hesabı (aday biniş/iniş seçimi) kuş uçuşu × katsayıyla
    /// yapılır; gerçek yürüyüşler yalnızca bulunan seçeneklerde çözülür.
    ///
    /// - Parameters:
    ///   - fees: hat kimliği → güncel ücret aralığı.
    ///   - walkGraph: yaya ağı; `nil` ise yürüyüşler kuş uçuşu × katsayı.
    public func planTrip(
        from a: Coordinate,
        to b: Coordinate,
        fees: (String) -> (min: Int?, max: Int?),
        limit: Int = 5,
        walkGraph: WalkGraph? = nil
    ) -> [Journey] {
        var journeys = plan(from: a, to: b, fees: fees, limit: limit).map { journey in
            snappingToWalkPaths(journey.resolvingWalks(graph: walkGraph), graph: walkGraph)
        }
        Self.rank(&journeys)
        Self.applyDominance(&journeys)
        return journeys
    }

    /// A'dan B'ye aktarmasız ve tek aktarmalı yol tarifleri, iyiden kötüye;
    /// aynı hat kombinasyonundan tek seçenek, en çok `limit` tane.
    func plan(
        from a: Coordinate,
        to b: Coordinate,
        fees: (String) -> (min: Int?, max: Int?),
        limit: Int = 5
    ) -> [Journey] {
        // A'ya ve B'ye yürünebilir çizgiler; sırası çizgi sırası. Biniş ve iniş
        // noktaları aşağıda bütün geçişler arasından süreye göre seçilir.
        var accessOrder: [Int] = []
        var egress: Set<Int> = []
        for index in lines.indices {
            if Self.project(a, onto: lines[index]).distance <= TripConstants.maxAccessWalk {
                accessOrder.append(index)
            }
            if Self.project(b, onto: lines[index]).distance <= TripConstants.maxAccessWalk {
                egress.insert(index)
            }
        }

        var journeys: [Journey] = []

        // Aktarmasız: aynı çizgi hem A'ya hem B'ye yakın ve doğru yönde. Halka ya
        // da geri dönen çizgiler bir noktadan birden çok geçebilir; bütün geçiş
        // çiftlerinden ileri yönlü ve toplam süresi en kısa olan seçilir.
        for lineIndex in accessOrder where egress.contains(lineIndex) {
            let line = lines[lineIndex]
            let aCandidates = Self.projectAll(a, onto: line, maxDistance: TripConstants.maxAccessWalk)
            let bCandidates = Self.projectAll(b, onto: line, maxDistance: TripConstants.maxAccessWalk)
            var best: (a: Projection, b: Projection)?
            var bestCost = Double.infinity
            for pa in aCandidates {
                for pb in bCandidates where pa.along < pb.along {
                    let walkMeters = (pa.distance + pb.distance) * TripConstants.walkDetourFactor
                    let cost = walkMeters / TripConstants.walkMetersPerMinute
                        + (pb.along - pa.along) / TripConstants.rideMetersPerMinute
                    if cost < bestCost {
                        bestCost = cost
                        best = (pa, pb)
                    }
                }
            }
            if let best {
                journeys.append(direct(line, a, b, best.a, best.b, fees: fees))
            }
        }

        // Tek aktarma: L1'in binişten sonraki bir noktası L2'nin binilebilir
        // çizgisine yeterince yakınsa. Her (L1, L2) için aktarma noktası toplam
        // süreye göre seçilir (yürü + 1. sürüş + ağırlıklı aktarma yürümesi + 2.
        // sürüş + yürü). Yalnızca en yakın noktaya bakınca, aynı yoldan giden
        // hatlarda (Gaziemir-Buca ile Gaziemir-Yeni Garaj ~13 km üst üste) 0 m'lik
        // herhangi bir nokta seçiliyor, son durağa gidip geri dönen rotalar çıkıyordu.
        struct Transfer {
            let line1: Int
            let line2: Int
            let leave1: Double
            let board2: Double
            let t1: Coordinate
            let t2: Coordinate
            let distance: Double
            /// A'dan L1'e biniş ve L2'den B'ye iniş.
            let pa: Projection
            let pb: Projection
            /// Dakika.
            let cost: Double
        }
        // Baştaki/sondaki yürüme süresi (aktarmasız rotadaki modelle aynı).
        func walkMinutes(_ meters: Double) -> Double {
            meters * TripConstants.walkDetourFactor / TripConstants.walkMetersPerMinute
        }
        // Biniş/iniş adayları: hattın A'ya/B'ye yaklaştığı her yerel en yakın
        // nokta. Hat hedefin yanından geçip tur atıp geri geliyorsa (Altındağ →
        // Looffy's) erken inip biraz yürümek ancak süre kazandırıyorsa seçilir.
        var egressCandidates: [Int: [Projection]] = [:]
        var bestTransfer: [Int: Transfer] = [:]
        var transferOrder: [Int] = []
        for line1Index in accessOrder {
            let line1 = lines[line1Index]
            let aCandidates = Self.projectAll(a, onto: line1, maxDistance: TripConstants.maxAccessWalk)
            if aCandidates.isEmpty { continue }
            for index in line1.points.indices {
                if !line1.isBoardable(at: index) { continue }  // otoyolda inilmez
                // Bu noktadan önce binilebilecek en iyi aday: yürüme + buraya sürüş.
                var boardBest: Projection?
                var boardCost = Double.infinity
                for candidate in aCandidates where candidate.along < line1.along[index] {
                    let cost = walkMinutes(candidate.distance)
                        + (line1.along[index] - candidate.along) / TripConstants.rideMetersPerMinute
                    if cost < boardCost {
                        boardCost = cost
                        boardBest = candidate
                    }
                }
                guard let pa = boardBest else { continue }
                // Bu noktanın çevresindeki hücrelerden aday çıkış çizgileri (sıralı, tekrarsız).
                let baseKey = Self.cellKey(line1.points[index])
                var candidates: [Int] = []
                var seen: Set<Int> = []
                for dy in -1...1 {
                    for dx in -1...1 {
                        guard let hits = grid[baseKey + dy * 1_000_000 + dx] else { continue }
                        for hit in hits where hit.line != line1Index && egress.contains(hit.line) {
                            if seen.insert(hit.line).inserted {
                                candidates.append(hit.line)
                            }
                        }
                    }
                }
                for line2Index in candidates {
                    let line2 = lines[line2Index]
                    if line1.hatID == line2.hatID { continue }  // aynı hattın başka yönü
                    let t = Self.project(line1.points[index], onto: line2)
                    if t.distance > TripConstants.maxTransferWalk { continue }
                    // L2'de bu aktarmadan sonra inilebilecek en iyi aday.
                    let bCandidates = egressCandidates[line2Index] ?? {
                        let candidates = Self.projectAll(b, onto: line2, maxDistance: TripConstants.maxAccessWalk)
                        egressCandidates[line2Index] = candidates
                        return candidates
                    }()
                    var alightBest: Projection?
                    var alightCost = Double.infinity
                    for candidate in bCandidates where candidate.along > t.along {
                        let cost = (candidate.along - t.along) / TripConstants.rideMetersPerMinute
                            + walkMinutes(candidate.distance)
                        if cost < alightCost {
                            alightCost = cost
                            alightBest = candidate
                        }
                    }
                    guard let pb = alightBest else { continue }
                    // Aktarma yürümesi sıralamadaki gibi 2,5 kat ağır sayılır.
                    let cost = boardCost + alightCost + 2.5 * t.distance / TripConstants.walkMetersPerMinute
                    let key = line1Index * 100_000 + line2Index
                    if let current = bestTransfer[key], cost >= current.cost { continue }
                    if bestTransfer[key] == nil { transferOrder.append(key) }
                    bestTransfer[key] = Transfer(
                        line1: line1Index,
                        line2: line2Index,
                        leave1: line1.along[index],
                        board2: t.along,
                        t1: line1.points[index],
                        t2: t.point,
                        distance: t.distance,
                        pa: pa,
                        pb: pb,
                        cost: cost
                    )
                }
            }
        }
        for key in transferOrder {
            guard let transfer = bestTransfer[key] else { continue }
            journeys.append(oneTransfer(
                lines[transfer.line1], lines[transfer.line2], a, b, transfer.pa, transfer.pb,
                leave1: transfer.leave1, board2: transfer.board2, t1: transfer.t1, t2: transfer.t2,
                fees: fees
            ))
        }

        // Yürüme engelini (ör. havalimanı çiti) geçen rotalar elenir.
        journeys.removeAll { journey in
            journey.walks.contains { WalkBarriers.crosses($0.from, $0.to) }
        }
        // Kısa bacaklı aktarma: dolmuşlardan biri 300 m'den az gidiyorsa o mesafe
        // yürünür; rota hiç önerilmez.
        journeys.removeAll { journey in
            journey.transfers > 0 && journey.rides.contains { $0.meters < TripConstants.minTransferRide }
        }

        Self.rank(&journeys)

        // Aynı hat kombinasyonundan biri yeter (varyantlar ayrı seçenek olmaz);
        // sıralama önce yapıldığı için her kombinasyonun en iyisi kalır.
        var result: [Journey] = []
        var keys: Set<String> = []
        for journey in journeys where keys.insert(journey.id).inserted {
            result.append(journey)
        }
        // Baskınlık süzgeci sınırdan önce: atılanların yerine sıradakiler gelsin.
        Self.applyDominance(&result)
        return Array(result.prefix(limit))
    }

    /// İyiden kötüye: sıralama puanı, eşitse az aktarma, sonra az yürüme.
    static func rank(_ journeys: inout [Journey]) {
        journeys.sort { x, y in
            if x.sortScore != y.sortScore { return x.sortScore < y.sortScore }
            if x.transfers != y.transfers { return x.transfers < y.transfers }
            return x.walkMeters < y.walkMeters
        }
    }

    /// "Önerilen" (ilk) seçenek; süre, yürüme, aktarma ve ücretin hepsinde
    /// eşit-ya-da-daha-kötüyse onu geçen seçenek öne alınır. Ayrıca başka bir
    /// rotadan belirgin şekilde kötü olanlar atılır (aynı yere tek dolmuşla
    /// gidilebilirken üstüne ikinci dolmuş ekleyen rota gibi).
    static func applyDominance(_ journeys: inout [Journey]) {
        guard journeys.count >= 2 else { return }
        var best = 0
        for index in 1..<journeys.count {
            if dominates(journeys[index], journeys[best]) {
                best = index
            }
        }
        if best != 0 {
            journeys.insert(journeys.remove(at: best), at: 0)
        }
        let dominated = journeys.indices.filter { y in
            journeys.indices.contains { x in x != y && clearlyDominates(journeys[x], journeys[y]) }
        }
        for index in dominated.reversed() {
            journeys.remove(at: index)
        }
    }

    /// Tahminin hata payı içindeki farklar eşit sayılır: 5 dk, 100 m, 10 ₺.
    /// Yoksa 5 ₺ ucuz bir rota kalıp 5 dk yavaş ama iyi bir aktarma siliniyordu.
    static let dominanceToleranceMinutes = 5
    static let dominanceToleranceWalk = 100.0
    static let dominanceToleranceFee = 10

    /// x, y'den hiçbir ölçüde belirgin kötü değil ve en az birinde belirgin iyi.
    /// Yalnızca daha az aktarmalı bir rota eleyebilir: aynı aktarma sayısındaki
    /// seçenekler birbirini silmez, puanla sıralanır.
    static func clearlyDominates(_ x: Journey, _ y: Journey) -> Bool {
        let xFee = x.feeMax ?? (1 << 30), yFee = y.feeMax ?? (1 << 30)
        if x.transfers >= y.transfers { return false }
        let notWorse = x.estimatedMinutes <= y.estimatedMinutes + dominanceToleranceMinutes
            && x.walkMeters <= y.walkMeters + dominanceToleranceWalk
            && x.transfers <= y.transfers
            && xFee <= yFee + dominanceToleranceFee
        let better = x.estimatedMinutes + dominanceToleranceMinutes < y.estimatedMinutes
            || x.walkMeters + dominanceToleranceWalk < y.walkMeters
            || x.transfers < y.transfers
            || xFee + dominanceToleranceFee < yFee
        return notWorse && better
    }

    static func dominates(_ x: Journey, _ y: Journey) -> Bool {
        let xFee = x.feeMax ?? (1 << 30), yFee = y.feeMax ?? (1 << 30)
        // Yürümede ~30 m tolerans: ölçüm gürültüsü baskınlık sayılmasın.
        let notWorse = x.estimatedMinutes <= y.estimatedMinutes
            && x.walkMeters <= y.walkMeters + 30
            && x.transfers <= y.transfers
            && xFee <= yFee
        let better = x.estimatedMinutes < y.estimatedMinutes
            || x.walkMeters + 30 < y.walkMeters
            || x.transfers < y.transfers
            || xFee < yFee
        return notWorse && better
    }

    // MARK: İzdüşümler

    /// `p`'nin çizgiye izdüşümü, yalnızca binilebilir parçalara (iki ucu da
    /// binilebilir). Binilebilir parça yoksa uzaklık sonsuz.
    static func project(_ p: Coordinate, onto line: Line) -> Projection {
        var best = Projection(distance: .infinity, along: 0, point: line.points[0])
        for index in 0..<(line.points.count - 1) {
            guard line.isBoardable(at: index), line.isBoardable(at: index + 1) else { continue }
            let a = line.points[index], b = line.points[index + 1]
            let projection = PlanarGeometry.project(p, onto: a, b)
            if projection.distance < best.distance {
                best = Projection(
                    distance: projection.distance,
                    along: line.along[index] + projection.t * (line.along[index + 1] - line.along[index]),
                    point: Coordinate(
                        latitude: a.latitude + projection.t * (b.latitude - a.latitude),
                        longitude: a.longitude + projection.t * (b.longitude - a.longitude)
                    )
                )
            }
        }
        return best.distance == .infinity ? Projection(distance: .infinity, along: 0, point: line.points[0]) : best
    }

    /// `p`'nin çizgiye bütün geçişleri: eşiğin altına inen her ayrı bölgedeki
    /// her yerel en yakın nokta. Halka hatlarda doğru yönlü çifti bulmak için;
    /// bir bölge içinde hat noktaya yaklaşıp uzaklaşıp tekrar yaklaşabilir
    /// (Altındağ dolmuşu Looffy's'e 164 m yaklaşıp ~950 m tur atıp geri geliyor),
    /// hangisinin seçileceğine çağıran toplam süreye göre karar verir.
    static func projectAll(_ p: Coordinate, onto line: Line, maxDistance: Double) -> [Projection] {
        var result: [Projection] = []
        var region: [Projection] = []  // bölgedeki parça izdüşümleri, sırayla
        func flush() {
            for k in region.indices {
                let d = region[k].distance
                let isPrevOK = k == 0 || d <= region[k - 1].distance
                let isNextOK = k == region.count - 1 || d < region[k + 1].distance
                if isPrevOK && isNextOK {
                    result.append(region[k])
                }
            }
            region.removeAll(keepingCapacity: true)
        }
        for index in 0..<(line.points.count - 1) {
            guard line.isBoardable(at: index), line.isBoardable(at: index + 1) else {
                flush()
                continue
            }
            let a = line.points[index], b = line.points[index + 1]
            let projection = PlanarGeometry.project(p, onto: a, b)
            if projection.distance <= maxDistance {
                region.append(Projection(
                    distance: projection.distance,
                    along: line.along[index] + projection.t * (line.along[index + 1] - line.along[index]),
                    point: Coordinate(
                        latitude: a.latitude + projection.t * (b.latitude - a.latitude),
                        longitude: a.longitude + projection.t * (b.longitude - a.longitude)
                    )
                ))
            } else {
                flush()
            }
        }
        flush()
        return result
    }

    /// Çizginin iki yol boyu konumu arasındaki noktaları (biniş ve iniş dahil).
    static func slice(_ line: Line, from fromAlong: Double, to toAlong: Double, board: Coordinate, alight: Coordinate) -> [Coordinate] {
        var result = [board]
        for index in line.points.indices where line.along[index] > fromAlong && line.along[index] < toAlong {
            result.append(line.points[index])
        }
        result.append(alight)
        return result
    }

    // MARK: Seçenekler

    private func ride(
        _ line: Line, board: Coordinate, alight: Coordinate, from fromAlong: Double, to toAlong: Double,
        fees: (String) -> (min: Int?, max: Int?)
    ) -> RideLeg {
        let fee = fees(line.hatID)
        return RideLeg(
            hatID: line.hatID,
            hatName: line.hatName,
            geomIndex: line.geomIndex,
            yon: line.yon,
            board: board,
            alight: alight,
            ridePoints: Self.slice(line, from: fromAlong, to: toAlong, board: board, alight: alight),
            meters: abs(toAlong - fromAlong),
            feeMin: fee.min,
            feeMax: fee.max,
            boardAlong: fromAlong,
            alightAlong: toAlong
        )
    }

    private func direct(
        _ line: Line, _ a: Coordinate, _ b: Coordinate, _ pa: Projection, _ pb: Projection,
        fees: (String) -> (min: Int?, max: Int?)
    ) -> Journey {
        Journey(legs: [
            .walk(WalkLeg(from: a, to: pa.point, straightMeters: pa.distance, toLabel: line.hatName)),
            .ride(ride(line, board: pa.point, alight: pb.point, from: pa.along, to: pb.along, fees: fees)),
            .walk(WalkLeg(from: pb.point, to: b, straightMeters: pb.distance, toLabel: "Varış")),
        ])
    }

    private func oneTransfer(
        _ line1: Line, _ line2: Line, _ a: Coordinate, _ b: Coordinate, _ pa: Projection, _ pb: Projection,
        leave1: Double, board2: Double, t1: Coordinate, t2: Coordinate,
        fees: (String) -> (min: Int?, max: Int?)
    ) -> Journey {
        Journey(legs: [
            .walk(WalkLeg(from: a, to: pa.point, straightMeters: pa.distance, toLabel: line1.hatName)),
            .ride(ride(line1, board: pa.point, alight: t1, from: pa.along, to: leave1, fees: fees)),
            .walk(WalkLeg(from: t1, to: t2, straightMeters: t1.meters(to: t2), toLabel: line2.hatName)),
            .ride(ride(line2, board: t2, alight: pb.point, from: board2, to: pb.along, fees: fees)),
            .walk(WalkLeg(from: pb.point, to: b, straightMeters: pb.distance, toLabel: "Varış")),
        ])
    }
}

extension JourneyPlanner {
    /// Kurulum ağır (bütün güzergahların yol boyu mesafeleri): ana aktör dışında.
    @concurrent
    public static func build(from data: DolmusData) async -> JourneyPlanner {
        JourneyPlanner(data: data)
    }

    /// Planlama ana aktör dışında; ücretler `data`'daki güncel değerlerden,
    /// yürüyüşler paylaşılan yaya ağından (yüklenmesini bekler).
    @concurrent
    public func planTrip(from a: Coordinate, to b: Coordinate, data: DolmusData, limit: Int = 5) async -> [Journey] {
        let walkGraph = await WalkGraph.shared.value
        return planTrip(from: a, to: b, fees: { id in
            let hat = data.hat(id: id)
            return (hat?.feeMin, hat?.feeMax)
        }, limit: limit, walkGraph: walkGraph)
    }
}

// MARK: - Yürüyüşe göre biniş/iniş kaydırma

extension JourneyPlanner {
    /// Rota noktası hatta bu kadar yakınsa "değer" (m).
    static let snapTolerance = 15.0
    /// Biniş en fazla bu kadar geriye alınır (m).
    static let snapBack = 300.0
    /// Kaydırmadan sonra en kısa sürüş (m).
    static let snapMinRide = 100.0
    /// Bundan uzun düz parça seyrek veridir (m): İBB'nin bazı güzergâhlarında
    /// binaların üstünden geçen düz çizgiler var (M21'de 2 km'lik bir parça);
    /// oraya "değmek" dolmuşun geçmediği sokakta bindirir.
    static let maxSnapSegment = 300.0

    func line(of ride: RideLeg) -> Line? {
        lines.first { $0.hatID == ride.hatID && $0.geomIndex == ride.geomIndex }
    }

    /// `p`'nin hattın `[lo, hi]` yol boyu aralığındaki binilebilir parçalara
    /// izdüşümü; `snapTolerance` içinde değilse `nil`.
    static func touch(_ p: Coordinate, _ line: Line, lo: Double, hi: Double) -> Projection? {
        let mPerLat = 111_320.0
        let mPerLng = 111_320.0 * cos(p.latitude * Double.pi / 180)
        var best: Projection?
        for i in 0..<(line.points.count - 1) {
            if line.along[i + 1] < lo || line.along[i] > hi { continue }
            if !line.isBoardable(at: i) || !line.isBoardable(at: i + 1) { continue }
            let a = line.points[i], b = line.points[i + 1]
            let ax = (a.longitude - p.longitude) * mPerLng
            let ay = (a.latitude - p.latitude) * mPerLat
            let dx = (b.longitude - a.longitude) * mPerLng
            let dy = (b.latitude - a.latitude) * mPerLat
            let len2 = dx * dx + dy * dy
            let t = min(max(len2 == 0 ? 0.0 : -(ax * dx + ay * dy) / len2, 0), 1)
            let d = (pow(ax + t * dx, 2) + pow(ay + t * dy, 2)).squareRoot()
            if d > snapTolerance { continue }
            let along = line.along[i] + t * (line.along[i + 1] - line.along[i])
            if along < lo || along > hi { continue }
            if best == nil || d < best!.distance {
                best = Projection(
                    distance: d,
                    along: along,
                    point: Coordinate(
                        latitude: a.latitude + t * (b.latitude - a.latitude),
                        longitude: a.longitude + t * (b.longitude - a.longitude)
                    )
                )
            }
        }
        return best
    }

    /// Hattın `[lo, hi]` aralığındaki binilebilir ve kısa (≤300 m) parçalarına
    /// `snapTolerance` içindeki noktayı izdüşüren fonksiyon; yaya ağı aramasında
    /// hedef koşulu.
    static func toucher(_ line: Line, lo: Double, hi: Double) -> (Coordinate) -> Projection? {
        var segments: [Int] = []
        for i in 0..<(line.points.count - 1) {
            if line.along[i + 1] < lo || line.along[i] > hi { continue }
            if !line.isBoardable(at: i) || !line.isBoardable(at: i + 1) { continue }
            if line.along[i + 1] - line.along[i] > maxSnapSegment { continue }
            segments.append(i)
        }
        return { p in
            if segments.isEmpty { return nil }
            let mPerLat = 111_320.0
            let mPerLng = 111_320.0 * cos(p.latitude * Double.pi / 180)
            var best: Projection?
            for i in segments {
                let a = line.points[i], b = line.points[i + 1]
                let ax = (a.longitude - p.longitude) * mPerLng
                let ay = (a.latitude - p.latitude) * mPerLat
                let bx = (b.longitude - p.longitude) * mPerLng
                let by = (b.latitude - p.latitude) * mPerLat
                // Hızlı eleme: parça noktanın 350 m'lik kutusunun dışında.
                if (ax > 350 && bx > 350) || (ax < -350 && bx < -350) || (ay > 350 && by > 350) || (ay < -350 && by < -350) {
                    continue
                }
                let dx = bx - ax, dy = by - ay
                let len2 = dx * dx + dy * dy
                let t = min(max(len2 == 0 ? 0.0 : -(ax * dx + ay * dy) / len2, 0), 1)
                let d = (pow(ax + t * dx, 2) + pow(ay + t * dy, 2)).squareRoot()
                if d > snapTolerance { continue }
                let along = line.along[i] + t * (line.along[i + 1] - line.along[i])
                if along < lo || along > hi { continue }
                if best == nil || d < best!.distance {
                    best = Projection(
                        distance: d,
                        along: along,
                        point: Coordinate(
                            latitude: a.latitude + t * (b.latitude - a.latitude),
                            longitude: a.longitude + t * (b.longitude - a.longitude)
                        )
                    )
                }
            }
            return best
        }
    }

    static func pathLength(_ points: [Coordinate]) -> Double {
        var meters = 0.0
        for i in points.indices.dropFirst() {
            meters += points[i - 1].meters(to: points[i])
        }
        return meters
    }

    /// Hatta arama üst sınırı (ağırlıklı m): bugünkü yürüyüşten uzun bir sonuç
    /// kabul edilmez (eski biniş noktası uzun bir parçada kalıp hariç tutulduysa
    /// arama daha uzak bir yere bindirebiliyordu); rota yoksa kuş uçuşunun 3 katı.
    static func lineSearchMax(_ path: [Coordinate]?, _ walk: WalkLeg) -> Double {
        let base = path.map { pathLength($0) + 5 } ?? walk.straightMeters * 3
        return min(base, 2000)
    }

    /// Yeni yürüyüş eskisinden uzunsa (ağ cezaları yüzünden olabilir) reddedilir.
    static func isNotLonger(_ path: [Coordinate], than old: [Coordinate]?) -> Bool {
        guard let old else { return true }
        return pathLength(path) <= pathLength(old) + 5
    }

    func reride(_ ride: RideLeg, _ line: Line, from: Double, to: Double, board: Coordinate, alight: Coordinate) -> RideLeg {
        RideLeg(
            hatID: ride.hatID,
            hatName: ride.hatName,
            geomIndex: ride.geomIndex,
            yon: ride.yon,
            board: board,
            alight: alight,
            ridePoints: Self.slice(line, from: from, to: to, board: board, alight: alight),
            meters: abs(to - from),
            feeMin: ride.feeMin,
            feeMax: ride.feeMax,
            boardAlong: from,
            alightAlong: to
        )
    }

    /// Baştaki ve sondaki yürüyüşe göre biniş ve inişi kaydırır (Flutter'daki
    /// `snapToWalkPaths`). Biniş/iniş, noktaya kuş uçuşu en yakın hat noktası
    /// olarak seçiliyor; ama yaya rotası hatta başka yerden çıkabiliyor.
    ///
    /// Ağ varsa önce doğrudan hatta yürüyüş aranır: A'dan yayılıp hattın
    /// binilebilir bir yerine ilk varılan nokta biniş olur (inişte B'den geriye).
    /// Bulunamazsa yedek: çözülmüş yürüyüş çizgisinin hatta ilk (inişte son)
    /// değdiği yerde kırpılması. Yeni yürüyüş eskisinden uzunsa kaydırılmaz.
    /// Aktarma yürüyüşlerine dokunulmaz.
    func snappingToWalkPaths(_ journey: Journey, graph: WalkGraph?) -> Journey {
        var legs = journey.legs
        guard legs.count >= 2 else { return journey }
        let firstPath: [Coordinate]? = if case .walk(let walk) = legs[0] { walk.path } else { nil }
        let lastPath: [Coordinate]? = if case .walk(let walk) = legs[legs.count - 1] { walk.path } else { nil }
        var newFirst: [Coordinate]?
        var newLast: [Coordinate]?

        // Biniş (ağ): A'dan hatta en kısa yürüyüş.
        if let graph, case .walk(let walk) = legs[0], case .ride(let ride) = legs[1],
           let line = line(of: ride), let boardAlong = ride.boardAlong, let alightAlong = ride.alightAlong {
            let touch = Self.toucher(line, lo: boardAlong - Self.snapBack, hi: alightAlong - Self.snapMinRide)
            let found = graph.routeToAny(from: walk.from, maxCost: Self.lineSearchMax(firstPath, walk)) { touch($0) != nil }
            if let t = found == nil ? touch(walk.from) : touch(found!.node) {
                let path = found.map { $0.points + [t.point] } ?? [walk.from, t.point]
                if Self.isNotLonger(path, than: firstPath) {
                    legs[0] = .walk(Self.walk(walk, from: walk.from, to: t.point, path: path))
                    legs[1] = .ride(reride(ride, line, from: t.along, to: alightAlong, board: t.point, alight: ride.alight))
                    newFirst = path
                }
            }
        }
        // İniş (ağ): B'den geriye hatta en kısa yürüyüş. Aktarmasız rotada dolmuş
        // bacağı az önce değişmiş olabilir; güncel hali okunur.
        let n = legs.count
        if let graph, case .walk(let walk) = legs[n - 1], case .ride(let ride) = legs[n - 2],
           let line = line(of: ride), let boardAlong = ride.boardAlong, let alightAlong = ride.alightAlong {
            let touch = Self.toucher(line, lo: boardAlong + Self.snapMinRide, hi: alightAlong + Self.snapBack)
            let found = graph.routeToAny(from: walk.to, maxCost: Self.lineSearchMax(lastPath, walk)) { touch($0) != nil }
            if let t = found == nil ? touch(walk.to) : touch(found!.node) {
                let path = found.map { [t.point] + $0.points.reversed() } ?? [t.point, walk.to]
                if Self.isNotLonger(path, than: lastPath) {
                    legs[n - 1] = .walk(Self.walk(walk, from: t.point, to: walk.to, path: path))
                    legs[n - 2] = .ride(reride(ride, line, from: boardAlong, to: t.along, board: ride.board, alight: t.point))
                    newLast = path
                }
            }
        }
        // Biniş (yedek): A → biniş çizgisinin hatta ilk değdiği nokta.
        if newFirst == nil, let firstPath, firstPath.count >= 2,
           case .walk(let walk) = legs[0], case .ride(let ride) = legs[1],
           let line = line(of: ride), let boardAlong = ride.boardAlong, let alightAlong = ride.alightAlong {
            let lo = boardAlong - Self.snapBack, hi = alightAlong - Self.snapMinRide
            for k in 0..<(firstPath.count - 1) {
                guard let t = Self.touch(firstPath[k], line, lo: lo, hi: hi) else { continue }
                let path = Array(firstPath[0...k]) + [t.point]
                if Self.pathLength(path) + 1 >= Self.pathLength(firstPath) { break }  // kazanç yok
                legs[0] = .walk(Self.walk(walk, from: walk.from, to: t.point, path: path))
                legs[1] = .ride(reride(ride, line, from: t.along, to: alightAlong, board: t.point, alight: ride.alight))
                newFirst = path
                break
            }
        }
        // İniş (yedek): iniş → B çizgisinin hatta son değdiği nokta.
        if newLast == nil, let lastPath, lastPath.count >= 2,
           case .walk(let walk) = legs[n - 1], case .ride(let ride) = legs[n - 2],
           let line = line(of: ride), let boardAlong = ride.boardAlong, let alightAlong = ride.alightAlong {
            let lo = boardAlong + Self.snapMinRide, hi = alightAlong + Self.snapBack
            for k in stride(from: lastPath.count - 1, to: 0, by: -1) {
                guard let t = Self.touch(lastPath[k], line, lo: lo, hi: hi) else { continue }
                let path = [t.point] + lastPath[k...]
                if Self.pathLength(path) + 1 >= Self.pathLength(lastPath) { break }
                legs[n - 1] = .walk(Self.walk(walk, from: t.point, to: walk.to, path: path))
                legs[n - 2] = .ride(reride(ride, line, from: boardAlong, to: t.along, board: ride.board, alight: t.point))
                newLast = path
                break
            }
        }
        if newFirst == nil && newLast == nil { return journey }
        return Journey(legs: legs)
    }

    /// Kaydırılmış uç noktalarıyla yeni yürüme bacağı; uzunluk yeni çizginin uzunluğu.
    private static func walk(_ walk: WalkLeg, from: Coordinate, to: Coordinate, path: [Coordinate]) -> WalkLeg {
        var leg = WalkLeg(from: from, to: to, straightMeters: from.meters(to: to), toLabel: walk.toLabel)
        leg.pathMeters = pathLength(path)
        leg.path = path
        return leg
    }
}
