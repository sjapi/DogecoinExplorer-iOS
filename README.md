# Dogecoin Explorer

iOS app to look up addresses and transactions in the Dogecoin network, and to keep favourite addresses for quick access.

![Platform iOS](https://img.shields.io/badge/platform-iOS%2017+-blue.svg)
![Swift](https://img.shields.io/badge/-Swift-orange.svg)
![UIKit](https://img.shields.io/badge/-UIKit-purple.svg)
![Dogecoin](https://img.shields.io/badge/-Dogecoin-yellow.svg)

<img src="Screenshots/1.png" width="200"> <img src="Screenshots/2.png" width="200"> <img src="Screenshots/3.png" width="200"> <img src="Screenshots/4.PNG" width="200">

## Second life

I wrote this app in 2023, and then it stopped working: the dogechain.info API moved.
In December 2026 it got a second life:

- it uses the new [dogechain.com](https://dogechain.com/developers/api) API, v3: one request for an address page, one per transaction for its details
- all network calls go through [Gabriel](https://github.com/sjapi/Gabriel), my open source HTTP client on curl and OpenSSL, instead of URLSession
- the unit tests run again, with new tests for the network layer and a live test against the real API
- the minimum version is iOS 17
- a review of the 2023 code and its fixes, each one test first: Swift 6 with strict concurrency, Core Data on the
  main queue with a migrated model, exact amounts with `Decimal`, paging without duplicates, requests cancelled
  when a screen closes, Base58Check address validation, and tests for the view models

## Features

- Track addresses, with a portfolio total in DOGE and USD and a balance history chart for each address
- One search field for an address, a transaction or a block, plus a QR scanner
- Transaction screen with direction, confirmations, fee and the viewed address's inputs and outputs highlighted
- Block screen with miner, neighbouring blocks and the block's transactions
- Network tab: newest blocks, mempool, fees, supply, the rich list and Swift Charts of price, hashrate and more
- QR code of an address to share
- Home Screen and Lock Screen widgets with the DOGE price and the portfolio

## Under the hood

- MVVM architecture
- Swift 6 with strict concurrency
- Parallel network calls with Swift concurrency, a few at a time
- Networking with [Gabriel](https://github.com/sjapi/Gabriel): open source from the request down to the TLS handshake
- CoreData, shared with the widgets through an App Group
- Swift Charts and WidgetKit
- No storyboards
- Unit tests

## Build

Gabriel is used as a local package, so clone it next to this repository and build its dependencies once:

```sh
git clone https://github.com/sjapi/Gabriel.git
cd Gabriel
git submodule update --init --depth 1 Vendor/curl Vendor/openssl
brew install cmake
scripts/build-deps.sh
cd ..
git clone https://github.com/sjapi/DogecoinExplorer-iOS.git
open DogecoinExplorer-iOS/DogecoinExplorer.xcodeproj
```

Tests:

```sh
xcodebuild test -project DogecoinExplorer.xcodeproj -scheme DogecoinExplorer \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

The tests never touch the network or the addresses saved in the app. The one test against the real
dogechain.com API runs only when asked: `DOGE_LIVE=1` in the scheme, or `TEST_RUNNER_DOGE_LIVE=1` in front of
`xcodebuild` (xcodebuild passes on variables prefixed with `TEST_RUNNER_`).

### URLSession vs Gabriel benchmark

`BenchmarkTests` compares the two clients on the same requests and prints `BENCH` lines. Run it in Release,
so Gabriel is optimized like URLSession is:

```sh
# against dogechain.com
TEST_RUNNER_BENCH_REMOTE=1 xcodebuild test -project DogecoinExplorer.xcodeproj -scheme DogecoinExplorer \
  -configuration Release ENABLE_TESTABILITY=YES ONLY_ACTIVE_ARCH=YES \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:DogecoinExplorerUnitTests/BenchmarkTests/testRemote

# against a local server: python3 Benchmarks/server.py, then
TEST_RUNNER_BENCH_LOCAL=http://localhost:8099 xcodebuild test ...same options... \
  -only-testing:DogecoinExplorerUnitTests/BenchmarkTests/testLocal
```

On a device, start the server with `python3 Benchmarks/server.py 8099 0.0.0.0` and use `http://<mac>.local:8099`.

###### Font: [Doge Sans](https://github.com/sebastiangraz/dogesans)
