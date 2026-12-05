//
//  CoreDataManagerUnitTests.swift
//  DogeExplorerAppUnitTests
//
//  Created by Arseniy Zolotarev on 27.04.2023.
//

import XCTest
@testable import DogecoinExplorer

final class CoreDataManagerUnitTests: XCTestCase {
    var sut: CoreDataStorageManager!
    
    override func setUpWithError() throws {
        // an in-memory store: the tests never touch the addresses saved by the app
        sut = CoreDataStorageManager(container: CoreDataStorageManager.makeContainer(inMemory: true))
    }
    
    override func tearDownWithError() throws {
        sut = nil
    }
    
    // MARK: - Tests
    func testAddNewTrackedAddress() throws {
        // Given
        let address = "DQL55LjFkYagcCdx9HXztYAepcXY3jb6Wa"
        let name = "Andrew"
        
        // When
        try sut.addNewAddress(address: address, name: name)
        let addresses = sut.trackedAddresses
        
        // Then
        XCTAssertEqual(addresses.count, 1)
        XCTAssertEqual(addresses.first?.address, address)
        XCTAssertEqual(addresses.first?.name, name)
    }
    
    func testGetAllTrackedAddresses() throws {
        // Given
        let address1 = "DQL55LjFkYagcCdx9HXztYAepcXY3jb6Wa"
        let name1 = "Andrew"
        try sut.addNewAddress(address: address1, name: name1)
        
        let address2 = "9wYpKfWNaWFtZ3KCqgoZM5AyYCz7S7juLV"
        let name2 = "Pablo"
        try sut.addNewAddress(address: address2, name: name2)
        
        // When
        let addresses = sut.trackedAddresses
        
        // Then
        XCTAssertEqual(addresses.count, 2)
    }
    
    func testDeleteTracking() throws {
        // Given
        let address1 = "DQL55LjFkYagcCdx9HXztYAepcXY3jb6Wa"
        let name1 = "Andrew"
        try sut.addNewAddress(address: address1, name: name1)
        
        let address2 = "9wYpKfWNaWFtZ3KCqgoZM5AyYCz7S7juLV"
        let name2 = "Pable"
        try sut.addNewAddress(address: address2, name: name2)
        
        // When
        try sut.deleteAddress(address1)
        let addresses = sut.trackedAddresses
        
        // Then
        XCTAssertEqual(addresses.count, 1)
        XCTAssertEqual(addresses[0].address, address2)
        XCTAssertEqual(addresses[0].name, name2)
    }
    
    func testRenameAddress() throws {
        // Given
        let address = "DQL55LjFkYagcCdx9HXztYAepcXY3jb6Wa"
        let name = "Andrew"
        let newName = "Andrej"
        try sut.addNewAddress(address: address, name: name)
        
        // When
        try sut.renameAddress(address, newName: newName)
        let addresses = sut.trackedAddresses
        
        // Then
        XCTAssertEqual(addresses.count, 1)
        XCTAssertEqual(addresses[0].address, address)
        XCTAssertEqual(addresses[0].name, newName)
    }
    
    func testGetTrackingName() throws {
        // Given
        let address = "DQL55LjFkYagcCdx9HXztYAepcXY3jb6Wa"
        let name = "Andrew"
        try sut.addNewAddress(address: address, name: name)
        
        // When
        let trackingName = sut.getName(for: address)
        
        // Then
        XCTAssertEqual(name, trackingName)
    }
    
    // MARK: - Duplicates
    func testAddingTheSameAddressTwiceKeepsOneEntry() throws {
        let address = "DQL55LjFkYagcCdx9HXztYAepcXY3jb6Wa"
        try sut.addNewAddress(address: address, name: "Andrew")
        try sut.addNewAddress(address: address, name: "Andrej")
        
        XCTAssertEqual(sut.trackedAddresses, [TrackedAddress(address: address, name: "Andrej")])
    }
}
