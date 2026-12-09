// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {StdInvariant} from "forge-std/StdInvariant.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {SwapHandler} from "./SwapHandler.t.sol";

contract SwapInvariant is StdInvariant, Test {
    UniswapV1Factory public factory;
    UniswapV1Exchange public exchange;
    ERC20Mock public token;
    SwapHandler public swapHandler;

    function setUp() public {
        factory = new UniswapV1Factory();
        token = new ERC20Mock();
        exchange = UniswapV1Exchange(factory.createExchange(address(token), "LPToken", "LPT"));
        swapHandler = new SwapHandler(exchange, token);

        targetContract(address(swapHandler));
    }

    function invariant__ConstantProductFormulaRemainsConstant() public view {
        uint256 initialEthReserve = type(uint72).max;
        uint256 initialTokenReserve = initialEthReserve * 2000;
        uint256 initialFormula = initialEthReserve * initialTokenReserve;

        uint256 finalEthReserve = address(exchange).balance;
        uint256 finalTokenReserve = token.balanceOf(address(exchange));
        uint256 finalFormula = finalEthReserve * finalTokenReserve;
        console.log("Eth Reserve, initial:", initialEthReserve, "final:", finalEthReserve);
        console.log(initialEthReserve / 1e18, finalEthReserve / 1e18);
        console.log("Token Reserve, initial:", initialTokenReserve, "final:", finalTokenReserve);
        console.log(initialTokenReserve / 1e18, finalTokenReserve / 1e18);

        console.log(finalFormula, initialFormula);

        assertGe(finalFormula, initialFormula);
    }
}
