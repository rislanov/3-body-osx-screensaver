import Foundation

/// One draw without replacement. Saving the remaining candidates also lets
/// an exported episode resume the same sequence at the next transition.
struct OrbitDeck: Codable, Equatable, Sendable {
  let current: String
  let remaining: [String]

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

  private static let key = "choreography.deck.v1"
  private static let lock = NSLock()

  // Views in the same host can share defaults. Read and advance at the fade midpoint.
  static func draw(
    after previous: OrbitDeck?, random: UInt64, history: UserDefaults?, commit: Bool = true
  ) -> OrbitDeck? {
    guard !Orbit.ids.isEmpty else { return nil }
    lock.lock()
    defer { lock.unlock() }
    var last = previous
    if let data = history?.data(forKey: key),
      let saved = try? JSONDecoder().decode(Self.self, from: data), saved.valid
    {
      last = saved
    }
    let next = OrbitDeck(previous: last, onDisplay: previous?.current, random: random)
    if commit, let history, let data = try? JSONEncoder().encode(next) {
      history.set(data, forKey: key)
    }
    return next
  }
}
