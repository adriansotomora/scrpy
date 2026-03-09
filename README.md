# scrpy

A native macOS app for mirroring your Android phone screen over Tailscale.

Built with SwiftUI, powered by [scrcpy](https://github.com/Genymobile/scrcpy) and ADB.

## Prerequisites

- macOS 14+ (Sonoma)
- [Homebrew](https://brew.sh) with `scrcpy` and `android-platform-tools` installed
- [Tailscale](https://tailscale.com) running on both Mac and Android
- USB Debugging enabled on your Android device
- ADB over TCP/IP enabled (`adb tcpip 5555` via USB, one-time setup)

## Quick Start

```bash
# Build
swift build

# Run
.build/debug/scrpy
```

## First Time Setup

1. Connect your Pixel to your Mac via USB
2. On the phone, allow USB debugging when prompted
3. Run `adb tcpip 5555` to enable wireless ADB
4. Disconnect USB — you won't need it again
5. Launch scrpy, enter your Pixel's Tailscale IP (`100.126.152.48`), and hit Connect

## Features

- **One-click connect** to your Android device via Tailscale IP
- **Screen mirroring** with configurable resolution, bitrate, and FPS
- **Connection health monitoring** with auto-reconnect
- **Settings** for video quality, device behavior, and binary paths
- **Console log** with real-time ADB and scrcpy output
- **Dark mode** native macOS design

## Configuration

Open **Settings** (⌘,) to configure:

| Setting | Default | Options |
|---------|---------|---------|
| Max Resolution | 1920 | 720, 1080, 1440, Original |
| Video Bitrate | 8M | 2M – 32M |
| Max FPS | 60 | 30, 60, 90, 120 |
| Stay Awake | On | Keep device awake while connected |
| Turn Screen Off | Off | Mirror without phone screen on |
