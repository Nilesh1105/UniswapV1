// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {StdInvariant} from "forge-std/StdInvariant.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {LiquidityHandler} from "./LiquidityHandler.t.sol";

contract LiquidityInvariant is StdInvariant, Test {
    UniswapV1Factory public factory;
    ERC20Mock public tokenA;
    UniswapV1Exchange public exchangeA;
    LiquidityHandler public liquidityHandler;

    function setUp() public {
        factory = new UniswapV1Factory();
        tokenA = new ERC20Mock();
        exchangeA = UniswapV1Exchange(factory.createExchange(address(tokenA), "LP-Token-A", "LPTA"));
        liquidityHandler = new LiquidityHandler(tokenA, exchangeA);

        targetContract(address(liquidityHandler));
    }

    function invariant__InitialEthToTokenReserveRatioMustBeSameAfterAllTransaction() public view {
        uint256 initialEthSupply = 1 ether;
        uint256 initialTokenSupply = 2000 ether;
        uint256 initialTokenToEthRatio = initialEthSupply * 1e18 / initialTokenSupply;

        uint256 finalEthSupply = address(exchangeA).balance;
        uint256 finalTokenSupply = tokenA.balanceOf(address(exchangeA));
        if (finalEthSupply == 0 || finalTokenSupply == 0) {
            return;
        }

        uint256 finalTokenToEthRatio = finalEthSupply * 1e18 / finalTokenSupply;

        console.log("EthSupply, initial:", initialEthSupply, "final:", finalEthSupply);
        console.log(initialEthSupply / 1e18, finalEthSupply / 1e18);
        console.log("TokenSupply, initial:", initialTokenSupply, "final:", finalTokenSupply);
        console.log(initialTokenSupply / 1e18, finalTokenSupply / 1e18);
        console.log("TokenToEthRatio, initial:", initialTokenToEthRatio, "final:", finalTokenToEthRatio);
        console.log(initialTokenToEthRatio / 1e14, finalTokenToEthRatio / 1e14);

        assertLe(finalTokenToEthRatio, initialTokenToEthRatio);
    }

    function invariant__LPSupplyMustMatchBalance() public view {
        uint256 totalSupplyOfLP = exchangeA.totalSupply();
        uint256 balanceOfLP;

        for (uint256 i = 0; i < 10; i++) {
            balanceOfLP += exchangeA.balanceOf(liquidityHandler.lps(i));
        }

        assertEq(totalSupplyOfLP, balanceOfLP);
    }

    function invariant__LPTokenMintedOnlyAgainstDeposits() public {
        
    }
}
