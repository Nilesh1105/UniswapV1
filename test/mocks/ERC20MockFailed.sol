// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract ERC20MockFailed is ERC20 {
    constructor() ERC20("ERC20MockFailed", "FAIL") {}

    function transfer(address, uint256) public pure override returns (bool) {
        return false;
    }

    function transferFrom(address, address, uint256) public pure override returns (bool) {
        return false;
    }

    function mint(address _to, uint256 _amount) public {
        _mint(_to, _amount);
    }
}
