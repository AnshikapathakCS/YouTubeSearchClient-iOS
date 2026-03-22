# YouTubeSearchClient-iOS

## Overview

This project is an iOS client that performs YouTube video search using the `youtubei/v1/search` endpoint. The goal is to demonstrate a clean, scalable networking layer using Swift Concurrency (`async/await`) and robust JSON parsing.

## Approach

* Built a modular networking layer using `URLSession`
* Used `async/await` for clear and maintainable asynchronous code
* Parsed deeply nested JSON responses using `Codable`
* Applied separation of concerns (networking, models, service layer)

## Features

* Search videos using a query
* Async/await-based API handling
* Defensive parsing to handle inconsistent API responses
* Error handling for network and decoding failures

## Limitations

* Uses an undocumented internal API (not stable)
* No pagination or caching implemented
* Response structure may change without notice

## Improvements (If extended)

* Integrate official YouTube Data API
* Add pagination and caching
* Introduce unit tests
* Improve UI/UX for better user experience

## How to Run

1. Clone the repository
2. Open in Xcode
3. Run on simulator or device

## Notes

This project is intended to demonstrate engineering approach, code structure, and handling of unreliable APIs rather than production readiness.
