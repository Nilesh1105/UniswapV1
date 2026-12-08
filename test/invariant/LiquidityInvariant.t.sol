// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {StdInvariant} from "forge-std/StdInvariant.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {LiquidityHandler} from "./LiquidityHandler.t.sol";

contract LiquidityInvariants is StdInvariant, Test {
    UniswapV1Factory public factory;
    ERC20Mock public tokenA;
    UniswapV1Exchange public exchangeA;
    LiquidityHandler public handler;

    function setUp() public {
        factory = new UniswapV1Factory();
        tokenA = new ERC20Mock();
        exchangeA = UniswapV1Exchange(factory.createExchange(address(tokenA), "LP-Token-A", "LPTA"));

        handler = new LiquidityHandler(exchangeA, tokenA);

        targetContract(address(handler));
    }

    function invariant__reserveRatioPreservation() public view {
        uint256 ethTransferredAtFirstCall = 1 ether;
        uint256 tokenTransferredAtFirstCall = 2000 ether;
        uint256 initialRatio = (tokenTransferredAtFirstCall * 1e18) / ethTransferredAtFirstCall;

        uint256 finalEthBalance = address(exchangeA).balance;
        uint256 finalTokenABalance = tokenA.balanceOf(address(exchangeA));
        uint256 finalRatio = (finalTokenABalance * 1e18) / finalEthBalance;

        assertEq(initialRatio, finalRatio);
    }
}
