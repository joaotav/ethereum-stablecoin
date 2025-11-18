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

import { FiatTokenV1Demo } from "../../contracts/v1Demo/FiatTokenV1Demo.sol";

/**
 * @notice A utility contract that exposes a re-useable getOrDeployImpl function.
 */
contract DeployImplDemo {
    address private immutable THROWAWAY_ADDRESS = address(1);

    /**
     * @notice helper function that either
     * 1) deploys the implementation contract if the input is the zero address, or
     * 2) loads an instance of an existing contract when input is not the zero address.
     *
     * @param impl configured of the implementation contract, where address(0) represents a new instance should be deployed
     * @return FiatTokenV2_2 newly deployed or loaded instance
     */
    function getOrDeployImpl(address impl) internal returns (FiatTokenV1Demo) {
        FiatTokenV1Demo fiatTokenV1Demo;

        if (impl == address(0)) {
            fiatTokenV1Demo = new FiatTokenV1Demo();

            // Initializing the implementation contract with dummy values here prevents
            // the contract from being reinitialized later on with different values.
            // Dummy values can be used here as the proxy contract will store the actual values
            // for the deployed token.
            fiatTokenV1Demo.initialize(
                "",
                "",
                "",
                0,
                THROWAWAY_ADDRESS,
                THROWAWAY_ADDRESS,
                THROWAWAY_ADDRESS,
                THROWAWAY_ADDRESS
            );
            fiatTokenV1Demo.initializeV1Demo("");
        } else {
            fiatTokenV1Demo = FiatTokenV1Demo(impl);
        }

        return fiatTokenV1Demo;
    }
}
