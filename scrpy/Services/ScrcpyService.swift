import Foundation
import Combine

/// Manages the scrcpy process lifecycle.
@MainActor
class ScrcpyService: ObservableObject {
    @Published var isRunning: Bool = false
    @Published var processOutput: String = ""

    private var process: Process?
    private var outputPipe: Pipe?
    private var errorPipe: Pipe?

    /// Launch scrcpy with the given device configuration.
    func launch(config: DeviceConfig) throws {
        guard !isRunning else { return }

        let process = Process()
        let outputPipe = Pipe()
        let errorPipe = Pipe()

        process.executableURL = URL(fileURLWithPath: config.scrcpyPath)
        process.arguments = buildArguments(config: config)
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        // Environment to help scrcpy find dependencies
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:\(env["PATH"] ?? "")"
        process.environment = env

        self.process = process
        self.outputPipe = outputPipe
        self.errorPipe = errorPipe
        self.processOutput = ""

        // Read stdout asynchronously
        outputPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
            Task { @MainActor [weak self] in
                self?.processOutput += text
                self?.trimOutputIfNeeded()
            }
        }

        // Read stderr asynchronously
        errorPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
            Task { @MainActor [weak self] in
                self?.processOutput += text
                self?.trimOutputIfNeeded()
            }
        }

        // Monitor process termination
        process.terminationHandler = { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.isRunning = false
                self?.processOutput += "\n[scrcpy exited]\n"
            }
        }

        try process.run()
        isRunning = true
        processOutput += "[scrcpy started with: \(process.arguments?.joined(separator: " ") ?? "")]\n"
    }

    /// Stop the scrcpy process.
    func stop() {
        guard let process = process, process.isRunning else {
            isRunning = false
            return
        }

        process.terminate()

        // Give it a moment, then force kill if needed
        DispatchQueue.global().asyncAfter(deadline: .now() + 2) { [weak self] in
            if process.isRunning {
                process.interrupt()
            }
            Task { @MainActor [weak self] in
                self?.isRunning = false
            }
        }
    }

    // MARK: - Argument Builder

    private func buildArguments(config: DeviceConfig) -> [String] {
        var args: [String] = []

        // Target device
        args += ["--serial", config.adbTarget]

        // Video settings
        args += ["--max-size", "\(config.maxResolution)"]
        args += ["--video-bit-rate", config.videoBitrate]
        args += ["--max-fps", "\(config.maxFPS)"]

        // Window title
        args += ["--window-title", "scrpy — \(config.displayName)"]

        // Behavior
        if config.stayAwake {
            args.append("--stay-awake")
        }
        if config.turnScreenOff {
            args.append("--turn-screen-off")
        }
        if config.showTouches {
            args.append("--show-touches")
        }

        return args
    }

    // MARK: - Helpers

    private func trimOutputIfNeeded() {
        // Keep last 5000 characters to prevent memory growth
        if processOutput.count > 5000 {
            processOutput = String(processOutput.suffix(4000))
        }
    }
}
