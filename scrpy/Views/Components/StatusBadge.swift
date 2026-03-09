import SwiftUI

struct StatusBadge: View {
    let state: ConnectionState
    @State private var isPulsing = false

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(state.color)
                .frame(width: 8, height: 8)
                .shadow(color: state.color.opacity(0.6), radius: isPulsing ? 6 : 2)
                .scaleEffect(isPulsing ? 1.2 : 1.0)

            Text(state.label)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(state.color)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(state.color.opacity(0.12))
                .overlay(
                    Capsule()
                        .strokeBorder(state.color.opacity(0.25), lineWidth: 1)
                )
        )
        .onChange(of: state) { _, newState in
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                isPulsing = newState == .connecting
            }
            if newState != .connecting {
                withAnimation(.easeOut(duration: 0.3)) {
                    isPulsing = false
                }
            }
        }
        .onAppear {
            if state == .connecting {
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                    isPulsing = true
                }
            }
        }
    }
}
