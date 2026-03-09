import SwiftUI
import Combine

/// Connection states for the scrpy app.
enum ConnectionState: Equatable {
    case disconnected
    case connecting
    case connected
    case mirroring
    case error(String)

    var label: String {
        switch self {
        case .disconnected: return "Disconnected"
        case .connecting: return "Connecting…"
        case .connected: return "Connected"
        case .mirroring: return "Mirroring"
        case .error(let msg): return "Error: \(msg)"
        }
    }

    var color: Color {
        switch self {
        case .disconnected: return .gray
        case .connecting: return .orange
        case .connected: return .green
        case .mirroring: return .cyan
        case .error: return .red
        }
    }

    var systemImage: String {
        switch self {
        case .disconnected: return "wifi.slash"
        case .connecting: return "antenna.radiowaves.left.and.right"
        case .connected: return "checkmark.circle.fill"
        case .mirroring: return "iphone.radiowaves.left.and.right"
        case .error: return "exclamationmark.triangle.fill"
        }
    }
}

@MainActor
class ConnectionViewModel: ObservableObject {
    @Published var state: ConnectionState = .disconnected
    @Published var config: DeviceConfig
    @Published var deviceModel: String = ""
    @Published var connectedSince: Date?
    @Published var logs: String = ""

    let scrcpyService = ScrcpyService()
    private let adbService: ADBService
    private var cancellables = Set<AnyCancellable>()
    private var healthCheckTask: Task<Void, Never>?

    init() {
        let savedConfig = DeviceConfig.load()
        self.config = savedConfig
        self.adbService = ADBService(adbPath: savedConfig.adbPath)

        // Observe scrcpy output
        scrcpyService.$processOutput
            .receive(on: RunLoop.main)
            .sink { [weak self] output in
                self?.logs = output
            }
            .store(in: &cancellables)

        // Observe scrcpy running state
        scrcpyService.$isRunning
            .receive(on: RunLoop.main)
            .sink { [weak self] running in
                guard let self = self else { return }
                if !running && self.state == .mirroring {
                    self.state = .connected
                    self.appendLog("[Mirror stopped]")
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Actions

    func connect() async {
        guard state == .disconnected || state != .connecting else { return }

        state = .connecting
        config.save()
        appendLog("Connecting to \(config.tailscaleIP):\(config.adbPort)...")

        do {
            let result = try await adbService.connect(ip: config.tailscaleIP, port: config.adbPort)
            appendLog(result)

            // Verify connection
            let connected = try await adbService.isDeviceConnected(ip: config.tailscaleIP, port: config.adbPort)
            if connected {
                // Try to get device model
                if let model = try? await adbService.getDeviceModel(ip: config.tailscaleIP, port: config.adbPort),
                   !model.isEmpty {
                    deviceModel = model
                    appendLog("Device: \(model)")
                }

                state = .connected
                connectedSince = Date()
                startHealthCheck()
                appendLog("✓ Connected successfully")
            } else {
                state = .error("Device not responding")
                appendLog("✗ Device connected but not responding")
            }
        } catch {
            state = .error(error.localizedDescription)
            appendLog("✗ \(error.localizedDescription)")
        }
    }

    func disconnect() async {
        stopMirroring()
        stopHealthCheck()

        appendLog("Disconnecting...")

        do {
            let result = try await adbService.disconnect(ip: config.tailscaleIP, port: config.adbPort)
            appendLog(result)
        } catch {
            appendLog("Warning: \(error.localizedDescription)")
        }

        state = .disconnected
        connectedSince = nil
        deviceModel = ""
        appendLog("Disconnected")
    }

    func startMirroring() {
        guard state == .connected else { return }

        do {
            try scrcpyService.launch(config: config)
            state = .mirroring
            appendLog("🖥 Mirroring started")
        } catch {
            state = .error("Failed to launch scrcpy")
            appendLog("✗ scrcpy launch failed: \(error.localizedDescription)")
        }
    }

    func stopMirroring() {
        guard state == .mirroring else { return }
        scrcpyService.stop()
        state = .connected
    }

    func clearLogs() {
        logs = ""
        scrcpyService.processOutput = ""
    }

    // MARK: - Health Check

    private func startHealthCheck() {
        healthCheckTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(10))
                guard !Task.isCancelled else { break }

                do {
                    let connected = try await adbService.isDeviceConnected(
                        ip: config.tailscaleIP,
                        port: config.adbPort
                    )
                    if !connected && (state == .connected || state == .mirroring) {
                        appendLog("⚠ Connection lost, attempting reconnect...")
                        await connect()
                    }
                } catch {
                    // Silently ignore health check errors
                }
            }
        }
    }

    private func stopHealthCheck() {
        healthCheckTask?.cancel()
        healthCheckTask = nil
    }

    // MARK: - Logging

    private func appendLog(_ message: String) {
        let timestamp = DateFormatter.logFormatter.string(from: Date())
        logs += "[\(timestamp)] \(message)\n"

        // Trim logs
        if logs.count > 8000 {
            logs = String(logs.suffix(6000))
        }
    }
}

// MARK: - Date Formatter

extension DateFormatter {
    static let logFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()
}
