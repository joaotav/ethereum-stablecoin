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

import { SafeMath } from "@openzeppelin/contracts/math/SafeMath.sol";
import { FiatTokenV1Demo } from "../FiatTokenV1Demo.sol";
import { FiatTokenProxy } from "../../v1/FiatTokenProxy.sol";
import { V1DemoUpgraderHelper } from "./helpers/V1DemoUpgraderHelper.sol";
import { AbstractDemoUpgrader } from "./AbstractDemoUpgrader.sol";

/**
 * @title V1Demo Upgrader
 * @notice Performs FiatToken v1Demo example upgrade, and runs a basic sanity test
 * in a single atomic transaction, rolling back if any issues are found. By performing
 * the upgrade atomically, it ensures that there is no disruption of service if the
 * upgrade is not successful for some unforeseen circumstances.
 * @dev Read doc/v2.2_upgrade.md
 */
contract V1DemoUpgrader is AbstractDemoUpgrader {
    using SafeMath for uint256;

    struct FiatTokenMetadata {
        string name;
        string symbol;
        uint8 decimals;
        string currency;
        address masterMinter;
        address owner;
        address pauser;
        address blacklister;
        bool paused;
        uint256 totalSupply;
    }

    string private _newVersion;

    /**
     * @notice Constructor
     * @param proxy             FiatTokenProxy contract
     * @param implementation    FiatTokenV1Demo implementation contract
     * @param newProxyAdmin     Grantee of proxy admin role after upgrade
     * @param newVersion        A string representing the new contract version
     */
    constructor(
        FiatTokenProxy proxy,
        FiatTokenV1Demo implementation,
        address newProxyAdmin,
        string memory newVersion
    )
        public
        AbstractDemoUpgrader(proxy, address(implementation), newProxyAdmin)
    {
        _newVersion = newVersion;
        _helper = new V1DemoUpgraderHelper(address(proxy));
    }

    /**
     * @notice The string representation of the contract's new version
     * @return New version
     */
    function newVersion() external view returns (string memory) {
        return _newVersion;
    }

    /**
     * @notice Upgrade, transfer proxy admin role to a given address, run a
     * sanity test, and tear down the upgrader contract, in a single atomic
     * transaction. It rolls back if there is an error.
     */
    function upgrade() external onlyOwner {
        // The helper needs to be used to read contract state because
        // AdminUpgradeabilityProxy does not allow the proxy admin to make
        // proxy calls.
        V1DemoUpgraderHelper v1DemoHelper = V1DemoUpgraderHelper(
            address(_helper)
        );

        // Check that this contract sufficient funds to run the tests
        uint256 contractBal = v1DemoHelper.balanceOf(address(this));
        require(contractBal >= 2e5, "V1DemoUpgrader: 0.2 FiatToken needed");

        uint256 callerBal = v1DemoHelper.balanceOf(msg.sender);

        // Read and keep original contract metadata
        FiatTokenMetadata memory originalMetadata = FiatTokenMetadata(
            v1DemoHelper.name(),
            v1DemoHelper.symbol(),
            v1DemoHelper.decimals(),
            v1DemoHelper.currency(),
            v1DemoHelper.masterMinter(),
            v1DemoHelper.fiatTokenOwner(),
            v1DemoHelper.pauser(),
            v1DemoHelper.blacklister(),
            v1DemoHelper.paused(),
            v1DemoHelper.totalSupply()
        );

        // Change implementation contract address
        _proxy.upgradeTo(_implementation);

        // Transfer proxy admin role
        _proxy.changeAdmin(_newProxyAdmin);

        // Initialize V1Demo contract
        FiatTokenV1Demo fiatTokenV1Demo = FiatTokenV1Demo(address(_proxy));
        fiatTokenV1Demo.initializeV1Demo(_newVersion);

        // Sanity test
        // Check metadata
        FiatTokenMetadata memory upgradedMetadata = FiatTokenMetadata(
            fiatTokenV1Demo.name(),
            fiatTokenV1Demo.symbol(),
            fiatTokenV1Demo.decimals(),
            fiatTokenV1Demo.currency(),
            fiatTokenV1Demo.masterMinter(),
            fiatTokenV1Demo.owner(),
            fiatTokenV1Demo.pauser(),
            fiatTokenV1Demo.blacklister(),
            fiatTokenV1Demo.paused(),
            fiatTokenV1Demo.totalSupply()
        );

        require(
            keccak256(bytes(fiatTokenV1Demo.version())) ==
                keccak256(bytes(_newVersion)),
            "V1DemoUpgrader: version not updated"
        );

        require(
            checkFiatTokenMetadataEqual(originalMetadata, upgradedMetadata),
            "V1DemoUpgrader: metadata test failed"
        );

        // Test balanceOf
        require(
            fiatTokenV1Demo.balanceOf(address(this)) == contractBal,
            "V1DemoUpgrader: balanceOf test failed"
        );

        // Test transfer
        require(
            fiatTokenV1Demo.transfer(msg.sender, 1e5) &&
                fiatTokenV1Demo.balanceOf(msg.sender) == callerBal.add(1e5) &&
                fiatTokenV1Demo.balanceOf(address(this)) ==
                contractBal.sub(1e5),
            "V1DemoUpgrader: transfer test failed"
        );

        // Test approve/transferFrom
        require(
            fiatTokenV1Demo.approve(address(v1DemoHelper), 1e5) &&
                fiatTokenV1Demo.allowance(
                    address(this),
                    address(v1DemoHelper)
                ) ==
                1e5 &&
                v1DemoHelper.transferFrom(address(this), msg.sender, 1e5) &&
                fiatTokenV1Demo.allowance(address(this), msg.sender) == 0 &&
                fiatTokenV1Demo.balanceOf(msg.sender) == callerBal.add(2e5) &&
                fiatTokenV1Demo.balanceOf(address(this)) ==
                contractBal.sub(2e5),
            "V1DemoUpgrader: approve/transferFrom test failed"
        );

        // Transfer any remaining FiatToken to the caller
        withdrawFiatToken();

        // Tear down
        tearDown();
    }

    /**
     * @dev Checks whether two FiatTokenMetadata are equal.
     * @return true if the two metadata are equal, false otherwise.
     */
    function checkFiatTokenMetadataEqual(
        FiatTokenMetadata memory a,
        FiatTokenMetadata memory b
    ) private pure returns (bool) {
        return
            keccak256(bytes(a.name)) == keccak256(bytes(b.name)) &&
            keccak256(bytes(a.symbol)) == keccak256(bytes(b.symbol)) &&
            a.decimals == b.decimals &&
            keccak256(bytes(a.currency)) == keccak256(bytes(b.currency)) &&
            a.masterMinter == b.masterMinter &&
            a.owner == b.owner &&
            a.pauser == b.pauser &&
            a.blacklister == b.blacklister &&
            a.paused == b.paused &&
            a.totalSupply == b.totalSupply;
    }
}
