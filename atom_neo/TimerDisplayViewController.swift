import UIKit
import Combine

// UIKit view controller rendered inside the PiP window
final class TimerDisplayViewController: UIViewController {
    private let viewModel: TimerViewModel
    private var cancellables = Set<AnyCancellable>()

    private let timeLabel = UILabel()
    private let progressRing = CAShapeLayer()
    private let trackRing = CAShapeLayer()

    init(viewModel: TimerViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        setupRings()
        setupLabel()
        bind()
    }

    private func setupRings() {
        let size: CGFloat = 80
        let center = CGPoint(x: 90, y: 45)
        let radius: CGFloat = 30
        let path = UIBezierPath(arcCenter: center, radius: radius,
                                startAngle: -.pi / 2,
                                endAngle: 3 * .pi / 2, clockwise: true)

        trackRing.path = path.cgPath
        trackRing.fillColor = UIColor.clear.cgColor
        trackRing.strokeColor = UIColor.white.withAlphaComponent(0.2).cgColor
        trackRing.lineWidth = 4
        view.layer.addSublayer(trackRing)

        progressRing.path = path.cgPath
        progressRing.fillColor = UIColor.clear.cgColor
        progressRing.strokeColor = UIColor.cyan.cgColor
        progressRing.lineWidth = 4
        progressRing.lineCap = .round
        progressRing.strokeEnd = 0
        view.layer.addSublayer(progressRing)
    }

    private func setupLabel() {
        timeLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 22, weight: .bold)
        timeLabel.textColor = .white
        timeLabel.textAlignment = .center
        timeLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(timeLabel)
        NSLayoutConstraint.activate([
            timeLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: -20),
            timeLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    private func bind() {
        viewModel.$displayTime
            .receive(on: DispatchQueue.main)
            .sink { [weak self] t in self?.timeLabel.text = t }
            .store(in: &cancellables)

        viewModel.$progress
            .receive(on: DispatchQueue.main)
            .sink { [weak self] p in
                guard let self else { return }
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                self.progressRing.strokeEnd = CGFloat(p)
                self.progressRing.strokeColor = p >= 1.0
                    ? UIColor.green.cgColor
                    : UIColor.cyan.cgColor
                CATransaction.commit()
            }
            .store(in: &cancellables)
    }
}
