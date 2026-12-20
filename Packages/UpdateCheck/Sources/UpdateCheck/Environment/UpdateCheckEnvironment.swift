// MIT License
//
// Copyright (c) 2026 Otávio Cordeiro
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import MicroClient
import MicroContainer
import UpdateCheckNetworkService
import UpdateCheckRepository

struct UpdateCheckEnvironment {

    // MARK: - Properties

    var viewModelFactory: ViewModelFactory {
        container.resolve()
    }

    private let container = DependencyContainer()

    // MARK: - Lifecycle

    init(
        networkClient: NetworkClientProtocol,
        currentVersion: String
    ) {
        self.init(
            networkServiceFactory: UpdateCheckNetworkServiceFactory(),
            repositoryFactory: UpdateCheckRepositoryFactory(),
            networkClient: networkClient,
            currentVersion: currentVersion
        )
    }

    init(
        networkServiceFactory: UpdateCheckNetworkServiceFactoryProtocol,
        repositoryFactory: UpdateCheckRepositoryFactoryProtocol,
        networkClient: NetworkClientProtocol,
        currentVersion: String
    ) {
        container.register(
            type: NetworkClientProtocol.self,
            allocation: .dynamic
        ) { _ in
            networkClient
        }

        container.register(
            type: ViewModelFactory.self,
            allocation: .static
        ) { container in
            ViewModelFactory(
                container: container
            )
        }

        container.register(
            type: (any UpdateCheckNetworkServiceProtocol).self,
            allocation: .dynamic
        ) { container in
            networkServiceFactory
                .makeUpdateCheckNetworkService(
                    networkClient: container.resolve()
                )
        }

        container.register(
            type: (any UpdateCheckRepositoryProtocol).self,
            allocation: .static
        ) { container in
            repositoryFactory
                .makeUpdateCheckRepository(
                    networkService: container.resolve(),
                    currentVersion: currentVersion
                )
        }
    }
}
