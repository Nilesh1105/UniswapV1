// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {console} from "forge-std/console.sol";
import {BaseIntegrationTest} from "./BaseIntegrationTest.t.sol";

contract TokenToTokenIntegrationTest is BaseIntegrationTest {
    ////////////////////////////////////////
    //tokenToTokenInputSwap               //
    ////////////////////////////////////////
    function test__tokenToTokenSwapIntegrationTestExecutedSuccessfully()
        public
        fundAliceBothTokens(20000 ether, 220000000 ether, 5500 ether)
        fundBobBothTokens(600 ether, 1800000 ether, 500 ether)
    {
        uint256 exchangeAEthBalanceBefore = address(exchangeA).balance;
        uint256 exchangeATokenBalanceBefore = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceBefore = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceBefore = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenABalanceBefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceBefore = tokenB.balanceOf(alice);
        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenABalanceBefore = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceBefore = tokenB.balanceOf(bob);

        assertEq(exchangeAEthBalanceBefore, 0);
        assertEq(exchangeATokenBalanceBefore, 0);
        assertEq(exchangeBEthBalanceBefore, 0);
        assertEq(exchangeBTokenBalanceBefore, 0);
        assertEq(aliceEthBalanceBefore, 20000 ether);
        assertEq(aliceTokenABalanceBefore, 220000000 ether);
        assertEq(aliceTokenBBalanceBefore, 5500 ether);
        assertEq(bobEthBalanceBefore, 600 ether);
        assertEq(bobTokenABalanceBefore, 1800000 ether);
        assertEq(bobTokenBBalanceBefore, 500 ether);

        uint256 ethToAddLiquidityToExchangeA = 10000 ether;
        uint256 tokenAToAddLiquidityToExchangeA = 20000000 ether;
        uint256 ethToAddLiquidityToExchangeB = 10000 ether;
        uint256 tokenBToAddLiquidityToExchangeB = 5000 ether;

        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenAToAddLiquidityToExchangeA);
        exchangeA.addLiquidity{value: ethToAddLiquidityToExchangeA}(0, tokenAToAddLiquidityToExchangeA, deadline);
        tokenB.approve(address(exchangeB), tokenBToAddLiquidityToExchangeB);
        exchangeB.addLiquidity{value: ethToAddLiquidityToExchangeB}(0, tokenBToAddLiquidityToExchangeB, deadline);
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterLiquidityAdded = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterLiquidityAdded = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceAfterLiquidityAdded = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceAfterLiquidityAdded = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceAfterLiquidityAdded = alice.balance;
        uint256 aliceTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceAfterLiquidityAdded = tokenB.balanceOf(alice);
        uint256 bobEthBalanceAfterLiquidityAdded = bob.balance;
        uint256 bobTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceAfterLiquidityAdded = tokenB.balanceOf(bob);

        assertEq(exchangeAEthBalanceAfterLiquidityAdded, ethToAddLiquidityToExchangeA);
        assertEq(exchangeATokenBalanceAfterLiquidityAdded, tokenAToAddLiquidityToExchangeA);
        assertEq(exchangeBEthBalanceAfterLiquidityAdded, ethToAddLiquidityToExchangeB);
        assertEq(exchangeBTokenBalanceAfterLiquidityAdded, tokenBToAddLiquidityToExchangeB);
        assertEq(
            aliceEthBalanceAfterLiquidityAdded,
            aliceEthBalanceBefore - ethToAddLiquidityToExchangeA - ethToAddLiquidityToExchangeB
        );
        assertEq(aliceTokenABalanceAfterLiquidityAdded, aliceTokenABalanceBefore - tokenAToAddLiquidityToExchangeA);
        assertEq(aliceTokenBBalanceAfterLiquidityAdded, aliceTokenBBalanceBefore - tokenBToAddLiquidityToExchangeB);
        assertEq(bobEthBalanceAfterLiquidityAdded, bobEthBalanceBefore);
        assertEq(bobTokenABalanceAfterLiquidityAdded, bobTokenABalanceBefore);
        assertEq(bobTokenBBalanceAfterLiquidityAdded, bobTokenBBalanceBefore);

        uint256 tokenAToSellByBob = 10000 ether;
        uint256 minEthToBuy = 4 ether;
        uint256 minTokenBToBuy = 1 ether;
        uint256 expectedEthAmountInThisTransaction = exchangeA.getTokenToEthInputPrice(tokenAToSellByBob);
        exchangeB.getEthToTokenInputPrice(expectedEthAmountInThisTransaction);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), tokenAToSellByBob);
        uint256 actualTokenBBought =
            exchangeA.tokenToTokenInputSwap(tokenAToSellByBob, minEthToBuy, minTokenBToBuy, deadline, address(tokenB));
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterTokenToTokenSwap = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterTokenToTokenSwap = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceAfterTokenToTokenSwap = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceAfterTokenToTokenSwap = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceAfterTokenToTokenSwap = alice.balance;
        uint256 aliceTokenABalanceAfterTokenToTokenSwap = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceAfterTokenToTokenSwap = tokenB.balanceOf(alice);
        uint256 bobEthBalanceAfterTokenToTokenSwap = bob.balance;
        uint256 bobTokenABalanceAfterTokenToTokenSwap = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceAfterTokenToTokenSwap = tokenB.balanceOf(bob);

        assertEq(
            exchangeAEthBalanceAfterTokenToTokenSwap,
            exchangeAEthBalanceAfterLiquidityAdded - expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeATokenBalanceAfterTokenToTokenSwap, exchangeATokenBalanceAfterLiquidityAdded + tokenAToSellByBob
        );
        assertEq(
            exchangeBEthBalanceAfterTokenToTokenSwap,
            exchangeBEthBalanceAfterLiquidityAdded + expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeBTokenBalanceAfterTokenToTokenSwap, exchangeBTokenBalanceAfterLiquidityAdded - actualTokenBBought
        );
        assertEq(aliceEthBalanceAfterTokenToTokenSwap, aliceEthBalanceAfterLiquidityAdded);
        assertEq(aliceTokenABalanceAfterTokenToTokenSwap, aliceTokenABalanceAfterLiquidityAdded);
        assertEq(aliceTokenBBalanceAfterTokenToTokenSwap, aliceTokenBBalanceAfterLiquidityAdded);
        assertEq(bobEthBalanceAfterTokenToTokenSwap, bobEthBalanceAfterLiquidityAdded);
        assertEq(bobTokenABalanceAfterTokenToTokenSwap, bobTokenABalanceAfterLiquidityAdded - tokenAToSellByBob);
        assertEq(bobTokenBBalanceAfterTokenToTokenSwap, bobTokenBBalanceAfterLiquidityAdded + actualTokenBBought);
    }

    ////////////////////////////////////////
    //tokenToTokenInputTransfer           //
    ////////////////////////////////////////
    function test__tokenToTokenInputTransferIntegrationTestExecutedSuccessfully()
        public
        fundAliceBothTokens(20000 ether, 220000000 ether, 5500 ether)
        fundBobBothTokens(600 ether, 1800000 ether, 500 ether)
    {
        uint256 exchangeAEthBalanceBefore = address(exchangeA).balance;
        uint256 exchangeATokenBalanceBefore = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceBefore = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceBefore = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenABalanceBefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceBefore = tokenB.balanceOf(alice);
        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenABalanceBefore = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceBefore = tokenB.balanceOf(bob);
        uint256 userEthBalanceBefore = user.balance;
        uint256 userTokenABalanceBefore = tokenA.balanceOf(user);
        uint256 userTokenBBalanceBefore = tokenB.balanceOf(user);

        assertEq(exchangeAEthBalanceBefore, 0);
        assertEq(exchangeATokenBalanceBefore, 0);
        assertEq(exchangeBEthBalanceBefore, 0);
        assertEq(exchangeBTokenBalanceBefore, 0);
        assertEq(aliceEthBalanceBefore, 20000 ether);
        assertEq(aliceTokenABalanceBefore, 220000000 ether);
        assertEq(aliceTokenBBalanceBefore, 5500 ether);
        assertEq(bobEthBalanceBefore, 600 ether);
        assertEq(bobTokenABalanceBefore, 1800000 ether);
        assertEq(bobTokenBBalanceBefore, 500 ether);
        assertEq(userEthBalanceBefore, 0);
        assertEq(userTokenABalanceBefore, 0);
        assertEq(userTokenBBalanceBefore, 0);

        uint256 ethToAddLiquidityToExchangeA = 10000 ether;
        uint256 tokenAToAddLiquidityToExchangeA = 20000000 ether;
        uint256 ethToAddLiquidityToExchangeB = 10000 ether;
        uint256 tokenBToAddLiquidityToExchangeB = 5000 ether;

        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenAToAddLiquidityToExchangeA);
        exchangeA.addLiquidity{value: ethToAddLiquidityToExchangeA}(0, tokenAToAddLiquidityToExchangeA, deadline);
        tokenB.approve(address(exchangeB), tokenBToAddLiquidityToExchangeB);
        exchangeB.addLiquidity{value: ethToAddLiquidityToExchangeB}(0, tokenBToAddLiquidityToExchangeB, deadline);
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterLiquidityAdded = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterLiquidityAdded = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceAfterLiquidityAdded = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceAfterLiquidityAdded = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceAfterLiquidityAdded = alice.balance;
        uint256 aliceTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceAfterLiquidityAdded = tokenB.balanceOf(alice);
        uint256 bobEthBalanceAfterLiquidityAdded = bob.balance;
        uint256 bobTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceAfterLiquidityAdded = tokenB.balanceOf(bob);
        uint256 userEthBalanceAfterLiquidityAdded = user.balance;
        uint256 userTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(user);
        uint256 userTokenBBalanceAfterLiquidityAdded = tokenB.balanceOf(user);

        assertEq(exchangeAEthBalanceAfterLiquidityAdded, ethToAddLiquidityToExchangeA);
        assertEq(exchangeATokenBalanceAfterLiquidityAdded, tokenAToAddLiquidityToExchangeA);
        assertEq(exchangeBEthBalanceAfterLiquidityAdded, ethToAddLiquidityToExchangeB);
        assertEq(exchangeBTokenBalanceAfterLiquidityAdded, tokenBToAddLiquidityToExchangeB);
        assertEq(
            aliceEthBalanceAfterLiquidityAdded,
            aliceEthBalanceBefore - ethToAddLiquidityToExchangeA - ethToAddLiquidityToExchangeB
        );
        assertEq(aliceTokenABalanceAfterLiquidityAdded, aliceTokenABalanceBefore - tokenAToAddLiquidityToExchangeA);
        assertEq(aliceTokenBBalanceAfterLiquidityAdded, aliceTokenBBalanceBefore - tokenBToAddLiquidityToExchangeB);
        assertEq(bobEthBalanceAfterLiquidityAdded, bobEthBalanceBefore);
        assertEq(bobTokenABalanceAfterLiquidityAdded, bobTokenABalanceBefore);
        assertEq(bobTokenBBalanceAfterLiquidityAdded, bobTokenBBalanceBefore);
        assertEq(userEthBalanceAfterLiquidityAdded, userEthBalanceBefore);
        assertEq(userTokenABalanceAfterLiquidityAdded, userTokenABalanceBefore);
        assertEq(userTokenBBalanceAfterLiquidityAdded, userTokenBBalanceBefore);

        uint256 tokenAToSellByBob = 10000 ether;
        uint256 minEthToBuy = 4 ether;
        uint256 minTokenBToBuy = 1 ether;
        uint256 expectedEthAmountInThisTransaction = exchangeA.getTokenToEthInputPrice(tokenAToSellByBob);
        exchangeB.getEthToTokenInputPrice(expectedEthAmountInThisTransaction);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), tokenAToSellByBob);
        uint256 actualTokenBBought = exchangeA.tokenToTokenInputTransfer(
            tokenAToSellByBob, minEthToBuy, minTokenBToBuy, deadline, user, address(tokenB)
        );
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterTokenToTokenTransfer = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterTokenToTokenTransfer = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceAfterTokenToTokenTransfer = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceAfterTokenToTokenTransfer = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceAfterTokenToTokenTransfer = alice.balance;
        uint256 aliceTokenABalanceAfterTokenToTokenTransfer = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceAfterTokenToTokenTransfer = tokenB.balanceOf(alice);
        uint256 bobEthBalanceAfterTokenToTokenTransfer = bob.balance;
        uint256 bobTokenABalanceAfterTokenToTokenTransfer = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceAfterTokenToTokenTransfer = tokenB.balanceOf(bob);
        uint256 userEthBalanceAfterTokenToTokenTransfer = user.balance;
        uint256 userTokenABalanceAfterTokenToTokenTransfer = tokenA.balanceOf(user);
        uint256 userTokenBBalanceAfterTokenToTokenTransfer = tokenB.balanceOf(user);

        assertEq(
            exchangeAEthBalanceAfterTokenToTokenTransfer,
            exchangeAEthBalanceAfterLiquidityAdded - expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeATokenBalanceAfterTokenToTokenTransfer, exchangeATokenBalanceAfterLiquidityAdded + tokenAToSellByBob
        );
        assertEq(
            exchangeBEthBalanceAfterTokenToTokenTransfer,
            exchangeBEthBalanceAfterLiquidityAdded + expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeBTokenBalanceAfterTokenToTokenTransfer,
            exchangeBTokenBalanceAfterLiquidityAdded - actualTokenBBought
        );
        assertEq(aliceEthBalanceAfterTokenToTokenTransfer, aliceEthBalanceAfterLiquidityAdded);
        assertEq(aliceTokenABalanceAfterTokenToTokenTransfer, aliceTokenABalanceAfterLiquidityAdded);
        assertEq(aliceTokenBBalanceAfterTokenToTokenTransfer, aliceTokenBBalanceAfterLiquidityAdded);
        assertEq(bobEthBalanceAfterTokenToTokenTransfer, bobEthBalanceAfterLiquidityAdded);
        assertEq(bobTokenABalanceAfterTokenToTokenTransfer, bobTokenABalanceAfterLiquidityAdded - tokenAToSellByBob);
        assertEq(bobTokenBBalanceAfterTokenToTokenTransfer, bobTokenBBalanceAfterLiquidityAdded);
        assertEq(userEthBalanceAfterTokenToTokenTransfer, userEthBalanceAfterLiquidityAdded);
        assertEq(userTokenABalanceAfterTokenToTokenTransfer, userTokenABalanceAfterLiquidityAdded);
        assertEq(userTokenBBalanceAfterTokenToTokenTransfer, userTokenBBalanceAfterLiquidityAdded + actualTokenBBought);
    }

    ////////////////////////////////////////
    //tokenToTokenOutputSwap              //
    ////////////////////////////////////////
    function test__tokenToTokenOutputSwapIntegrationTestExecutedSuccessfully()
        public
        fundAliceBothTokens(20000 ether, 220000000 ether, 5500 ether)
        fundBobBothTokens(600 ether, 1800000 ether, 500 ether)
    {
        uint256 exchangeAEthBalanceBefore = address(exchangeA).balance;
        uint256 exchangeATokenBalanceBefore = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceBefore = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceBefore = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenABalanceBefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceBefore = tokenB.balanceOf(alice);
        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenABalanceBefore = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceBefore = tokenB.balanceOf(bob);

        assertEq(exchangeAEthBalanceBefore, 0);
        assertEq(exchangeATokenBalanceBefore, 0);
        assertEq(exchangeBEthBalanceBefore, 0);
        assertEq(exchangeBTokenBalanceBefore, 0);
        assertEq(aliceEthBalanceBefore, 20000 ether);
        assertEq(aliceTokenABalanceBefore, 220000000 ether);
        assertEq(aliceTokenBBalanceBefore, 5500 ether);
        assertEq(bobEthBalanceBefore, 600 ether);
        assertEq(bobTokenABalanceBefore, 1800000 ether);
        assertEq(bobTokenBBalanceBefore, 500 ether);

        uint256 ethToAddLiquidityToExchangeA = 10000 ether;
        uint256 tokenAToAddLiquidityToExchangeA = 20000000 ether;
        uint256 ethToAddLiquidityToExchangeB = 10000 ether;
        uint256 tokenBToAddLiquidityToExchangeB = 5000 ether;

        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenAToAddLiquidityToExchangeA);
        exchangeA.addLiquidity{value: ethToAddLiquidityToExchangeA}(0, tokenAToAddLiquidityToExchangeA, deadline);
        tokenB.approve(address(exchangeB), tokenBToAddLiquidityToExchangeB);
        exchangeB.addLiquidity{value: ethToAddLiquidityToExchangeB}(0, tokenBToAddLiquidityToExchangeB, deadline);
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterLiquidityAdded = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterLiquidityAdded = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceAfterLiquidityAdded = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceAfterLiquidityAdded = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceAfterLiquidityAdded = alice.balance;
        uint256 aliceTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceAfterLiquidityAdded = tokenB.balanceOf(alice);
        uint256 bobEthBalanceAfterLiquidityAdded = bob.balance;
        uint256 bobTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceAfterLiquidityAdded = tokenB.balanceOf(bob);

        assertEq(exchangeAEthBalanceAfterLiquidityAdded, ethToAddLiquidityToExchangeA);
        assertEq(exchangeATokenBalanceAfterLiquidityAdded, tokenAToAddLiquidityToExchangeA);
        assertEq(exchangeBEthBalanceAfterLiquidityAdded, ethToAddLiquidityToExchangeB);
        assertEq(exchangeBTokenBalanceAfterLiquidityAdded, tokenBToAddLiquidityToExchangeB);
        assertEq(
            aliceEthBalanceAfterLiquidityAdded,
            aliceEthBalanceBefore - ethToAddLiquidityToExchangeA - ethToAddLiquidityToExchangeB
        );
        assertEq(aliceTokenABalanceAfterLiquidityAdded, aliceTokenABalanceBefore - tokenAToAddLiquidityToExchangeA);
        assertEq(aliceTokenBBalanceAfterLiquidityAdded, aliceTokenBBalanceBefore - tokenBToAddLiquidityToExchangeB);
        assertEq(bobEthBalanceAfterLiquidityAdded, bobEthBalanceBefore);
        assertEq(bobTokenABalanceAfterLiquidityAdded, bobTokenABalanceBefore);
        assertEq(bobTokenBBalanceAfterLiquidityAdded, bobTokenBBalanceBefore);

        uint256 maxTokenAToSell = 206000 ether;
        uint256 tokenBToBuy = 50 ether;
        uint256 expectedEthAmountInThisTransaction = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 expectedTokenAToSell = exchangeA.getTokenToEthOutputPrice(expectedEthAmountInThisTransaction);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), maxTokenAToSell);
        uint256 actualTokenASold =
            exchangeA.tokenToTokenOutputSwap(tokenBToBuy, maxTokenAToSell, deadline, address(tokenB));
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterTokenToTokenSwap = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterTokenToTokenSwap = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceAfterTokenToTokenSwap = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceAfterTokenToTokenSwap = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceAfterTokenToTokenSwap = alice.balance;
        uint256 aliceTokenABalanceAfterTokenToTokenSwap = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceAfterTokenToTokenSwap = tokenB.balanceOf(alice);
        uint256 bobEthBalanceAfterTokenToTokenSwap = bob.balance;
        uint256 bobTokenABalanceAfterTokenToTokenSwap = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceAfterTokenToTokenSwap = tokenB.balanceOf(bob);

        assertEq(
            exchangeAEthBalanceAfterTokenToTokenSwap,
            exchangeAEthBalanceAfterLiquidityAdded - expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeATokenBalanceAfterTokenToTokenSwap, exchangeATokenBalanceAfterLiquidityAdded + expectedTokenAToSell
        );
        assertEq(
            exchangeBEthBalanceAfterTokenToTokenSwap,
            exchangeBEthBalanceAfterLiquidityAdded + expectedEthAmountInThisTransaction
        );
        assertEq(exchangeBTokenBalanceAfterTokenToTokenSwap, exchangeBTokenBalanceAfterLiquidityAdded - tokenBToBuy);
        assertEq(aliceEthBalanceAfterTokenToTokenSwap, aliceEthBalanceAfterLiquidityAdded);
        assertEq(aliceTokenABalanceAfterTokenToTokenSwap, aliceTokenABalanceAfterLiquidityAdded);
        assertEq(aliceTokenBBalanceAfterTokenToTokenSwap, aliceTokenBBalanceAfterLiquidityAdded);
        assertEq(bobEthBalanceAfterTokenToTokenSwap, bobEthBalanceAfterLiquidityAdded);
        assertEq(bobTokenABalanceAfterTokenToTokenSwap, bobTokenABalanceAfterLiquidityAdded - expectedTokenAToSell);
        assertEq(bobTokenBBalanceAfterTokenToTokenSwap, bobTokenBBalanceAfterLiquidityAdded + tokenBToBuy);

        assertEq(expectedTokenAToSell, actualTokenASold);
    }

    ////////////////////////////////////////
    //tokenToTokenOutputTransfer          //
    ////////////////////////////////////////
    function test__tokenToTokenOutputTransferIntegrationTestExecutedSuccessfully()
        public
        fundAliceBothTokens(20000 ether, 220000000 ether, 5500 ether)
        fundBobBothTokens(600 ether, 1800000 ether, 500 ether)
    {
        uint256 exchangeAEthBalanceBefore = address(exchangeA).balance;
        uint256 exchangeATokenBalanceBefore = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceBefore = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceBefore = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenABalanceBefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceBefore = tokenB.balanceOf(alice);
        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenABalanceBefore = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceBefore = tokenB.balanceOf(bob);
        uint256 userEthBalanceBefore = user.balance;
        uint256 userTokenABalanceBefore = tokenA.balanceOf(user);
        uint256 userTokenBBalanceBefore = tokenB.balanceOf(user);

        assertEq(exchangeAEthBalanceBefore, 0);
        assertEq(exchangeATokenBalanceBefore, 0);
        assertEq(exchangeBEthBalanceBefore, 0);
        assertEq(exchangeBTokenBalanceBefore, 0);
        assertEq(aliceEthBalanceBefore, 20000 ether);
        assertEq(aliceTokenABalanceBefore, 220000000 ether);
        assertEq(aliceTokenBBalanceBefore, 5500 ether);
        assertEq(bobEthBalanceBefore, 600 ether);
        assertEq(bobTokenABalanceBefore, 1800000 ether);
        assertEq(bobTokenBBalanceBefore, 500 ether);
        assertEq(userEthBalanceBefore, 0);
        assertEq(userTokenABalanceBefore, 0);
        assertEq(userTokenBBalanceBefore, 0);

        uint256 ethToAddLiquidityToExchangeA = 10000 ether;
        uint256 tokenAToAddLiquidityToExchangeA = 20000000 ether;
        uint256 ethToAddLiquidityToExchangeB = 10000 ether;
        uint256 tokenBToAddLiquidityToExchangeB = 5000 ether;

        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenAToAddLiquidityToExchangeA);
        exchangeA.addLiquidity{value: ethToAddLiquidityToExchangeA}(0, tokenAToAddLiquidityToExchangeA, deadline);
        tokenB.approve(address(exchangeB), tokenBToAddLiquidityToExchangeB);
        exchangeB.addLiquidity{value: ethToAddLiquidityToExchangeB}(0, tokenBToAddLiquidityToExchangeB, deadline);
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterLiquidityAdded = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterLiquidityAdded = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceAfterLiquidityAdded = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceAfterLiquidityAdded = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceAfterLiquidityAdded = alice.balance;
        uint256 aliceTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceAfterLiquidityAdded = tokenB.balanceOf(alice);
        uint256 bobEthBalanceAfterLiquidityAdded = bob.balance;
        uint256 bobTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceAfterLiquidityAdded = tokenB.balanceOf(bob);
        uint256 userEthBalanceAfterLiquidityAdded = user.balance;
        uint256 userTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(user);
        uint256 userTokenBBalanceAfterLiquidityAdded = tokenB.balanceOf(user);

        assertEq(exchangeAEthBalanceAfterLiquidityAdded, ethToAddLiquidityToExchangeA);
        assertEq(exchangeATokenBalanceAfterLiquidityAdded, tokenAToAddLiquidityToExchangeA);
        assertEq(exchangeBEthBalanceAfterLiquidityAdded, ethToAddLiquidityToExchangeB);
        assertEq(exchangeBTokenBalanceAfterLiquidityAdded, tokenBToAddLiquidityToExchangeB);
        assertEq(
            aliceEthBalanceAfterLiquidityAdded,
            aliceEthBalanceBefore - ethToAddLiquidityToExchangeA - ethToAddLiquidityToExchangeB
        );
        assertEq(aliceTokenABalanceAfterLiquidityAdded, aliceTokenABalanceBefore - tokenAToAddLiquidityToExchangeA);
        assertEq(aliceTokenBBalanceAfterLiquidityAdded, aliceTokenBBalanceBefore - tokenBToAddLiquidityToExchangeB);
        assertEq(bobEthBalanceAfterLiquidityAdded, bobEthBalanceBefore);
        assertEq(bobTokenABalanceAfterLiquidityAdded, bobTokenABalanceBefore);
        assertEq(bobTokenBBalanceAfterLiquidityAdded, bobTokenBBalanceBefore);
        assertEq(userEthBalanceAfterLiquidityAdded, userEthBalanceBefore);
        assertEq(userTokenABalanceAfterLiquidityAdded, userTokenABalanceBefore);
        assertEq(userTokenBBalanceAfterLiquidityAdded, userTokenBBalanceBefore);

        uint256 maxTokenAToSell = 206000 ether;
        uint256 tokenBToBuy = 50 ether;
        uint256 expectedEthAmountInThisTransaction = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 expectedTokenAToSell = exchangeA.getTokenToEthOutputPrice(expectedEthAmountInThisTransaction);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), maxTokenAToSell);
        uint256 actualTokenASold =
            exchangeA.tokenToTokenOutputTransfer(tokenBToBuy, maxTokenAToSell, deadline, user, address(tokenB));
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterTokenToTokenTransfer = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterTokenToTokenTransfer = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceAfterTokenToTokenTransfer = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceAfterTokenToTokenTransfer = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceAfterTokenToTokenTransfer = alice.balance;
        uint256 aliceTokenABalanceAfterTokenToTokenTransfer = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceAfterTokenToTokenTransfer = tokenB.balanceOf(alice);
        uint256 bobEthBalanceAfterTokenToTokenTransfer = bob.balance;
        uint256 bobTokenABalanceAfterTokenToTokenTransfer = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceAfterTokenToTokenTransfer = tokenB.balanceOf(bob);
        uint256 userEthBalanceAfterTokenToTokenTransfer = user.balance;
        uint256 userTokenABalanceAfterTokenToTokenTransfer = tokenA.balanceOf(user);
        uint256 userTokenBBalanceAfterTokenToTokenTransfer = tokenB.balanceOf(user);

        assertEq(
            exchangeAEthBalanceAfterTokenToTokenTransfer,
            exchangeAEthBalanceAfterLiquidityAdded - expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeATokenBalanceAfterTokenToTokenTransfer,
            exchangeATokenBalanceAfterLiquidityAdded + expectedTokenAToSell
        );
        assertEq(
            exchangeBEthBalanceAfterTokenToTokenTransfer,
            exchangeBEthBalanceAfterLiquidityAdded + expectedEthAmountInThisTransaction
        );
        assertEq(exchangeBTokenBalanceAfterTokenToTokenTransfer, exchangeBTokenBalanceAfterLiquidityAdded - tokenBToBuy);
        assertEq(aliceEthBalanceAfterTokenToTokenTransfer, aliceEthBalanceAfterLiquidityAdded);
        assertEq(aliceTokenABalanceAfterTokenToTokenTransfer, aliceTokenABalanceAfterLiquidityAdded);
        assertEq(aliceTokenBBalanceAfterTokenToTokenTransfer, aliceTokenBBalanceAfterLiquidityAdded);
        assertEq(bobEthBalanceAfterTokenToTokenTransfer, bobEthBalanceAfterLiquidityAdded);
        assertEq(bobTokenABalanceAfterTokenToTokenTransfer, bobTokenABalanceAfterLiquidityAdded - expectedTokenAToSell);
        assertEq(bobTokenBBalanceAfterTokenToTokenTransfer, bobTokenBBalanceAfterLiquidityAdded);
        assertEq(userEthBalanceAfterTokenToTokenTransfer, userEthBalanceAfterLiquidityAdded);
        assertEq(userTokenABalanceAfterTokenToTokenTransfer, userTokenABalanceAfterLiquidityAdded);
        assertEq(userTokenBBalanceAfterTokenToTokenTransfer, userTokenBBalanceAfterLiquidityAdded + tokenBToBuy);

        assertEq(expectedTokenAToSell, actualTokenASold);
    }
}
