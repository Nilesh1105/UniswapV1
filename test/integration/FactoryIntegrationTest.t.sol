// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {BaseIntegrationTest} from "./BaseIntegrationTest.t.sol";

contract FactoryIntegrationTest is BaseIntegrationTest {
    function test__factoryCreatesExchangeAccuretly() public view {
        assertEq(factory.getExchangeAddress(address(tokenA)), address(exchangeA));
        assertEq(factory.getTokenAddress(address(exchangeA)), address(tokenA));
        assertEq(factory.getIdToToken(0), address(tokenA));
    }

    function test__factoryCreatedMultipleExchangeEccuretely() public {
        ERC20Mock tokenB = new ERC20Mock();
        UniswapV1Exchange exchangeB;

        exchangeB = UniswapV1Exchange(factory.createExchange(address(tokenB), "UNI-LP-TOKEN-B", "LPB"));

        assertEq(factory.getExchangeAddress(address(tokenA)), address(exchangeA));
        assertEq(factory.getTokenAddress(address(exchangeA)), address(tokenA));
        assertEq(factory.getIdToToken(0), address(tokenA));

        assertEq(factory.getExchangeAddress(address(tokenB)), address(exchangeB));
        assertEq(factory.getTokenAddress(address(exchangeB)), address(tokenB));
        assertEq(factory.getIdToToken(1), address(tokenB));
    }
}
