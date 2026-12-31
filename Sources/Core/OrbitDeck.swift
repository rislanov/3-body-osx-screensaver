import Foundation

/// One draw without replacement. Saving the remaining candidates also lets
/// an exported episode resume the same sequence at the next transition.
struct OrbitDeck: Codable, Equatable, Sendable {
  let current: String
  private(set) var remaining: [String]

  init?(startingWith id: String) {
    guard Orbit.ids.contains(id) else { return nil }
    current = id
    remaining = Orbit.ids.filter { $0 != id }
  }

  var valid: Bool {
    let ids = Set(remaining)
    return Orbit.ids.contains(current) && !ids.contains(current)
      && ids.count == remaining.count && ids.isSubset(of: Orbit.ids)
  }

  private init(remaining: [String], last: String?, onDisplay: String?, random: UInt64) {
    var choices = remaining
    if choices.isEmpty { choices = Orbit.ids }
    // Two displays can take turns drawing from one queue. Avoid repeating
    // either the last shared choice or this display's own previous orbit.
    var eligible = choices.indices.filter { choices[$0] != last }
    if eligible.count > 1 { eligible.removeAll { choices[$0] == onDisplay } }
    if eligible.isEmpty { eligible = Array(choices.indices) }
    let index = eligible[Int((random >> 32) % UInt64(eligible.count))]
    current = choices.remove(at: index)
    self.remaining = choices
  }

  private static let key = "choreography.deck.v2"

  // The first 50 entries are unchanged from v1. Extend only the stored random
  // round, leaving imported replay queues and fixed seeds alone.
  private static func savedRound(in history: UserDefaults) -> OrbitDeck? {
    let current = history.data(forKey: key)
    guard let data = current ?? history.data(forKey: "choreography.deck.v1"),
      var saved = try? JSONDecoder().decode(Self.self, from: data)
    else { return nil }
    if current == nil, Orbit.ids.count == 150 {
      saved.remaining.append(contentsOf: Orbit.ids.dropFirst(50))
    }
    return saved.valid ? saved : nil
  }
  private static let lock = NSLock()

  // Views in the same host can share defaults. Read and advance at the fade midpoint.
  static func draw(
    after previous: OrbitDeck?, random: UInt64, history: UserDefaults?, commit: Bool = true,
    accept: (String) -> Bool = { Orbit.load(id: $0) != nil }
  ) -> OrbitDeck? {
    guard !Orbit.ids.isEmpty else { return nil }
    lock.lock()
    defer { lock.unlock() }
    let last = history.flatMap { savedRound(in: $0) } ?? previous
    // Skip damaged records without committing a failed draw. At most finish
    // the partial round and try one full round before falling back to live motion.
    var remaining = last?.remaining ?? []
    for _ in 0..<(remaining.count + Orbit.ids.count) {
      let next = OrbitDeck(
        remaining: remaining, last: last?.current, onDisplay: previous?.current, random: random)
      if accept(next.current) {
        if commit, let history, let data = try? JSONEncoder().encode(next) {
          history.set(data, forKey: key)
        }
        return next
      }
      remaining = next.remaining
    }
    return nil
  }
}
