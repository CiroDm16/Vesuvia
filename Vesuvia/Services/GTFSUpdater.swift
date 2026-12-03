import CryptoKit
import Foundation
import ZIPFoundation

enum GTFSUpdateOutcome: Sendable {
    case skippedCooldown
    case upToDate
    case updated(newHash: String)
    case failed(reason: String)
}

actor GTFSUpdater {
    static let shared = GTFSUpdater()

    static let feedURL = URL(string: "https://www.wimob.it/cfile/download.php?file=google-transit.zip")!

    private let hashKey = "gtfs.remote.sha256.v1"
    private let lastCheckKey = "gtfs.remote.lastCheck.v1"
    private let checkInterval: TimeInterval = 60 * 60 * 24 // 24 ore

    private let mandatoryFiles = ["stops.txt", "routes.txt", "trips.txt", "stop_times.txt"]

    private init() {}

    func checkAndUpdateIfNeeded(force: Bool = false) async -> GTFSUpdateOutcome {
        let defaults = UserDefaults.standard

        if !force, let lastCheck = defaults.object(forKey: lastCheckKey) as? Date {
            if Date().timeIntervalSince(lastCheck) < checkInterval {
                return .skippedCooldown
            }
        }

        defaults.set(Date(), forKey: lastCheckKey)

        let fm = FileManager.default
        let tempRoot = fm.temporaryDirectory.appendingPathComponent("gtfs_update_\(UUID().uuidString)", isDirectory: true)
        let downloadedZipURL = tempRoot.appendingPathComponent("google-transit.zip")
        let extractedDir = tempRoot.appendingPathComponent("extracted", isDirectory: true)
        let stagedDir = tempRoot.appendingPathComponent("staged", isDirectory: true)

        defer {
            try? fm.removeItem(at: tempRoot)
        }

        do {
            try fm.createDirectory(at: extractedDir, withIntermediateDirectories: true)
            try fm.createDirectory(at: stagedDir, withIntermediateDirectories: true)

            // 1. Download ZIP
            let (tempDownloadURL, response) = try await URLSession.shared.download(from: Self.feedURL)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                return .failed(reason: "HTTP \(http.statusCode)")
            }

            try fm.moveItem(at: tempDownloadURL, to: downloadedZipURL)

            // 2. Calcolo SHA-256
            let zipData = try Data(contentsOf: downloadedZipURL)
            guard zipData.count > 100 else {
                return .failed(reason: "File scaricato troppo piccolo o non valido.")
            }

            let digest = SHA256.hash(data: zipData)
            let newHash = digest.map { String(format: "%02x", $0) }.joined()
            let previousHash = defaults.string(forKey: hashKey)

            if !force, previousHash == newHash, GTFSLoader.hasValidGTFSFiles(in: GTFSLoader.downloadedFolderURL) {
                return .upToDate
            }

            // 3. Estrazione ZIP con ZIPFoundation
            try fm.unzipItem(at: downloadedZipURL, to: extractedDir)

            // 4. Localizza la cartella contenente i file .txt (gestisce anche eventuali sottocartelle nello ZIP)
            guard let sourceTxtFolder = findFolderContainingMandatoryFiles(in: extractedDir) else {
                return .failed(reason: "Archivio ZIP privo dei file GTFS richiesti.")
            }

            // 5. Copia i file .txt (escludendo shapes.txt per alleggerire la cache)
            let contents = try fm.contentsOfDirectory(at: sourceTxtFolder, includingPropertiesForKeys: nil)
            for fileURL in contents where fileURL.pathExtension.lowercased() == "txt" {
                let filename = fileURL.lastPathComponent.lowercased()
                if filename == "shapes.txt" { continue }
                let destURL = stagedDir.appendingPathComponent(fileURL.lastPathComponent)
                try fm.copyItem(at: fileURL, to: destURL)
            }

            guard GTFSLoader.hasValidGTFSFiles(in: stagedDir) else {
                return .failed(reason: "Dataset estratto incompleto.")
            }

            // 6. Sostituisce la cartella attiva in Application Support/gtfs
            let targetDir = GTFSLoader.downloadedFolderURL
            let parentDir = targetDir.deletingLastParentComponentOrSelf()
            try fm.createDirectory(at: parentDir, withIntermediateDirectories: true)

            if fm.fileExists(atPath: targetDir.path) {
                try fm.removeItem(at: targetDir)
            }
            try fm.moveItem(at: stagedDir, to: targetDir)

            defaults.set(newHash, forKey: hashKey)
            return .updated(newHash: newHash)
        } catch {
            return .failed(reason: error.localizedDescription)
        }
    }

    private func findFolderContainingMandatoryFiles(in root: URL) -> URL? {
        let fm = FileManager.default
        var candidates: [URL] = [root]

        if let enumerator = fm.enumerator(at: root, includingPropertiesForKeys: [.isDirectoryKey]) {
            for case let item as URL in enumerator {
                var isDir: ObjCBool = false
                if fm.fileExists(atPath: item.path, isDirectory: &isDir), isDir.boolValue {
                    candidates.append(item)
                }
            }
        }

        return candidates.first { folder in
            mandatoryFiles.allSatisfy { required in
                fm.fileExists(atPath: folder.appendingPathComponent(required).path)
            }
        }
    }
}

nonisolated private extension URL {
    func deletingLastParentComponentOrSelf() -> URL {
        let parent = deletingLastPathComponent()
        return parent.path.isEmpty ? self : parent
    }
}
