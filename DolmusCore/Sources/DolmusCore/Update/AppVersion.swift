import Foundation

/// Uygulama sürümü ("1.0.2"): noktayla ayrılmış sayılar. Eksik kısımlar 0 sayılır
/// ("1.1" ile "1.1.0" aynı), karşılaştırma sayısaldır ("1.0.10" > "1.0.9").
public struct AppVersion: Comparable, Sendable, CustomStringConvertible {
    public let components: [Int]

    /// Boşsa ya da sayı olmayan bir parça varsa `nil`.
    public init?(_ text: String) {
        let parts = text.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ".", omittingEmptySubsequences: false)
        let numbers = parts.compactMap { Int($0) }
        guard !parts.isEmpty, numbers.count == parts.count, numbers.allSatisfy({ $0 >= 0 }) else { return nil }
        components = numbers
    }

    public var description: String {
        components.map(String.init).joined(separator: ".")
    }

    public static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        let count = max(lhs.components.count, rhs.components.count)
        for index in 0..<count {
            let left = index < lhs.components.count ? lhs.components[index] : 0
            let right = index < rhs.components.count ? rhs.components[index] : 0
            if left != right { return left < right }
        }
        return false
    }

    public static func == (lhs: AppVersion, rhs: AppVersion) -> Bool {
        !(lhs < rhs) && !(rhs < lhs)
    }
}

/// Zorunlu güncellemenin kuralı.
public enum UpdateRequirement {
    /// Çalışan sürüm en düşük geçerli sürümden eskiyse güncelleme zorunludur. İki değerden
    /// biri okunamıyorsa (boş, bozuk, henüz hiç alınmamış) zorunlu değildir: uygulama
    /// yanlış bir ayar yüzünden asla kilitlenmez.
    public static func isRequired(current: String, minimum: String?) -> Bool {
        guard let minimum, let required = AppVersion(minimum), let running = AppVersion(current) else { return false }
        return running < required
    }
}
