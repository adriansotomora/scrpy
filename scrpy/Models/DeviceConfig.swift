import Foundation

struct DeviceConfig: Codable, Equatable {
    var tailscaleIP: String = "100.126.152.48"
    var tailscaleHostname: String = "google-pixel-10-pro.tail34b52d.ts.net"
    var adbPort: Int = 43359
    var displayName: String = "Pixel 10 Pro"

    // scrcpy video settings
    var maxResolution: Int = 1920
    var videoBitrate: String = "8M"
    var maxFPS: Int = 60

    // scrcpy behavior
    var stayAwake: Bool = true
    var turnScreenOff: Bool = false
    var showTouches: Bool = false

    // tool paths
    var adbPath: String = "/opt/homebrew/bin/adb"
    var scrcpyPath: String = "/opt/homebrew/bin/scrcpy"

    var adbTarget: String {
        "\(tailscaleIP):\(adbPort)"
    }
}

// MARK: - UserDefaults Persistence

extension DeviceConfig {
    private static let storageKey = "scrpy.deviceConfig"

    static func load() -> DeviceConfig {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let config = try? JSONDecoder().decode(DeviceConfig.self, from: data)
        else {
            return DeviceConfig()
        }
        return config
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }
}
