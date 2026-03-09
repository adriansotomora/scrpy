import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var viewModel: ConnectionViewModel
    @State private var config: DeviceConfig = DeviceConfig.load()

    var body: some View {
        TabView {
            videoSettingsTab
                .tabItem {
                    Label("Video", systemImage: "video")
                }

            behaviorSettingsTab
                .tabItem {
                    Label("Behavior", systemImage: "gearshape")
                }

            pathsSettingsTab
                .tabItem {
                    Label("Paths", systemImage: "folder")
                }
        }
        .frame(width: 420, height: 320)
        .onDisappear {
            config.save()
            viewModel.config = config
        }
    }

    // MARK: - Video Tab

    private var videoSettingsTab: some View {
        Form {
            Section("Display") {
                Picker("Max Resolution", selection: $config.maxResolution) {
                    Text("720p").tag(720)
                    Text("1080p").tag(1080)
                    Text("1440p").tag(1440)
                    Text("Original").tag(0)
                }

                Picker("Video Bitrate", selection: $config.videoBitrate) {
                    Text("2 Mbps (Low)").tag("2M")
                    Text("4 Mbps").tag("4M")
                    Text("8 Mbps (Default)").tag("8M")
                    Text("16 Mbps (High)").tag("16M")
                    Text("32 Mbps (Ultra)").tag("32M")
                }

                Picker("Max FPS", selection: $config.maxFPS) {
                    Text("30 fps").tag(30)
                    Text("60 fps").tag(60)
                    Text("90 fps").tag(90)
                    Text("120 fps").tag(120)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    // MARK: - Behavior Tab

    private var behaviorSettingsTab: some View {
        Form {
            Section("Device Behavior") {
                Toggle("Stay Awake", isOn: $config.stayAwake)
                    .help("Keep the device awake while connected")

                Toggle("Turn Screen Off", isOn: $config.turnScreenOff)
                    .help("Turn off the device screen while mirroring")

                Toggle("Show Touches", isOn: $config.showTouches)
                    .help("Show touch indicators on the device")
            }

            Section("Device") {
                TextField("Display Name", text: $config.displayName)
                TextField("Tailscale Hostname", text: $config.tailscaleHostname)
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    // MARK: - Paths Tab

    private var pathsSettingsTab: some View {
        Form {
            Section("Binary Paths") {
                HStack {
                    TextField("ADB Path", text: $config.adbPath)
                        .font(.system(.body, design: .monospaced))
                    Button("Reset") {
                        config.adbPath = "/opt/homebrew/bin/adb"
                    }
                    .font(.caption)
                }

                HStack {
                    TextField("scrcpy Path", text: $config.scrcpyPath)
                        .font(.system(.body, design: .monospaced))
                    Button("Reset") {
                        config.scrcpyPath = "/opt/homebrew/bin/scrcpy"
                    }
                    .font(.caption)
                }
            }

            Section {
                Text("Default paths assume Homebrew installation on Apple Silicon.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}
