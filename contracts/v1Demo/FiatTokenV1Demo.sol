/**
 * Copyright 2023 Circle Internet Group, Inc. All rights reserved.
 *
 * SPDX-License-Identifier: Apache-2.0
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

pragma solidity 0.6.12;

//
import { FiatTokenV1 } from "../v1/FiatTokenV1.sol";

/**
 * @title FiatTokenV1Upgraded
 * @dev ERC20 Token backed by fiat reserves
 */

// Inherit storage slots and functionality from previous contract version
contract FiatTokenV1Demo is FiatTokenV1 {
    // New state variables must be added AFTER all existing V1 variables
    // to avoid storage collisions
    string internal _version; // New variable
    uint8 internal _initializedVersion; // New variable

    /**
     * @notice Returns the version of the contract
     * @return Version string
     */
    function version() external view returns (string memory) {
        return _version;
    }

    /**
     * @notice Initialize v1Upgraded
     */
    function initializeV1Demo(string calldata newVersion) external {
        require(initialized && _initializedVersion == 0);
        _version = newVersion;
        _initializedVersion = 1; // Was previously 0, we just declared _initializedVersion
    }
}
