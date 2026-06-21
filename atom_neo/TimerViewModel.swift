import Foundation
import Combine

class TimerViewModel: ObservableObject {
    @Published var timeRemaining: TimeInterval = 5 * 60
    @Published var isRunning = false
    @Published var isFinished = false

    let totalTime: TimeInterval = 5 * 60
    private var cancellable: AnyCancellable?

    var displayTime: String {
        let m = Int(timeRemaining) / 60
        let s = Int(timeRemaining) % 60
        return String(format: "%02d:%02d", m, s)
    }

    var progress: Double {
        totalTime > 0 ? 1.0 - (timeRemaining / totalTime) : 1.0
    }

    func start() {
        guard !isRunning else { return }
        if isFinished { reset() }
        isRunning = true
        cancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.tick() }
    }

    func pause() {
        isRunning = false
        cancellable?.cancel()
        cancellable = nil
    }

    func reset() {
        pause()
        timeRemaining = totalTime
        isFinished = false
    }

    private func tick() {
        if timeRemaining > 0 {
            timeRemaining -= 1
        } else {
            isFinished = true
            pause()
        }
    }
}
