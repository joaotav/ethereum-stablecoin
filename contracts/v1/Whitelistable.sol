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

import { Ownable } from "./Ownable.sol";

/**
 * @title Whitelistable Token
 * @dev Allows accounts to be whitelisted by a "whitelister" role
 */
abstract contract Whitelistable is Ownable {
    address public whitelister;
    mapping(address => bool) internal _whitelisted;

    event Whitelisted(address indexed _account);
    event UnWhitelisted(address indexed _account);
    event WhitelisterChanged(address indexed newWhitelister);

    /**
     * @dev Throws if called by any account other than the whitelister.
     */
    modifier onlyWhitelister() {
        require(
            msg.sender == whitelister,
            "Whitelistable: caller is not the whitelister"
        );
        _;
    }

    /**
     * @dev Throws if argument account is not whitelisted.
     * @param _account The address to check.
     */
    modifier onWhitelist(address _account) {
        require(
            _isWhitelisted(_account),
            "Whitelistable: account is not whitelisted"
        );
        _;
    }

    /**
     * @notice Checks if account is whitelisted.
     * @param _account The address to check.
     * @return True if the account is whitelisted, false if the account is not whitelisted.
     */
    function isWhitelisted(address _account) external view returns (bool) {
        return _isWhitelisted(_account);
    }

    /**
     * @notice Adds account to whitelist.
     * @param _account The address to whitelist.
     */
    function whitelist(address _account) external onlyWhitelister {
        _whitelist(_account);
        emit Whitelisted(_account);
    }

    /**
     * @notice Removes account from whitelist.
     * @param _account The address to remove from the whitelist.
     */
    function unWhitelist(address _account) external onlyWhitelister {
        _unWhitelist(_account);
        emit UnWhitelisted(_account);
    }

    /**
     * @notice Updates the whitelister address.
     * @param _newWhitelister The address of the new whitelister.
     */
    function updateWhitelister(address _newWhitelister) external onlyOwner {
        require(
            _newWhitelister != address(0),
            "Whitelistable: new whitelister is the zero address"
        );
        whitelister = _newWhitelister;
        emit WhitelisterChanged(whitelister);
    }

    /**
     * @dev Checks if account is whitelisted.
     * @param _account The address to check.
     * @return true if the account is whitelisted, false otherwise.
     */
    function _isWhitelisted(address _account)
        internal
        virtual
        view
        returns (bool);

    /**
     * @dev Helper method that whitelists an account.
     * @param _account The address to whitelist.
     */
    function _whitelist(address _account) internal virtual;

    /**
     * @dev Helper method that removes an account from the whitelist.
     * @param _account The address to remove from the whitelist.
     */
    function _unWhitelist(address _account) internal virtual;
}
