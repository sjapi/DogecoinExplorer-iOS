//
//  TransactionInfoViewController.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 21.07.2023.
//

import UIKit

final class TransactionInfoViewController: UITableViewController {
    private let viewModel: TransactionInfoViewModel

    // MARK: - UI Elements
    private let supportView = SupportView()

    private let loader = LoaderView()

    // MARK: - Init
    init(viewModel: TransactionInfoViewModel) {
        self.viewModel = viewModel
        super.init(style: .grouped)
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    // MARK: - View Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        configureAppearance()
        configureTableView()
        bindViewState()
    }
}

// MARK: - Private Methods
private extension TransactionInfoViewController {
    func configureAppearance() {
        title = "Transaction"
        navigationItem.backButtonDisplayMode = .minimal

        supportView.addTarget(self, action: #selector(didTapSupportLabel))
    }

    func configureTableView() {
        tableView.backgroundColor = R.Colors.background
        tableView.showsVerticalScrollIndicator = false
        tableView.separatorStyle = .none
        tableView.sectionHeaderTopPadding = 0
        tableView.directionalLayoutMargins = .init(top: 0, leading: R.Spacing.small, bottom: 0, trailing: R.Spacing.small)
        tableView.register(TransactionHeaderCell.self, forCellReuseIdentifier: TransactionHeaderCell.identifier)
        tableView.register(TransactionDetailsCell.self, forCellReuseIdentifier: TransactionDetailsCell.identifier)
        tableView.register(TransactionEntryCell.self, forCellReuseIdentifier: TransactionEntryCell.identifier)
    }

    func bindViewState() {
        viewModel.observableViewState.bind { [weak self] newState in
            guard let self else { return }
            switch newState {
            case .initial:
                break
            case .copy(let text, let message):
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                UIPasteboard.general.string = text
                showToast(text: message)
            case .openBlock(let id):
                navigationController?.pushViewController(Assembly.setupBlockModule(id: id), animated: true)
            case .startLoader:
                view.isUserInteractionEnabled = false
                loader.startLoading(on: navigationController?.view ?? view)
            case .finishLoader:
                view.isUserInteractionEnabled = true
                loader.stopLoading()
            case .pushAddress(let model):
                navigationController?.pushViewController(Assembly.setupAddressInfoModule(model: model), animated: true)
            case .returnToViewedAddress:
                navigationController?.popViewController(animated: true)
            case .message(let text):
                showToast(text: text)
            }
        }
    }

    @objc func didTapSupportLabel() {
        viewModel.didTapSupportView()
    }

    func section(_ index: Int) -> TransactionInfoSection? {
        TransactionInfoSection(rawValue: index)
    }
}

// MARK: - Table View Methods
extension TransactionInfoViewController {
    override func numberOfSections(in tableView: UITableView) -> Int {
        viewModel.numberOfSections
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection index: Int) -> Int {
        // the details are one card
        if section(index) == .details {
            return viewModel.numberOfRows(in: index) > 0 ? 1 : 0
        }
        return viewModel.numberOfRows(in: index)
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch section(indexPath.section) {
        case .header:
            let cell = tableView.dequeueReusableCell(withIdentifier: TransactionHeaderCell.identifier, for: indexPath)
            if let cell = cell as? TransactionHeaderCell {
                cell.configure(header: viewModel.header)
                cell.copyHashButton.removeTarget(nil, action: nil, for: .touchUpInside)
                cell.copyHashButton.addTarget(self, action: #selector(didTapCopyHash), for: .touchUpInside)
            }
            return cell
        case .details:
            let cell = tableView.dequeueReusableCell(withIdentifier: TransactionDetailsCell.identifier, for: indexPath)
            if let cell = cell as? TransactionDetailsCell {
                let count = viewModel.numberOfRows(in: indexPath.section)
                cell.configure(rows: (0..<count).map { viewModel.detailRow(at: $0) })
                cell.onTapRow = { [weak self] row in
                    self?.viewModel.didTapCell(at: IndexPath(row: row, section: indexPath.section))
                }
            }
            return cell
        case .inputs, .outputs:
            let cell = tableView.dequeueReusableCell(withIdentifier: TransactionEntryCell.identifier, for: indexPath)
            (cell as? TransactionEntryCell)?.configure(entry: viewModel.entryRow(at: indexPath))
            return cell
        case nil:
            return UITableViewCell()
        }
    }

    override func tableView(_ tableView: UITableView, viewForHeaderInSection index: Int) -> UIView? {
        guard let title = viewModel.title(for: index) else { return nil }
        return SectionTitleView(title: title)
    }

    override func tableView(_ tableView: UITableView, heightForHeaderInSection index: Int) -> CGFloat {
        viewModel.title(for: index) == nil ? R.Spacing.small : UITableView.automaticDimension
    }

    override func tableView(_ tableView: UITableView, viewForFooterInSection index: Int) -> UIView? {
        index == viewModel.numberOfSections - 1 ? supportView : nil
    }

    override func tableView(_ tableView: UITableView, heightForFooterInSection index: Int) -> CGFloat {
        index == viewModel.numberOfSections - 1 ? UITableView.automaticDimension : .leastNonzeroMagnitude
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard [.inputs, .outputs].contains(section(indexPath.section)) else { return }
        viewModel.didTapCell(at: indexPath)
    }

    override func tableView(_ tableView: UITableView, contextMenuConfigurationForRowAt indexPath: IndexPath,
                            point: CGPoint) -> UIContextMenuConfiguration? {
        switch section(indexPath.section) {
        case .header:
            return UIContextMenuConfiguration(actionProvider: { [weak self] _ in
                UIMenu(children: [UIAction(title: "Copy hash", image: UIImage(systemName: "doc.on.doc")) { _ in
                    self?.viewModel.didTapCopyHash()
                }])
            })
        case .inputs, .outputs:
            let entry = viewModel.entryRow(at: indexPath)
            guard entry.address != nil else { return nil }
            return UIContextMenuConfiguration(actionProvider: { [weak self] _ in
                var actions = [UIAction(title: "Copy address", image: UIImage(systemName: "doc.on.doc")) { _ in
                    self?.viewModel.copyAddress(at: indexPath)
                }]
                if entry.canOpen {
                    actions.insert(UIAction(title: "Open address", image: UIImage(systemName: "arrow.right.circle")) { _ in
                        self?.viewModel.didTapCell(at: indexPath)
                    }, at: 0)
                }
                return UIMenu(children: actions)
            })
        default:
            return nil
        }
    }
}

// MARK: - Actions
@objc private extension TransactionInfoViewController {
    func didTapCopyHash() {
        viewModel.didTapCopyHash()
    }
}

/// A section title above the cards: "Inputs (2)".
private final class SectionTitleView: UIView {
    init(title: String) {
        super.init(frame: .zero)
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = title
        label.font = .dogeSans(style: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textColor = R.Colors.accent
        label.accessibilityTraits = .header
        addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: topAnchor, constant: R.Spacing.small),
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: R.Spacing.small),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -R.Spacing.small),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -R.Spacing.small)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }
}
