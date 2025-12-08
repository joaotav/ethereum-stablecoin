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

pragma solidity 0.8.19;
// pragma experimental ABIEncoderV2; // needed for compiling older solc versions: https://github.com/foundry-rs/foundry/issues/4376

import { TestUtils } from "./TestUtils.sol";
import {
    DeployImplAndUpgrader
} from "../../../scripts/deploy/deploy-V1Demo-impl-and-upgrader.s.sol";
import { FiatTokenV1Demo } from "../../../contracts/v1Demo/FiatTokenV1Demo.sol";
import {
    V1DemoUpgrader
} from "../../../contracts/v1Demo/upgrader/V1DemoUpgrader.sol";

// solhint-disable func-name-mixedcase

contract DeployImplAndUpgraderTest is TestUtils {
    DeployImplAndUpgrader private deployScript;

    function setUp() public override {
        TestUtils.setUp();

        vm.prank(deployer);
        deployScript = new DeployImplAndUpgrader();
        deployScript.setUp();
    }

    function test_DeployImplAndUpgraderWithAllEnvConfigured() public {
        (FiatTokenV1Demo v1Demo, V1DemoUpgrader upgrader) = deployScript.run();

        validateV1DemoImpl(v1Demo);
        validateUpgrader(
            upgrader,
            vm.envAddress("FIAT_TOKEN_PROXY_ADDRESS"),
            address(v1Demo)
        );
    }

    function test_DeployImplAndUpgraderWithPredeployedImpl() public {
        vm.prank(deployer);
        FiatTokenV1Demo predeployedImpl = new FiatTokenV1Demo();

        (, V1DemoUpgrader upgrader) = deployScript.deploy(
            address(predeployedImpl)
        );

        validateUpgrader(
            upgrader,
            vm.envAddress("FIAT_TOKEN_PROXY_ADDRESS"),
            address(predeployedImpl)
        );
    }

    function validateUpgrader(
        V1DemoUpgrader upgrader,
        address proxy,
        address impl
    ) internal {
        assertEq(upgrader.implementation(), impl);
        assertEq(upgrader.proxy(), proxy);
        assertEq(upgrader.newProxyAdmin(), proxyAdmin);
        assertEq(upgrader.owner(), vm.addr(deployerPrivateKey));

        assertEq(upgrader.newVersion(), "V1Demo");
        // assertEq(upgrader.accountsToBlacklist(), accountsToBlacklist);
    }

    // Renamed to avoid overload ambiguity - adds V1Demo-specific validation
    function validateV1DemoImpl(FiatTokenV1Demo impl) internal {
        assertEq(impl.name(), "");
        assertEq(impl.symbol(), "");
        assertEq(impl.currency(), "");
        assert(impl.decimals() == 0);
        assertEq(impl.owner(), address(1));
        assertEq(impl.masterMinter(), address(1));
        assertEq(impl.pauser(), address(1));
        assertEq(impl.blacklister(), address(1));

        // V1Demo-specific: check version is initialized with empty string
        assertEq(impl.version(), "");
    }
}
