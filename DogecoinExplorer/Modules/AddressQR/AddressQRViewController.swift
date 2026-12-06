//
//  AddressQRViewController.swift
//  DogecoinExplorer
//

import UIKit

/// A sheet with a large QR code of an address, the address, and copy and share.
final class AddressQRViewController: UIViewController {
    private let viewModel: AddressQRViewModel

    // MARK: - UI Elements
    private let containerStack: ScrollableStackView = {
        let stack = ScrollableStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = R.Spacing.medium
        stack.showsVerticalScrollIndicator = false
        return stack
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Receive DOGE"
        label.font = .dogeSans(style: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = R.Colors.accent
        label.textAlignment = .center
        label.numberOfLines = 0
        label.accessibilityTraits = .header
        return label
    }()

    /// White around the code: scanners need the quiet zone.
    private let codeCard: UIView = {
        let view = UIView()
        view.backgroundColor = .white
        view.layer.cornerRadius = R.Layout.cornerRadius
        return view
    }()

    private let codeImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFit
        imageView.layer.magnificationFilter = .nearest
        imageView.isAccessibilityElement = true
        imageView.accessibilityLabel = "QR code of the address"
        return imageView
    }()

    private let addressLabel: UILabel = {
        let label = UILabel()
        label.font = .dogeSans(style: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 0
        label.lineBreakMode = .byCharWrapping
        return label
    }()

    private lazy var copyButton = makeButton(title: "Copy", systemImage: "doc.on.doc", label: "Copy address", filled: true)

    private lazy var shareButton = makeButton(title: "Share", systemImage: "square.and.arrow.up", label: "Share address", filled: false)

    // MARK: - Init
    init(viewModel: AddressQRViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    // MARK: - View Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = R.Colors.background
        configureLayout()
        bindStates()
        addressLabel.text = viewModel.address
        codeImageView.image = viewModel.qrImage(side: 600)
    }
}

// MARK: - Private Methods
private extension AddressQRViewController {
    func configureLayout() {
        codeCard.addSubview(codeImageView)
        NSLayoutConstraint.activate([
            codeImageView.topAnchor.constraint(equalTo: codeCard.topAnchor, constant: R.Spacing.medium),
            codeImageView.bottomAnchor.constraint(equalTo: codeCard.bottomAnchor, constant: -R.Spacing.medium),
            codeImageView.centerXAnchor.constraint(equalTo: codeCard.centerXAnchor),
            codeImageView.leadingAnchor.constraint(greaterThanOrEqualTo: codeCard.leadingAnchor, constant: R.Spacing.medium),
            codeImageView.widthAnchor.constraint(equalTo: codeImageView.heightAnchor),
            codeImageView.widthAnchor.constraint(lessThanOrEqualToConstant: 280)
        ])
        let preferredWidth = codeImageView.widthAnchor.constraint(equalToConstant: 280)
        preferredWidth.priority = .defaultHigh
        preferredWidth.isActive = true

        let buttons = UIStackView(arrangedSubviews: [copyButton, shareButton])
        buttons.spacing = R.Spacing.small
        buttons.distribution = .fillEqually
        // large text: one button a row
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: AddressQRViewController, _) in
            buttons.axis = self.traitCollection.preferredContentSizeCategory.isAccessibilityCategory ? .vertical : .horizontal
        }
        buttons.axis = traitCollection.preferredContentSizeCategory.isAccessibilityCategory ? .vertical : .horizontal

        view.addSubview(containerStack)
        NSLayoutConstraint.activate([
            containerStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: R.Spacing.medium),
            containerStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: R.Spacing.medium),
            containerStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -R.Spacing.medium),
            containerStack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
        [titleLabel, codeCard, addressLabel, buttons].forEach { containerStack.addArrangedSubview($0) }

        copyButton.addAction(UIAction { [weak self] _ in self?.viewModel.didTapCopy() }, for: .touchUpInside)
        shareButton.addAction(UIAction { [weak self] _ in self?.viewModel.didTapShare() }, for: .touchUpInside)
    }

    func bindStates() {
        viewModel.observableViewState.bind { [weak self] state in
            guard let self else { return }
            switch state {
            case .initial:
                break
            case .copy(let text):
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                UIPasteboard.general.string = text
                showToast(text: "The address was copied")
            case .share(let items):
                let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
                activity.popoverPresentationController?.sourceView = shareButton
                present(activity, animated: true)
            }
        }
    }

    func makeButton(title: String, systemImage: String, label: String, filled: Bool) -> UIButton {
        var configuration = filled ? UIButton.Configuration.filled() : UIButton.Configuration.gray()
        configuration.title = title
        configuration.image = UIImage(systemName: systemImage)
        configuration.imagePadding = 6
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 16, leading: 10, bottom: 16, trailing: 10)
        configuration.background.cornerRadius = R.Layout.cornerRadius
        configuration.baseBackgroundColor = filled ? R.Colors.accent : R.Colors.elementBackground
        configuration.baseForegroundColor = filled ? .black : .white
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .dogeSans(style: .body)
            return outgoing
        }
        let button = UIButton(configuration: configuration)
        button.accessibilityLabel = label
        return button
    }
}
