// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {UniswapV1ExchangeTest} from "./UniswapV1ExchangeTest.t.sol";

contract EthToTokenTest is UniswapV1ExchangeTest {
    // uint256 public ethReserve = 10 ether;
    // uint256 public tokenReserve = 100 ether;
    // address public alice = makeAddr("alice");
    uint256 public ethSold = 1 ether;

    ////////////////////////////////////////
    //_ethToTokenInput                    //
    ////////////////////////////////////////
    function test__ethToTokenInputRevertIfDeadlinePassed() public {
        uint256 currentBlockTimeStamp = block.timestamp;
        uint256 deadline = currentBlockTimeStamp - 1;

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, deadline, currentBlockTimeStamp
            )
        );
        exchange.ethToTokenInputExposed(ethSold, 5 ether, deadline, alice, alice);
        // ethToTokenInputExposed(uint256 _ethSold, uint256 _minTokens, uint256 _deadline, address _sender, address _recipient)
        // UniswapV1Exchange__DeadlineIsPassed(_deadline, block.timestamp);
        vm.stopPrank();
    }
}
