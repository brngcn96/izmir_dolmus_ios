import Foundation

/// Bir noktanın yakınından geçen hat ve o noktaya uzaklığı.
public struct NearbyHat: Sendable, Equatable, Identifiable {
    public let hat: DolmusHat
    /// Hattın binilebilir en yakın noktasına düz uzaklık (m).
    public let meters: Double

    public var id: String { hat.id }
}

extension DolmusData {
    /// Noktaya `maxMeters` içinden geçen hatlar, yakından uzağa.
    ///
    /// Uzaklık resmi güzergah çizgisinin binilebilir parçalarına göredir
    /// (otoyol parçaları sayılmaz). Geometrisi olmayan hat atlanır.
    public func nearbyHats(to point: Coordinate, maxMeters: Double = 800, limit: Int = 25) -> [NearbyHat] {
        var result: [NearbyHat] = []
        for hat in hats {
            var best = Double.infinity
            for geom in geoms(for: hat.id) {
                if let hit = geom.nearestBoardable(to: point), hit.meters < best {
                    best = hit.meters
                }
            }
            if best <= maxMeters {
                result.append(NearbyHat(hat: hat, meters: best))
            }
        }
        result.sort { $0.meters < $1.meters }
        return Array(result.prefix(limit))
    }

    /// Hattın, noktaya en yakın güzergahının sırası (`geoms(for:)` içinde).
    /// Hat bir yerden açıldığında önce o noktaya yakın güzergah gösterilir.
    public func nearestGeomIndex(of hatID: String, to point: Coordinate) -> Int {
        var bestIndex = 0
        var best = Double.infinity
        for (index, geom) in geoms(for: hatID).enumerated() {
            if let hit = geom.nearestBoardable(to: point), hit.meters < best {
                best = hit.meters
                bestIndex = index
            }
        }
        return bestIndex
    }

    /// Haritaya çizilmiş hat çizgilerinden (her hattın ilk güzergahı) `point`'in
    /// `toleranceMeters` yakınından geçenler, verilen sırayla. Çizgiye dokunmayı
    /// tanımak için: üst üste binen hatların hepsi döner.
    public func hats(onLinesOf hatIDs: [String], near point: Coordinate, toleranceMeters: Double) -> [DolmusHat] {
        hatIDs.compactMap { id in
            guard let line = geoms(for: id).first?.points,
                  point.distance(toLine: line) <= toleranceMeters
            else { return nil }
            return hat(id: id)
        }
    }

    /// Görünür alanda çizilecek noktalar: zoom eşiğini geçenler; önce öncelik,
    /// sonra kutunun merkezine yakınlık; en çok `limit` tane.
    public func poisInView(_ box: GeoBox, zoom: Double, limit: Int = 160) -> [MapPoi] {
        let center = box.center
        var hits: [MapPoi] = []
        for la in PoiRules.cellIndex(box.south)...PoiRules.cellIndex(box.north) {
            for lo in PoiRules.cellIndex(box.west)...PoiRules.cellIndex(box.east) {
                guard let cell = poiGrid[la * 100_000 + lo] else { continue }
                for index in cell {
                    let poi = pois[index]
                    if zoom < poi.minZoom || !box.contains(poi.coordinate) { continue }
                    hits.append(poi)
                }
            }
        }
        func distanceSquared(_ poi: MapPoi) -> Double {
            let dy = poi.coordinate.latitude - center.latitude
            let dx = poi.coordinate.longitude - center.longitude
            return dy * dy + dx * dx
        }
        hits.sort { a, b in
            a.priority != b.priority ? a.priority > b.priority : distanceSquared(a) < distanceSquared(b)
        }
        return Array(hits.prefix(limit))
    }

    /// Verilen türlerdeki yerler; `near` verilirse ona uzaklığa göre, yoksa ada
    /// göre sıralı. Aynı ad ve aynı konum (4 ondalık) tekrarları elenir.
    public func placesInCategory(_ types: Set<String>, near: Coordinate?, limit: Int = 80) -> [PlacePoint] {
        var seen: Set<String> = []
        var hits: [(poi: MapPoi, meters: Double)] = []
        for poi in pois where types.contains(poi.type) {
            let key = "\(poi.label)|\(String(format: "%.4f", poi.coordinate.latitude))"
            guard seen.insert(key).inserted else { continue }
            hits.append((poi, near.map { $0.meters(to: poi.coordinate) } ?? 0))
        }
        if near != nil {
            hits.sort { $0.meters < $1.meters }
        } else {
            hits.sort { $0.poi.label.dartPrecedes($1.poi.label) }
        }
        return hits.prefix(limit).map { PlacePoint(label: $0.poi.label, coordinate: $0.poi.coordinate) }
    }

    /// Haritada çizilecek bütün noktaların dizini: önce önemli noktalar, sonra
    /// sözlük yerleri. Sokak adları alınmaz (altlık zaten yazıyor).
    static func buildPois(
        landmarks: [Landmark], duraklar: [PlacePoint], durakKinds: [String], durakIsDuplicate: [Bool]
    ) -> (pois: [MapPoi], grid: [Int: [Int]]) {
        var pois: [MapPoi] = []
        func add(_ label: String, _ coordinate: Coordinate, _ type: String) {
            pois.append(MapPoi(
                id: pois.count,
                label: label,
                coordinate: coordinate,
                type: type,
                minZoom: PoiRules.minZoom(for: type),
                priority: PoiRules.priority(for: type)
            ))
        }
        for landmark in landmarks {
            add(landmark.name, landmark.coordinate, landmark.kind)
        }
        for (index, (place, kind)) in zip(duraklar, durakKinds).enumerated()
        where kind != "cadde" && !durakIsDuplicate[index] {
            add(place.label, place.coordinate, kind)
        }
        var grid: [Int: [Int]] = [:]
        for poi in pois {
            grid[PoiRules.cellKey(latitude: poi.coordinate.latitude, longitude: poi.coordinate.longitude), default: []].append(poi.id)
        }
        return (pois, grid)
    }

    /// Sözlükteki her yer için: aynı adlı (ilçe eki "· X" hariç) bir önemli nokta
    /// `maxMeters` içinde mi? (Flutter'daki `sameNameNearLandmark`.)
    static func sameNameNearLandmark(_ dict: [PlacePoint], _ landmarks: [Landmark], maxMeters: Double = 50) -> [Bool] {
        // ~100 m'lik hücreler; komşu hücrelerle 50 m rahat kapsanır.
        let cell = 0.001
        func index(_ degrees: Double) -> Int { Int((degrees / cell).rounded(.down)) }
        var grid: [Int: [Int]] = [:]
        let norms = landmarks.map { trNorm($0.name.dartTrimmed()) }
        for (i, landmark) in landmarks.enumerated() {
            grid[index(landmark.coordinate.latitude) * 1_000_000 + index(landmark.coordinate.longitude), default: []].append(i)
        }
        return dict.map { place in
            let norm = trNorm((place.label.components(separatedBy: "·").first ?? "").dartTrimmed())
            if norm.isEmpty { return false }
            let la = index(place.coordinate.latitude), lo = index(place.coordinate.longitude)
            for a in -1...1 {
                for b in -1...1 {
                    for j in grid[(la + a) * 1_000_000 + lo + b] ?? []
                    where norms[j] == norm && place.coordinate.meters(to: landmarks[j].coordinate) <= maxMeters {
                        return true
                    }
                }
            }
            return false
        }
    }
}
