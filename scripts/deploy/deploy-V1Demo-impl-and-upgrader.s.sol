/**
 * Copyright 2024 Circle Internet Group, Inc. All rights reserved.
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

import "forge-std/console.sol"; // solhint-disable no-global-import, no-console
import { Script } from "forge-std/Script.sol";
import { ScriptUtils } from "./ScriptUtils.sol";
import { DeployImplDemo } from "./DeployImplDemo.sol";
import { FiatTokenProxy } from "../../contracts/v1/FiatTokenProxy.sol";
import { FiatTokenV1Demo } from "../../contracts/v1Demo/FiatTokenV1Demo.sol";
import {
    V1DemoUpgrader
} from "../../contracts/v1Demo/upgrader/V1DemoUpgrader.sol";

/**
 * A utility script to deploy the latest fiat token implementation and
 * an upgrader contract that updates fiat token use the latest implementation
 */
contract DeployImplAndUpgrader is Script, DeployImplDemo, ScriptUtils {
    string private newTokenVersion;
    address private impl;
    address payable private proxyContractAddress;
    address private proxyAdmin;

    uint256 private deployerPrivateKey;

    /**
     * @notice initialize variables from environment
     */
    function setUp() public {
        impl = vm.envOr("FIAT_TOKEN_IMPLEMENTATION_ADDRESS", address(0));

        // Usually this is retrieved from the .env file like in the line below
        newTokenVersion = "V1Demo";
        // newTokenSymbol = vm.envString("TOKEN_SYMBOL");

        proxyContractAddress = payable(
            vm.envAddress("FIAT_TOKEN_PROXY_ADDRESS")
        );
        proxyAdmin = vm.envAddress("PROXY_ADMIN_ADDRESS");

        deployerPrivateKey = vm.envUint("DEPLOYER_PRIVATE_KEY");

        console.log("FIAT_TOKEN_IMPLEMENTATION_ADDRESS: '%s'", impl);
        console.log("FIAT_TOKEN_PROXY_ADDRESS: '%s'", proxyContractAddress);
        console.log("PROXY_ADMIN_ADDRESS: '%s'", proxyAdmin);
        console.log("NEW_TOKEN_VERSION: '%s'", newTokenVersion);
    }

    /**
     * @dev For testing only: splitting deploy logic into an internal function to expose for testing
     */
    function _deploy(address _impl)
        internal
        returns (FiatTokenV1Demo, V1DemoUpgrader)
    {
        vm.startBroadcast(deployerPrivateKey);

        FiatTokenV1Demo fiatTokenV1Demo = getOrDeployImpl(_impl);

        V1DemoUpgrader v1DemoUpgrader = new V1DemoUpgrader(
            FiatTokenProxy(proxyContractAddress),
            fiatTokenV1Demo,
            proxyAdmin,
            newTokenVersion
        );

        vm.stopBroadcast();
        return (fiatTokenV1Demo, v1DemoUpgrader);
    }

    /**
     * @dev For testing only: Helper function that runs deploy script with a specific implementation address
     */
    function deploy(address _impl)
        external
        returns (FiatTokenV1Demo, V1DemoUpgrader)
    {
        return _deploy(_impl);
    }

    /**
     * @notice main function that will be run by forge
     */
    function run() external returns (FiatTokenV1Demo, V1DemoUpgrader) {
        return _deploy(impl);
    }
}
