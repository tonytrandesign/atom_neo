import AVKit
import UIKit
import Combine

@MainActor
final class PiPManager: NSObject, ObservableObject {
    @Published var isPiPActive = false
    @Published var isPiPSupported = AVPictureInPictureController.isPictureInPictureSupported()

    private var pipController: AVPictureInPictureController?
    private let pipContentVC = AVPictureInPictureVideoCallViewController()
    private var timerDisplayVC: TimerDisplayViewController?
    private var observations: [NSKeyValueObservation] = []

    // A thin UIView embedded in SwiftUI so PiP has a real on-screen source view
    let anchorView = UIView()

    func setup(viewModel: TimerViewModel) {
        guard isPiPSupported else { return }

        configureAudioSession()

        let timerVC = TimerDisplayViewController(viewModel: viewModel)
        timerDisplayVC = timerVC
        pipContentVC.preferredContentSize = CGSize(width: 180, height: 90)
        pipContentVC.addChild(timerVC)
        pipContentVC.view.addSubview(timerVC.view)
        timerVC.view.frame = pipContentVC.view.bounds
        timerVC.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        timerVC.didMove(toParent: pipContentVC)

        let source = AVPictureInPictureController.ContentSource(
            activeVideoCallSourceView: anchorView,
            contentViewController: pipContentVC
        )
        let pip = AVPictureInPictureController(contentSource: source)
        pip.delegate = self
        pipController = pip

        observations.append(
            pip.observe(\.isPictureInPicturePossible, options: [.initial, .new]) { [weak self] ctrl, _ in
                _ = ctrl.isPictureInPicturePossible // silence warning
                Task { @MainActor [weak self] in
                    self?.isPiPSupported = ctrl.isPictureInPicturePossible
                }
            }
        )
    }

    func togglePiP() {
        guard let pip = pipController else { return }
        pip.isPictureInPictureActive ? pip.stopPictureInPicture() : pip.startPictureInPicture()
    }

    private func configureAudioSession() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
        try? AVAudioSession.sharedInstance().setActive(true)
    }
}

extension PiPManager: AVPictureInPictureControllerDelegate {
    nonisolated func pictureInPictureControllerWillStartPictureInPicture(_ c: AVPictureInPictureController) {
        Task { @MainActor in isPiPActive = true }
    }
    nonisolated func pictureInPictureControllerDidStopPictureInPicture(_ c: AVPictureInPictureController) {
        Task { @MainActor in isPiPActive = false }
    }
    nonisolated func pictureInPictureController(_ c: AVPictureInPictureController,
                                               failedToStartPictureInPictureWithError e: Error) {
        print("PiP failed: \(e.localizedDescription)")
    }
}
