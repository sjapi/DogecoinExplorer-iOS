//
//  UIViewController+TextFieldAlert.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 18.07.2023.
//

import UIKit

extension UIViewController {
    func presentTextFieldAlert(
        title: String?,
        message: String? = nil,
        placeHolder: String? = nil,
        textFieldText: String? = nil,
        completion: @escaping (String?) -> Void
    ) {
        let alert = makeTextFieldAlert(
            title: title,
            message: message,
            placeHolder: placeHolder,
            textFieldText: textFieldText,
            completion: completion
        )
        present(alert, animated: true)
    }
    
    func makeTextFieldAlert(
        title: String?,
        message: String? = nil,
        placeHolder: String? = nil,
        textFieldText: String? = nil,
        completion: @escaping (String?) -> Void
    ) -> UIAlertController {
        let renameAlert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        renameAlert.addTextField { textField in
            textField.placeholder = placeHolder
            textField.text = textFieldText
        }
        renameAlert.addAction(.init(title: "Cancel", style: .cancel))
        renameAlert.addAction(.init(title: "Confirm", style: .default) { [weak renameAlert] _ in
            let text = renameAlert?.textFields?.first?.text
            completion(text)
        })
        return renameAlert
    }
}
