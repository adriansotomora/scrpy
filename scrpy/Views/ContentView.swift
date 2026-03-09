import SwiftUI

struct ContentView: View {
    @EnvironmentObject var viewModel: ConnectionViewModel

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    Color(red: 0.04, green: 0.04, blue: 0.06),
                    Color(red: 0.08, green: 0.08, blue: 0.12),
                    Color(red: 0.04, green: 0.06, blue: 0.10)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // Subtle accent glow
            Circle()
                .fill(Color.accentColor.opacity(0.06))
                .frame(width: 300, height: 300)
                .blur(radius: 80)
                .offset(x: -80, y: -120)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Title bar area
                headerView
                    .padding(.top, 12)
                    .padding(.horizontal, 20)

                Divider()
                    .opacity(0.2)
                    .padding(.top, 12)

                ScrollView {
                    VStack(spacing: 20) {
                        // Connection section
                        connectionSection

                        // Device card (when connected)
                        if viewModel.state == .connected || viewModel.state == .mirroring {
                            deviceSection
                                .transition(.asymmetric(
                                    insertion: .move(edge: .top).combined(with: .opacity),
                                    removal: .opacity
                                ))
                        }

                        // Mirror button
                        if viewModel.state == .connected || viewModel.state == .mirroring {
                            mirrorButton
                                .transition(.scale.combined(with: .opacity))
                        }

                        // Logs
                        logSection
                    }
                    .padding(20)
                }
                .animation(.spring(duration: 0.4), value: viewModel.state)
            }
        }
        .preferredColorScheme(.dark)
        .tint(Color(red: 0.004, green: 0.675, blue: 0.984)) // #01ACFB
    }

    // MARK: - Header

    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("scrpy")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color(red: 0.004, green: 0.675, blue: 0.984),
                                Color(red: 0.2, green: 0.8, blue: 1.0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )

                Text("Android Screen Mirror")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            StatusBadge(state: viewModel.state)
        }
    }

    // MARK: - Connection

    private var connectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Tailscale Connection", systemImage: "network")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                // IP Input
                VStack(alignment: .leading, spacing: 4) {
                    Text("IP Address")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                    TextField("100.x.x.x", text: $viewModel.config.tailscaleIP)
                        .textFieldStyle(.plain)
                        .font(.system(.body, design: .monospaced))
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(.white.opacity(0.05))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .strokeBorder(.white.opacity(0.1), lineWidth: 1)
                                )
                        )
                }

                // Port Input
                VStack(alignment: .leading, spacing: 4) {
                    Text("Port")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                    TextField("5555", value: $viewModel.config.adbPort, format: .number)
                        .textFieldStyle(.plain)
                        .font(.system(.body, design: .monospaced))
                        .frame(width: 70)
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(.white.opacity(0.05))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .strokeBorder(.white.opacity(0.1), lineWidth: 1)
                                )
                        )
                }

                // Connect / Disconnect button
                connectButton
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(.white.opacity(0.06), lineWidth: 1)
                )
        )
    }

    private var connectButton: some View {
        Button {
            Task {
                if viewModel.state == .disconnected || viewModel.state == .error("") {
                    await viewModel.connect()
                } else {
                    await viewModel.disconnect()
                }
            }
        } label: {
            Group {
                if viewModel.state == .connecting {
                    ProgressView()
                        .controlSize(.small)
                        .frame(width: 16, height: 16)
                } else {
                    Image(systemName: isConnectedState ? "xmark.circle" : "link")
                        .font(.body)
                }
            }
            .frame(width: 42, height: 42)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isConnectedState
                        ? Color.red.opacity(0.2)
                        : Color.accentColor.opacity(0.2)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(
                                isConnectedState
                                    ? Color.red.opacity(0.3)
                                    : Color.accentColor.opacity(0.3),
                                lineWidth: 1
                            )
                    )
            )
            .foregroundStyle(isConnectedState ? .red : Color.accentColor)
        }
        .buttonStyle(.plain)
        .disabled(viewModel.state == .connecting)
        .padding(.top, 18)
    }

    // MARK: - Device Section

    private var deviceSection: some View {
        DeviceCard(
            deviceName: viewModel.config.displayName,
            ipAddress: viewModel.config.adbTarget,
            model: viewModel.deviceModel,
            connectedSince: viewModel.connectedSince,
            state: viewModel.state
        )
    }

    // MARK: - Mirror Button

    private var mirrorButton: some View {
        Button {
            if viewModel.state == .mirroring {
                viewModel.stopMirroring()
            } else {
                viewModel.startMirroring()
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: viewModel.state == .mirroring ? "stop.fill" : "play.fill")
                    .font(.title3)

                Text(viewModel.state == .mirroring ? "Stop Mirror" : "Start Mirror")
                    .font(.headline)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(
                        viewModel.state == .mirroring
                        ? LinearGradient(colors: [.red.opacity(0.8), .red.opacity(0.6)], startPoint: .leading, endPoint: .trailing)
                        : LinearGradient(
                            colors: [
                                Color(red: 0.004, green: 0.675, blue: 0.984),
                                Color(red: 0.0, green: 0.55, blue: 0.9)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .shadow(
                        color: viewModel.state == .mirroring
                            ? .red.opacity(0.3)
                            : Color(red: 0.004, green: 0.675, blue: 0.984).opacity(0.3),
                        radius: 12, y: 4
                    )
            )
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Logs

    private var logSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Console", systemImage: "terminal")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    viewModel.clearLogs()
                } label: {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }

            ScrollViewReader { proxy in
                ScrollView {
                    Text(viewModel.logs.isEmpty ? "Ready." : viewModel.logs)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.green.opacity(0.8))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .id("logBottom")
                }
                .frame(height: 140)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.black.opacity(0.4))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(.white.opacity(0.06), lineWidth: 1)
                        )
                )
                .onChange(of: viewModel.logs) { _, _ in
                    withAnimation {
                        proxy.scrollTo("logBottom", anchor: .bottom)
                    }
                }
            }
        }
    }

    // MARK: - Helpers

    private var isConnectedState: Bool {
        switch viewModel.state {
        case .connected, .mirroring:
            return true
        default:
            return false
        }
    }
}
