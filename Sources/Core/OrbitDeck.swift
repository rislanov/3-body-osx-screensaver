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

  private init(previous: OrbitDeck?, onDisplay: String?, random: UInt64) {
    var choices = previous?.remaining ?? []
    if choices.isEmpty { choices = Orbit.ids }
    // Two displays can take turns drawing from one queue. Avoid repeating
    // either the last shared choice or this display's own previous orbit.
    var eligible = choices.indices.filter { choices[$0] != previous?.current }
    if eligible.count > 1 { eligible.removeAll { choices[$0] == onDisplay } }
    if eligible.isEmpty { eligible = Array(choices.indices) }
    let index = eligible[Int((random >> 32) % UInt64(eligible.count))]
    current = choices.remove(at: index)
    remaining = choices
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
    after previous: OrbitDeck?, random: UInt64, history: UserDefaults?, commit: Bool = true
  ) -> OrbitDeck? {
    guard !Orbit.ids.isEmpty else { return nil }
    lock.lock()
    defer { lock.unlock() }
    let last = history.flatMap { savedRound(in: $0) } ?? previous
    let next = OrbitDeck(previous: last, onDisplay: previous?.current, random: random)
    if commit, let history, let data = try? JSONEncoder().encode(next) {
      history.set(data, forKey: key)
    }
    return next
  }
}
