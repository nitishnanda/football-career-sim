import Foundation

/// The career on disk: the newest save and the two before it, as the text GAME.save() returns.
actor SaveStore {
    static let kept = 3
    private let folder: URL
    /// How many saves have been written, for the tests.
    private(set) var writes = 0

    /// Application Support by default. The demo and the tests pass a folder of their own, so they never touch the real career.
    init(folder: URL = .applicationSupportDirectory.appending(path: "Career")) { self.folder = folder }

    /// career.sav is the newest, then career.1.sav and career.2.sav.
    private func file(_ age: Int) -> URL { folder.appending(path: age == 0 ? "career.sav" : "career.\(age).sav") }

    /// Writes to a temporary file and swaps it in, so a crash at any point leaves a whole save behind.
    func write(_ text: String) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let temp = folder.appending(path: "career.tmp")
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

    func erase() { try? FileManager.default.removeItem(at: folder) }
}
