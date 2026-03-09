import Foundation

/// Manages ADB connections via the `adb` command-line tool.
actor ADBService {
    private let adbPath: String

    init(adbPath: String = "/opt/homebrew/bin/adb") {
        self.adbPath = adbPath
    }

    // MARK: - Public API

    /// Connect to a device over TCP/IP.
    func connect(ip: String, port: Int = 5555) async throws -> String {
        let target = "\(ip):\(port)"
        let output = try await run(arguments: ["connect", target])

        if output.lowercased().contains("connected to") ||
           output.lowercased().contains("already connected") {
            return output.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        throw ADBError.connectionFailed(output.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    /// Disconnect from a device.
    func disconnect(ip: String, port: Int = 5555) async throws -> String {
        let target = "\(ip):\(port)"
        let output = try await run(arguments: ["disconnect", target])
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// List connected devices.
    func listDevices() async throws -> [ADBDevice] {
        let output = try await run(arguments: ["devices", "-l"])
        return parseDevices(output)
    }

    /// Check if a specific device is connected.
    func isDeviceConnected(ip: String, port: Int = 5555) async throws -> Bool {
        let devices = try await listDevices()
        let target = "\(ip):\(port)"
        return devices.contains { $0.serial == target && $0.state == "device" }
    }

    /// Get device model name.
    func getDeviceModel(ip: String, port: Int = 5555) async throws -> String {
        let target = "\(ip):\(port)"
        let output = try await run(arguments: ["-s", target, "shell", "getprop", "ro.product.model"])
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Process Execution

    private func run(arguments: [String]) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            let pipe = Pipe()

            process.executableURL = URL(fileURLWithPath: adbPath)
            process.arguments = arguments
            process.standardOutput = pipe
            process.standardError = pipe

            do {
                try process.run()
                process.waitUntilExit()

                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""

                if process.terminationStatus != 0 && !output.lowercased().contains("connected") {
                    continuation.resume(throwing: ADBError.processError(
                        code: process.terminationStatus,
                        message: output
                    ))
                } else {
                    continuation.resume(returning: output)
                }
            } catch {
                continuation.resume(throwing: ADBError.launchFailed(error.localizedDescription))
            }
        }
    }

    // MARK: - Parsing

    private func parseDevices(_ output: String) -> [ADBDevice] {
        output
            .components(separatedBy: "\n")
            .dropFirst() // skip "List of devices attached"
            .compactMap { line -> ADBDevice? in
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else { return nil }

                let parts = trimmed.components(separatedBy: .whitespaces)
                    .filter { !$0.isEmpty }
                guard parts.count >= 2 else { return nil }

                let serial = parts[0]
                let state = parts[1]

                // Parse key:value properties
                var properties: [String: String] = [:]
                for part in parts.dropFirst(2) {
                    let kv = part.components(separatedBy: ":")
                    if kv.count == 2 {
                        properties[kv[0]] = kv[1]
                    }
                }

                return ADBDevice(
                    serial: serial,
                    state: state,
                    model: properties["model"],
                    device: properties["device"],
                    transportId: properties["transport_id"]
                )
            }
    }
}

// MARK: - Models

struct ADBDevice: Identifiable {
    var id: String { serial }
    let serial: String
    let state: String
    let model: String?
    let device: String?
    let transportId: String?
}

// MARK: - Errors

enum ADBError: LocalizedError {
    case connectionFailed(String)
    case processError(code: Int32, message: String)
    case launchFailed(String)

    var errorDescription: String? {
        switch self {
        case .connectionFailed(let msg):
            return "ADB connection failed: \(msg)"
        case .processError(_, let msg):
            return "ADB error: \(msg)"
        case .launchFailed(let msg):
            return "Failed to launch ADB: \(msg)"
        }
    }
}
