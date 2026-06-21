import SwiftUI
import AVKit

// Injects the pip anchor UIView into the SwiftUI hierarchy
struct PiPAnchorRepresentable: UIViewRepresentable {
    let view: UIView
    func makeUIView(context: Context) -> UIView { view }
    func updateUIView(_ uiView: UIView, context: Context) {}
}

struct ContentView: View {
    @StateObject private var timer = TimerViewModel()
    @StateObject private var pip = PiPManager()

    @State private var opacity: Double = 0.85
    @State private var compact = false
    @GestureState private var dragOffset = CGSize.zero
    @State private var position = CGPoint(x: 120, y: 200)

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Full-screen background tap area for iPad
            Color.clear
                .contentShape(Rectangle())
                .ignoresSafeArea()

            // PiP anchor (invisible 1×1 pt view required by AVKit)
            PiPAnchorRepresentable(view: pip.anchorView)
                .frame(width: 1, height: 1)
                .opacity(0)

            if compact {
                compactTimer
                    .position(position)
                    .gesture(
                        DragGesture()
                            .onChanged { v in
                                position = CGPoint(
                                    x: position.x + v.translation.width - dragOffset.width,
                                    y: position.y + v.translation.height - dragOffset.height)
                            }
                    )
            } else {
                fullTimer
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear { pip.setup(viewModel: timer) }
    }

    // MARK: – Full view

    private var fullTimer: some View {
        VStack(spacing: 32) {
            Text("5-Minute Timer")
                .font(.title.bold())

            ringView(size: 220, strokeWidth: 14, fontSize: 52)

            controlRow

            VStack(alignment: .leading, spacing: 6) {
                Text("Background opacity: \(Int(opacity * 100))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Slider(value: $opacity, in: 0.05...1.0)
            }
            .padding(.horizontal, 48)

            HStack(spacing: 14) {
                Button {
                    compact = true
                    position = CGPoint(x: 120, y: 180)
                } label: {
                    Label("Float", systemImage: "square.on.square")
                }
                .buttonStyle(.bordered)

                Button {
                    pip.togglePiP()
                } label: {
                    Label(pip.isPiPActive ? "Exit PiP" : "PiP",
                          systemImage: pip.isPiPActive ? "pip.exit" : "pip.enter")
                }
                .buttonStyle(.bordered)
                .disabled(!pip.isPiPSupported)
            }
        }
        .padding(36)
        .background(
            RoundedRectangle(cornerRadius: 28)
                .fill(.ultraThinMaterial)
                .opacity(opacity)
        )
        .frame(maxWidth: 460)
    }

    // MARK: – Compact floating view

    private var compactTimer: some View {
        VStack(spacing: 6) {
            HStack(spacing: 12) {
                ringView(size: 72, strokeWidth: 5, fontSize: 18)

                VStack(spacing: 6) {
                    playPauseButton(size: 28)
                    resetButton(size: 22)
                }
            }

            HStack(spacing: 10) {
                Button {
                    compact = false
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white.opacity(0.7))

                Button {
                    pip.togglePiP()
                } label: {
                    Image(systemName: pip.isPiPActive ? "pip.exit" : "pip.enter")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white.opacity(0.7))
                .disabled(!pip.isPiPSupported)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.black.opacity(opacity))
        )
        .frame(width: 160, height: 110)
    }

    // MARK: – Shared sub-views

    private func ringView(size: CGFloat, strokeWidth: CGFloat, fontSize: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.15), lineWidth: strokeWidth)

            Circle()
                .trim(from: 0, to: timer.progress)
                .stroke(
                    timer.isFinished
                        ? Color.green
                        : LinearGradient(colors: [.cyan, .blue],
                                         startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.8), value: timer.progress)

            VStack(spacing: 2) {
                Text(timer.displayTime)
                    .font(.system(size: fontSize, weight: .bold, design: .monospaced))
                    .foregroundStyle(timer.isFinished ? .green : .white)
                if timer.isFinished {
                    Text("Done!")
                        .font(.system(size: fontSize * 0.28, weight: .semibold))
                        .foregroundStyle(.green)
                }
            }
        }
        .frame(width: size, height: size)
    }

    private var controlRow: some View {
        HStack(spacing: 20) {
            playPauseButton(size: 44)
            resetButton(size: 36)
        }
    }

    private func playPauseButton(size: CGFloat) -> some View {
        Button {
            timer.isRunning ? timer.pause() : timer.start()
        } label: {
            Image(systemName: timer.isRunning ? "pause.fill" : "play.fill")
                .font(.system(size: size * 0.5))
                .frame(width: size, height: size)
                .background(Circle().fill(Color.blue))
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }

    private func resetButton(size: CGFloat) -> some View {
        Button {
            timer.reset()
        } label: {
            Image(systemName: "arrow.counterclockwise")
                .font(.system(size: size * 0.45))
                .frame(width: size, height: size)
                .background(Circle().fill(Color.white.opacity(0.15)))
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ContentView()
        .preferredColorScheme(.dark)
}
