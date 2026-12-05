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
        title = "Transaction info"
        
        supportView.addTarget(self, action: #selector(didTapSupportLabel))
    }
    
    func configureTableView() {
        tableView.backgroundColor = R.Colors.background
        tableView.showsVerticalScrollIndicator = false
        tableView.register(TransactionDetailCell.self, forCellReuseIdentifier: TransactionDetailCell.identifier)
        tableView.register(TransactionInOutputCell.self, forCellReuseIdentifier: TransactionInOutputCell.identifier)
    }
    
    func bindViewState() {
        viewModel.observableViewState.bind { [weak self] newState in
            guard let self else { return }
            switch newState {
            case .initial:
                break
            case .copyAddress(let address):
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                
                UIPasteboard.general.string = address
                
                self.showToast(text: "The address was successfully copied")
            }
        }
    }
    
    @objc func didTapSupportLabel() {
        viewModel.didTapSupportView()
    }
}
 
// MARK: - Table View Methods
extension TransactionInfoViewController {
    override func numberOfSections(in tableView: UITableView) -> Int {
        return viewModel.numberOfSections
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.getNumberOfItems(in: section)
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch indexPath.section {
        case 0:
            guard let cell = tableView.dequeueReusableCell(withIdentifier: TransactionDetailCell.identifier, for: indexPath) as? TransactionDetailCell else {
                return UITableViewCell()
            }
            let (title, value) = viewModel.configureDetailCell(at: indexPath)
            cell.configure(title: title, value: value)
            return cell
        case 1:
            guard let cell = tableView.dequeueReusableCell(withIdentifier: TransactionInOutputCell.identifier, for: indexPath) as? TransactionInOutputCell else {
                return UITableViewCell()
            }
            let (addressFrom, amount) = viewModel.configureInputCell(at: indexPath)
            cell.configure(isOutput: false, address: addressFrom, amount: amount)
            return cell
        case 2:
            guard let cell = tableView.dequeueReusableCell(withIdentifier: TransactionInOutputCell.identifier, for: indexPath) as? TransactionInOutputCell else {
                return UITableViewCell()
            }
            let (addressTo, amount) = viewModel.configureOutputCell(at: indexPath)
            cell.configure(isOutput: true, address: addressTo, amount: amount)
            return cell
        default:
            return UITableViewCell()
        }
    }
    
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return viewModel.getTitle(for: section)
    }
    
    override func tableView(_ tableView: UITableView, willDisplayHeaderView view: UIView, forSection section: Int) {
        guard let view = view as? UITableViewHeaderFooterView else { return }
        var contentConfiguration = view.defaultContentConfiguration()
        contentConfiguration.text = viewModel.getTitle(for: section)
        contentConfiguration.textProperties.font = .dogeSans(style: .largeTitle)
        contentConfiguration.textProperties.color = R.Colors.accent
        view.contentConfiguration = contentConfiguration
    }
    
    override func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        return section == viewModel.numberOfSections - 1 ? supportView : nil
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        viewModel.didTapCell(at: indexPath)
    }
}
