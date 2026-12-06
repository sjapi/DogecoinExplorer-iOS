//
//  QRScannerViewController.swift
//  DogecoinExplorer
//

import AVFoundation
import UIKit

/// The camera looking for a QR code of an address; a clear message when there is no camera or no permission.
final class QRScannerViewController: UIViewController {
    private let viewModel: QRScannerViewModel
    /// Called with the address after the scanner closed.
    var onFound: ((String) -> Void)?

    private let session = CaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?

    // MARK: - UI Elements
    private let frameView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.layer.borderColor = R.Colors.accent.cgColor
        view.layer.borderWidth = 3
        view.layer.cornerRadius = R.Layout.cornerRadius
        view.isHidden = true
        view.isAccessibilityElement = false
        return view
    }()

    private let hintLabel: UILabel = {
        let label = UILabel()
        label.text = "Point the camera at a QR code of a Dogecoin address"
        return label
    }()

    private let messageIcon: UIImageView = {
        let imageView = UIImageView()
        imageView.tintColor = R.Colors.accent
        imageView.preferredSymbolConfiguration = .init(pointSize: 48)
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private let messageLabel = UILabel()

    private lazy var settingsButton: UIButton = {
        var configuration = UIButton.Configuration.filled()
        configuration.title = "Open Settings"
        configuration.baseBackgroundColor = R.Colors.accent
        configuration.baseForegroundColor = .black
        configuration.background.cornerRadius = R.Layout.cornerRadius
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 16, leading: 20, bottom: 16, trailing: 20)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .dogeSans(style: .body)
            return outgoing
        }
        let button = UIButton(configuration: configuration)
        button.isHidden = true
        button.addAction(UIAction { _ in
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }, for: .touchUpInside)
        return button
    }()

    private lazy var messageStack = UIStackView(arrangedSubviews: [messageIcon, messageLabel, settingsButton])

    // MARK: - Init
    init(viewModel: QRScannerViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    // MARK: - View Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        configureAppearance()
        bindStates()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if case .initial = viewModel.observableViewState.value {
            viewModel.start()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        session.stop()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }
}

// MARK: - Private Methods
private extension QRScannerViewController {
    func configureAppearance() {
        title = "Scan QR code"
        view.backgroundColor = R.Colors.background
        let close = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        close.accessibilityLabel = "Close"
        navigationItem.leftBarButtonItem = close

        [hintLabel, messageLabel].forEach {
            $0.font = .dogeSans(style: .body)
            $0.adjustsFontForContentSizeCategory = true
            $0.textColor = .white
            $0.textAlignment = .center
            $0.numberOfLines = 0
        }
        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        hintLabel.isHidden = true

        messageStack.translatesAutoresizingMaskIntoConstraints = false
        messageStack.axis = .vertical
        messageStack.alignment = .center
        messageStack.spacing = R.Spacing.medium
        messageStack.isHidden = true

        [frameView, hintLabel, messageStack].forEach { view.addSubview($0) }
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            frameView.centerXAnchor.constraint(equalTo: guide.centerXAnchor),
            frameView.centerYAnchor.constraint(equalTo: guide.centerYAnchor, constant: -40),
            frameView.widthAnchor.constraint(equalTo: guide.widthAnchor, multiplier: 0.7),
            frameView.heightAnchor.constraint(equalTo: frameView.widthAnchor),

            hintLabel.topAnchor.constraint(equalTo: frameView.bottomAnchor, constant: R.Spacing.medium),
            hintLabel.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: R.Spacing.medium),
            hintLabel.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -R.Spacing.medium),

            messageStack.centerYAnchor.constraint(equalTo: guide.centerYAnchor),
            messageStack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: R.Spacing.medium),
            messageStack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -R.Spacing.medium),
            messageStack.topAnchor.constraint(greaterThanOrEqualTo: guide.topAnchor, constant: R.Spacing.medium)
        ])
    }

    func bindStates() {
        viewModel.observableViewState.bind { [weak self] state in
            guard let self else { return }
            switch state {
            case .initial:
                break
            case .scanning:
                startCamera()
            case .unavailable(let message):
                showMessage(message, systemImage: "camera.metering.unknown", offersSettings: false)
            case .denied(let message):
                showMessage(message, systemImage: "lock.circle", offersSettings: true)
            case .invalidCode(let message):
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                showToast(text: message)
            case .found(let address):
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                session.stop()
                let onFound = onFound
                dismiss(animated: true) { onFound?(address) }
            }
        }
    }

    func showMessage(_ message: String, systemImage: String, offersSettings: Bool) {
        messageLabel.text = message
        messageIcon.image = UIImage(systemName: systemImage)
        settingsButton.isHidden = !offersSettings
        messageStack.isHidden = false
        frameView.isHidden = true
        hintLabel.isHidden = true
        UIAccessibility.post(notification: .screenChanged, argument: messageLabel)
    }

    func startCamera() {
        let layer = session.makePreviewLayer { [weak self] code in
            self?.viewModel.didScan(code: code)
        }
        guard let layer else {
            showMessage("The camera could not be started.", systemImage: "camera.metering.unknown", offersSettings: false)
            return
        }
        layer.frame = view.bounds
        view.layer.insertSublayer(layer, at: 0)
        previewLayer = layer
        frameView.isHidden = false
        hintLabel.isHidden = false
        session.start()
    }
}

// MARK: - Capture
/// The capture session; started and stopped off the main thread, as AVFoundation asks.
private final class CaptureSession: NSObject, AVCaptureMetadataOutputObjectsDelegate, @unchecked Sendable {
    private let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "qr.scanner.session")
    private var onCode: (@MainActor (String) -> Void)?

    @MainActor
    func makePreviewLayer(onCode: @escaping @MainActor (String) -> Void) -> AVCaptureVideoPreviewLayer? {
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return nil }
        let output = AVCaptureMetadataOutput()
        session.addInput(input)
        guard session.canAddOutput(output) else { return nil }
        session.addOutput(output)
        output.setMetadataObjectsDelegate(self, queue: .main)
        output.metadataObjectTypes = [.qr]
        self.onCode = onCode
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        return layer
    }

    func start() {
        queue.async { [session] in
            if !session.isRunning { session.startRunning() }
        }
    }

    func stop() {
        queue.async { [session] in
            if session.isRunning { session.stopRunning() }
        }
    }

    nonisolated func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject],
                                    from connection: AVCaptureConnection) {
        let codes = metadataObjects.compactMap { ($0 as? AVMetadataMachineReadableCodeObject)?.stringValue }
        MainActor.assumeIsolated {
            codes.forEach { onCode?($0) }
        }
    }
}
