import Foundation

public struct DockerScanner: Sendable {
    public let dockerBinaryPath: String?

    public init(dockerBinaryPath: String? = nil) {
        self.dockerBinaryPath = dockerBinaryPath ?? Self.resolveDockerBinary()
    }

    public static func resolveDockerBinary() -> String? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let candidates = [
            "/usr/local/bin/docker",
            "/opt/homebrew/bin/docker",
            "/Applications/Docker.app/Contents/Resources/bin/docker",
            home + "/.orbstack/bin/docker",
            home + "/.docker/bin/docker",
            "/usr/bin/docker"
        ]
        let fm = FileManager.default
        return candidates.first { fm.isExecutableFile(atPath: $0) }
    }

    public func scan(
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async -> [DevArtifactItem] {
        guard let dockerPath = dockerBinaryPath else { return [] }

        onProgress?("Verificando volumes, cache e imagens do Docker…")

        // Verify Docker daemon is reachable (fast check)
        guard runCommand(executable: dockerPath, arguments: ["info", "--format", "{{.ServerVersion}}"], timeoutSeconds: 4) != nil else {
            return []
        }

        var items: [DevArtifactItem] = []

        // 1. Unused (dangling / 0-links) Docker volumes & Build Cache via `docker system df -v`
        if let dfVerbose = runCommand(executable: dockerPath, arguments: ["system", "df", "-v"], timeoutSeconds: 15) {
            let unusedVolumes = Self.parseUnusedVolumes(fromSystemDFVerbose: dfVerbose)
            for vol in unusedVolumes where vol.sizeBytes > 0 {
                let target = DockerCleanupTarget.volume(name: vol.name)
                items.append(
                    DevArtifactItem(
                        name: vol.name,
                        projectName: "Docker",
                        kindLabel: "Unused Volume",
                        url: URL(string: target.displayPath) ?? URL(fileURLWithPath: "/dev/null"),
                        size: vol.sizeBytes,
                        category: .docker,
                        safety: .caution,
                        modifiedDate: nil,
                        ageInDays: 0,
                        dockerTarget: target
                    )
                )
            }
        }

        // 2. Docker Build Cache (reclaimable)
        if let dfSummary = runCommand(executable: dockerPath, arguments: ["system", "df", "--format", "{{.Type}}\t{{.Size}}\t{{.Reclaimable}}"], timeoutSeconds: 10) {
            let cacheBytes = Self.parseBuildCacheBytes(fromSystemDFSummary: dfSummary)
            if cacheBytes > 0 {
                let target = DockerCleanupTarget.buildCache
                items.append(
                    DevArtifactItem(
                        name: "Build Cache",
                        projectName: "Docker",
                        kindLabel: "Docker Build Cache",
                        url: URL(string: target.displayPath) ?? URL(fileURLWithPath: "/dev/null"),
                        size: cacheBytes,
                        category: .docker,
                        safety: .safe,
                        modifiedDate: nil,
                        ageInDays: 0,
                        dockerTarget: target
                    )
                )
            }
        }

        // 3. Dangling images
        if let imagesOut = runCommand(executable: dockerPath, arguments: ["images", "--filter", "dangling=true", "--format", "{{.ID}}\t{{.Repository}}:{{.Tag}}\t{{.Size}}"], timeoutSeconds: 10) {
            let images = Self.parseDanglingImages(imagesOut)
            for img in images where img.sizeBytes > 0 {
                let target = DockerCleanupTarget.danglingImage(id: img.id)
                items.append(
                    DevArtifactItem(
                        name: img.id,
                        projectName: "Docker",
                        kindLabel: "Dangling Image",
                        url: URL(string: target.displayPath) ?? URL(fileURLWithPath: "/dev/null"),
                        size: img.sizeBytes,
                        category: .docker,
                        safety: .safe,
                        modifiedDate: nil,
                        ageInDays: 0,
                        dockerTarget: target
                    )
                )
            }
        }

        // 4. Stopped containers
        if let psOut = runCommand(executable: dockerPath, arguments: ["ps", "-a", "--filter", "status=exited", "--format", "{{.ID}}\t{{.Names}}\t{{.Image}}\t{{.Size}}"], timeoutSeconds: 10) {
            let containers = Self.parseStoppedContainers(psOut)
            for container in containers {
                let target = DockerCleanupTarget.stoppedContainer(id: container.id)
                items.append(
                    DevArtifactItem(
                        name: container.name,
                        projectName: "Docker",
                        kindLabel: "Stopped Container (\(container.image))",
                        url: URL(string: target.displayPath) ?? URL(fileURLWithPath: "/dev/null"),
                        size: max(container.sizeBytes, 1024),
                        category: .docker,
                        safety: .safe,
                        modifiedDate: nil,
                        ageInDays: 0,
                        dockerTarget: target
                    )
                )
            }
        }

        return items.sorted { $0.size > $1.size }
    }

    // MARK: - Cleanup execution

    public func clean(
        targets: [(target: DockerCleanupTarget, estimatedBytes: Int64)],
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async -> DeletionReport {
        guard let dockerPath = dockerBinaryPath else {
            let failures = targets.map {
                DeletionFailure(
                    url: URL(string: $0.target.displayPath) ?? URL(fileURLWithPath: "/dev/null"),
                    reason: "Docker CLI not found."
                )
            }
            return DeletionReport(deletedItems: [], freedBytes: 0, failures: failures)
        }

        var deleted: [DeletedItem] = []
        var failures: [DeletionFailure] = []
        var freedBytes: Int64 = 0

        for entry in targets {
            if Task.isCancelled { break }
            let url = URL(string: entry.target.displayPath) ?? URL(fileURLWithPath: "/dev/null")
            onProgress?("Docker: \(entry.target.displayPath)…")

            let args: [String]
            switch entry.target {
            case .volume(let name):
                args = ["volume", "rm", name]
            case .buildCache:
                args = ["builder", "prune", "-f"]
            case .danglingImage(let id):
                args = ["image", "rm", "-f", id]
            case .stoppedContainer(let id):
                args = ["rm", id]
            }

            let result = runCommandWithError(executable: dockerPath, arguments: args, timeoutSeconds: 30)
            if result.exitCode == 0 {
                deleted.append(DeletedItem(url: url, size: entry.estimatedBytes))
                freedBytes += entry.estimatedBytes
            } else {
                let msg = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                failures.append(DeletionFailure(url: url, reason: msg.isEmpty ? "docker exited with code \(result.exitCode)" : msg))
            }
        }

        return DeletionReport(deletedItems: deleted, freedBytes: freedBytes, failures: failures)
    }

    // MARK: - Pure Parsers (100% unit-testable)

    public struct ParsedVolume: Equatable, Sendable {
        public let name: String
        public let sizeBytes: Int64
    }

    public struct ParsedImage: Equatable, Sendable {
        public let id: String
        public let sizeBytes: Int64
    }

    public struct ParsedContainer: Equatable, Sendable {
        public let id: String
        public let name: String
        public let image: String
        public let sizeBytes: Int64
    }

    /// Parses human-readable Docker byte strings like "1.42GB", "350MB", "12.5kB", "0B", "4.2MB (virtual 120MB)".
    public static func parseDockerSize(_ raw: String) -> Int64 {
        let cleaned = raw
            .components(separatedBy: "(").first?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !cleaned.isEmpty else { return 0 }

        var numPart = ""
        var unitPart = ""
        for ch in cleaned {
            if ch.isNumber || ch == "." {
                if unitPart.isEmpty {
                    numPart.append(ch)
                }
            } else if !ch.isWhitespace {
                unitPart.append(ch)
            }
        }

        guard let value = Double(numPart) else { return 0 }
        let unit = unitPart.lowercased()

        let multiplier: Double
        switch unit {
        case "b": multiplier = 1
        case "kb", "kib": multiplier = 1_000
        case "mb", "mib": multiplier = 1_000_000
        case "gb", "gib": multiplier = 1_000_000_000
        case "tb", "tib": multiplier = 1_000_000_000_000
        default: multiplier = 1
        }
        return Int64(value * multiplier)
    }

    /// Parses the "Local Volumes space usage:" section of `docker system df -v`, returning only volumes with 0 links.
    public static func parseUnusedVolumes(fromSystemDFVerbose output: String) -> [ParsedVolume] {
        var inVolumesSection = false
        var volumes: [ParsedVolume] = []

        for rawLine in output.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("Local Volumes space usage") {
                inVolumesSection = true
                continue
            }
            if !inVolumesSection { continue }

            // Next section begins (e.g. "Build cache usage:")
            if line.hasPrefix("Build cache") || line.hasPrefix("Images space") || line.hasPrefix("Containers space") {
                break
            }
            if line.isEmpty || line.hasPrefix("VOLUME NAME") {
                continue
            }

            // Columns: VOLUME NAME   LINKS   SIZE
            let parts = line.split(whereSeparator: { $0.isWhitespace }).map(String.init)
            guard parts.count >= 3 else { continue }
            let name = parts[0]
            let links = Int(parts[1]) ?? -1
            let sizeStr = parts[2]

            if links == 0 {
                volumes.append(ParsedVolume(name: name, sizeBytes: parseDockerSize(sizeStr)))
            }
        }
        return volumes
    }

    /// Parses `docker system df --format "{{.Type}}\t{{.Size}}\t{{.Reclaimable}}"` for Build Cache bytes.
    public static func parseBuildCacheBytes(fromSystemDFSummary output: String) -> Int64 {
        for line in output.components(separatedBy: .newlines) {
            let cols = line.components(separatedBy: "\t")
            guard cols.count >= 3 else { continue }
            if cols[0].lowercased().contains("build cache") {
                let reclaimable = parseDockerSize(cols[2])
                return reclaimable > 0 ? reclaimable : parseDockerSize(cols[1])
            }
        }
        return 0
    }

    public static func parseDanglingImages(_ output: String) -> [ParsedImage] {
        var result: [ParsedImage] = []
        for line in output.components(separatedBy: .newlines) where !line.isEmpty {
            let cols = line.components(separatedBy: "\t")
            guard cols.count >= 3 else { continue }
            result.append(ParsedImage(id: cols[0], sizeBytes: parseDockerSize(cols[2])))
        }
        return result
    }

    public static func parseStoppedContainers(_ output: String) -> [ParsedContainer] {
        var result: [ParsedContainer] = []
        for line in output.components(separatedBy: .newlines) where !line.isEmpty {
            let cols = line.components(separatedBy: "\t")
            guard cols.count >= 4 else { continue }
            result.append(
                ParsedContainer(
                    id: cols[0],
                    name: cols[1],
                    image: cols[2],
                    sizeBytes: parseDockerSize(cols[3])
                )
            )
        }
        return result
    }

    // MARK: - Subprocess runner

    private func runCommand(executable: String, arguments: [String], timeoutSeconds: Double) -> String? {
        let res = runCommandWithError(executable: executable, arguments: arguments, timeoutSeconds: timeoutSeconds)
        return res.exitCode == 0 ? res.stdout : nil
    }

    private func runCommandWithError(
        executable: String,
        arguments: [String],
        timeoutSeconds: Double
    ) -> (exitCode: Int32, stdout: String, stderr: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments

        let outPipe = Pipe()
        let errPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = errPipe

        do {
            try process.run()
        } catch {
            return (-1, "", error.localizedDescription)
        }

        let deadline = Date().addingTimeInterval(timeoutSeconds)
        while process.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.05)
        }
        if process.isRunning {
            process.terminate()
            return (-1, "", "Command timed out")
        }

        let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        return (
            process.terminationStatus,
            String(data: outData, encoding: .utf8) ?? "",
            String(data: errData, encoding: .utf8) ?? ""
        )
    }
}
