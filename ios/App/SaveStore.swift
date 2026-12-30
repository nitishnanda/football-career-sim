import Foundation

/// The careers on disk, one folder a slot: in each, the newest save and the two before it, as the text GAME.save() returns.
/// Slot 1 is the folder the only career was always in, so a career from before there were slots is slot 1 without anything being moved.
actor SaveStore {
    static let kept = 3
    static let slots = 4
    struct Slot: Identifiable, Equatable, Sendable {
        var id: Int
        /// Nil for an empty slot.
        var label: String?
    }
    private let base: URL
    private(set) var slot: Int
    /// How many saves have been written, for the tests.
    private(set) var writes = 0

    /// Application Support by default. The demo and the tests pass a folder of their own, so they never touch the real career.
    init(folder: URL = .applicationSupportDirectory.appending(path: "Career")) {
        base = folder
        let chosen = (try? String(contentsOf: Self.marker(folder), encoding: .utf8)).flatMap { Int($0) } ?? 1
        slot = (1...Self.slots).contains(chosen) ? chosen : 1
    }

    private static func marker(_ base: URL) -> URL { base.deletingLastPathComponent().appending(path: "\(base.lastPathComponent)-slot") }
    private func folder(_ n: Int) -> URL { n == 1 ? base : base.deletingLastPathComponent().appending(path: "\(base.lastPathComponent)-\(n)") }

    /// career.sav is the newest, then career.1.sav and career.2.sav.
    private func file(_ age: Int, in n: Int? = nil) -> URL { folder(n ?? slot).appending(path: age == 0 ? "career.sav" : "career.\(age).sav") }

    /// Writes to a temporary file and swaps it in, so a crash at any point leaves a whole save behind.
    func write(_ text: String) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: folder(slot), withIntermediateDirectories: true)
        let temp = folder(slot).appending(path: "career.tmp")
        try Data(text.utf8).write(to: temp)
        defer { writes += 1 }
        guard fm.fileExists(atPath: file(0).path) else { return try fm.moveItem(at: temp, to: file(0)) }
        for age in stride(from: Self.kept - 1, to: 0, by: -1) where fm.fileExists(atPath: file(age - 1).path) {
            try? fm.removeItem(at: file(age))
            // the newest is copied, not moved, so career.sav exists the whole time
            if age == 1 { try fm.copyItem(at: file(0), to: file(1)) } else { try fm.moveItem(at: file(age - 1), to: file(age)) }
        }
        _ = try fm.replaceItemAt(file(0), withItemAt: temp)
    }

    /// Every save that can be read, newest first. The engine takes the first one it accepts.
    func all() -> [String] {
        (0..<Self.kept).compactMap { try? String(contentsOf: file($0), encoding: .utf8) }
    }

    /// Goes to another slot, and stays there at the next launch. Nothing is written into either career.
    func use(_ n: Int) throws {
        guard (1...Self.slots).contains(n) else { return }
        try Data("\(n)".utf8).write(to: Self.marker(base), options: .atomic)
        slot = n
    }

    /// Who is in the slot he is playing, to show while it is closed.
    func name(_ label: String) {
        try? Data(label.utf8).write(to: folder(slot).appending(path: "about.txt"), options: .atomic)
    }

    func list() -> [Slot] {
        (1...Self.slots).map { n in
            guard (0..<Self.kept).contains(where: { FileManager.default.fileExists(atPath: file($0, in: n).path) }) else { return Slot(id: n) }
            return Slot(id: n, label: (try? String(contentsOf: folder(n).appending(path: "about.txt"), encoding: .utf8)) ?? "Saved career")
        }
    }

    /// Never the slot he is playing: that one is in memory too, and would be written straight back.
    func delete(_ n: Int) throws {
        guard n != slot, (1...Self.slots).contains(n) else { return }
        try FileManager.default.removeItem(at: folder(n))
    }

    func erase() { try? FileManager.default.removeItem(at: folder(slot)) }
}
