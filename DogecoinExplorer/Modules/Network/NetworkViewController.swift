//
//  NetworkViewController.swift
//  DogecoinExplorer
//

import UIKit

final class NetworkViewController: UIViewController {
    let viewModel: NetworkViewModel

    // MARK: - Init
    init(viewModel: NetworkViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    // MARK: - View Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = viewModel.title
        view.backgroundColor = R.Colors.background
        navigationItem.backButtonDisplayMode = .minimal
        viewModel.viewDidLoad()
    }
}
