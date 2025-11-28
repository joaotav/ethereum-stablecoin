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
pragma experimental ABIEncoderV2; // needed for compiling older solc versions: https://github.com/foundry-rs/foundry/issues/4376

import { TestUtils } from "./TestUtils.sol";
import {
    DeployFiatTokenV1
} from "../../../scripts/deploy/deploy-fiat-token-v1.s.sol";
import { MasterMinter } from "../../../contracts/minting/MasterMinter.sol";
import { FiatTokenProxy } from "../../../contracts/v1/FiatTokenProxy.sol";
import { FiatTokenV1 } from "../../../contracts/v1/FiatTokenV1.sol";

// solhint-disable func-name-mixedcase

contract DeployFiatTokenTest is TestUtils {
    DeployFiatToken private deployScript;

    function setUp() public override {
        TestUtils.setUp();

        vm.prank(deployer);
        deployScript = new DeployFiatTokenV1();
        deployScript.setUp();
    }

    function test_deployFiatTokenV1WithEnvConfigured() public {
        (
            FiatTokenV1 v1,
            // MasterMinter masterMinter,
            FiatTokenProxy proxy
        ) = deployScript.run();

        validateImpl(v1);
        // validateMasterMinter(masterMinter, address(proxy));
        validateProxy(proxy, address(v1));
    }

    function test_deployFiatTokenV1WithPredeployedImpl() public {
        vm.prank(deployer);
        FiatTokenV1 predeployedImpl = new FiatTokenV1();

        (, FiatTokenProxy proxy) = deployScript.deploy(
            address(predeployedImpl)
        );

        // validateMasterMinter(masterMinter, address(proxy));
        validateProxy(proxy, address(predeployedImpl));
    }

    function validateProxy(
        FiatTokenProxy proxy,
        address _impl,
    ) internal {
        assertEq(proxy.admin(), proxyAdmin);
        assertEq(proxy.implementation(), _impl);

        FiatTokenV1 proxyAsV1 = FiatTokenV1(address(proxy));
        assertEq(proxyAsV1.name(), "USDC");
        assertEq(proxyAsV1.symbol(), "USDC");
        assertEq(proxyAsV1.currency(), "USD");
        assert(proxyAsV1.decimals() == 6);
        assertEq(proxyAsV1.owner(), owner);
        assertEq(proxyAsV1.pauser(), pauser);
        assertEq(proxyAsV1.blacklister(), blacklister);
        assertEq(proxyAsV1.masterMinter(), masterMinter);
    }
}
