//
//  NetworkError.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 20.07.2023.
//

import Foundation

enum NetworkError: Error, Equatable {
    case invalidURL
    case noConnection
    case timeout
    case api(message: String)
    case httpError(statusCode: Int)
    case decodeError
    case badServerResponse
    
    var description: String {
        switch self {
        case .invalidURL:
            return "Invalid URL :/"
        case .httpError(let statusCode):
            return statusCode == 404 ? "Address not found" : "Http error status code: \(statusCode)"
        case .noConnection:
            return "No internet connection"
        case .timeout:
            return "The server takes too long to answer"
        case .api(let message):
            return message
        case .decodeError:
            fallthrough
        case .badServerResponse:
            return "Something went wrong :/"
        }
    }
}
