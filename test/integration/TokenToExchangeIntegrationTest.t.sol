// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {BaseIntegrationTest} from "./BaseIntegrationTest.t.sol";

contract TokenToExchangeIntegrationTest is BaseIntegrationTest {
    ////////////////////////////////////////
    //tokenToExchangeInputSwap            //
    ////////////////////////////////////////
    function test__tokenToExchangeSwapIntegrationTestExecutedSuccessfully()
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
        uint256 actualTokenBBought = exchangeA.tokenToExchangeInputSwap(
            tokenAToSellByBob, minEthToBuy, minTokenBToBuy, deadline, address(exchangeB)
        );
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterTokenToExchangeSwap = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterTokenToExchangeSwap = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceAfterTokenToExchangeSwap = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceAfterTokenToExchangeSwap = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceAfterTokenToExchangeSwap = alice.balance;
        uint256 aliceTokenABalanceAfterTokenToExchangeSwap = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceAfterTokenToExchangeSwap = tokenB.balanceOf(alice);
        uint256 bobEthBalanceAfterTokenToExchangeSwap = bob.balance;
        uint256 bobTokenABalanceAfterTokenToExchangeSwap = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceAfterTokenToExchangeSwap = tokenB.balanceOf(bob);

        assertEq(
            exchangeAEthBalanceAfterTokenToExchangeSwap,
            exchangeAEthBalanceAfterLiquidityAdded - expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeATokenBalanceAfterTokenToExchangeSwap, exchangeATokenBalanceAfterLiquidityAdded + tokenAToSellByBob
        );
        assertEq(
            exchangeBEthBalanceAfterTokenToExchangeSwap,
            exchangeBEthBalanceAfterLiquidityAdded + expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeBTokenBalanceAfterTokenToExchangeSwap, exchangeBTokenBalanceAfterLiquidityAdded - actualTokenBBought
        );
        assertEq(aliceEthBalanceAfterTokenToExchangeSwap, aliceEthBalanceAfterLiquidityAdded);
        assertEq(aliceTokenABalanceAfterTokenToExchangeSwap, aliceTokenABalanceAfterLiquidityAdded);
        assertEq(aliceTokenBBalanceAfterTokenToExchangeSwap, aliceTokenBBalanceAfterLiquidityAdded);
        assertEq(bobEthBalanceAfterTokenToExchangeSwap, bobEthBalanceAfterLiquidityAdded);
        assertEq(bobTokenABalanceAfterTokenToExchangeSwap, bobTokenABalanceAfterLiquidityAdded - tokenAToSellByBob);
        assertEq(bobTokenBBalanceAfterTokenToExchangeSwap, bobTokenBBalanceAfterLiquidityAdded + actualTokenBBought);
    }

    ////////////////////////////////////////
    //tokenToExchangeInputTransfer        //
    ////////////////////////////////////////
    function test__tokenToExchangeInputTransferIntegrationTestExecutedSuccessfully()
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
        uint256 actualTokenBBought = exchangeA.tokenToExchangeInputTransfer(
            tokenAToSellByBob, minEthToBuy, minTokenBToBuy, deadline, user, address(exchangeB)
        );
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterTokenToExchangeTransfer = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterTokenToExchangeTransfer = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceAfterTokenToExchangeTransfer = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceAfterTokenToExchangeTransfer = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceAfterTokenToExchangeTransfer = alice.balance;
        uint256 aliceTokenABalanceAfterTokenToExchangeTransfer = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceAfterTokenToExchangeTransfer = tokenB.balanceOf(alice);
        uint256 bobEthBalanceAfterTokenToExchangeTransfer = bob.balance;
        uint256 bobTokenABalanceAfterTokenToExchangeTransfer = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceAfterTokenToExchangeTransfer = tokenB.balanceOf(bob);
        uint256 userEthBalanceAfterTokenToExchangeTransfer = user.balance;
        uint256 userTokenABalanceAfterTokenToExchangeTransfer = tokenA.balanceOf(user);
        uint256 userTokenBBalanceAfterTokenToExchangeTransfer = tokenB.balanceOf(user);

        assertEq(
            exchangeAEthBalanceAfterTokenToExchangeTransfer,
            exchangeAEthBalanceAfterLiquidityAdded - expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeATokenBalanceAfterTokenToExchangeTransfer,
            exchangeATokenBalanceAfterLiquidityAdded + tokenAToSellByBob
        );
        assertEq(
            exchangeBEthBalanceAfterTokenToExchangeTransfer,
            exchangeBEthBalanceAfterLiquidityAdded + expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeBTokenBalanceAfterTokenToExchangeTransfer,
            exchangeBTokenBalanceAfterLiquidityAdded - actualTokenBBought
        );
        assertEq(aliceEthBalanceAfterTokenToExchangeTransfer, aliceEthBalanceAfterLiquidityAdded);
        assertEq(aliceTokenABalanceAfterTokenToExchangeTransfer, aliceTokenABalanceAfterLiquidityAdded);
        assertEq(aliceTokenBBalanceAfterTokenToExchangeTransfer, aliceTokenBBalanceAfterLiquidityAdded);
        assertEq(bobEthBalanceAfterTokenToExchangeTransfer, bobEthBalanceAfterLiquidityAdded);
        assertEq(bobTokenABalanceAfterTokenToExchangeTransfer, bobTokenABalanceAfterLiquidityAdded - tokenAToSellByBob);
        assertEq(bobTokenBBalanceAfterTokenToExchangeTransfer, bobTokenBBalanceAfterLiquidityAdded);
        assertEq(userEthBalanceAfterTokenToExchangeTransfer, userEthBalanceAfterLiquidityAdded);
        assertEq(userTokenABalanceAfterTokenToExchangeTransfer, userTokenABalanceAfterLiquidityAdded);
        assertEq(
            userTokenBBalanceAfterTokenToExchangeTransfer, userTokenBBalanceAfterLiquidityAdded + actualTokenBBought
        );
    }

    ////////////////////////////////////////
    //tokenToExchangeOutputSwap           //
    ////////////////////////////////////////
    function test__tokenToExchangeOutputSwapIntegrationTestExecutedSuccessfully()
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
            exchangeA.tokenToExchangeOutputSwap(tokenBToBuy, maxTokenAToSell, deadline, address(exchangeB));
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterTokenToExchangeSwap = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterTokenToExchangeSwap = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceAfterTokenToExchangeSwap = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceAfterTokenToExchangeSwap = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceAfterTokenToExchangeSwap = alice.balance;
        uint256 aliceTokenABalanceAfterTokenToExchangeSwap = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceAfterTokenToExchangeSwap = tokenB.balanceOf(alice);
        uint256 bobEthBalanceAfterTokenToExchangeSwap = bob.balance;
        uint256 bobTokenABalanceAfterTokenToExchangeSwap = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceAfterTokenToExchangeSwap = tokenB.balanceOf(bob);

        assertEq(
            exchangeAEthBalanceAfterTokenToExchangeSwap,
            exchangeAEthBalanceAfterLiquidityAdded - expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeATokenBalanceAfterTokenToExchangeSwap,
            exchangeATokenBalanceAfterLiquidityAdded + expectedTokenAToSell
        );
        assertEq(
            exchangeBEthBalanceAfterTokenToExchangeSwap,
            exchangeBEthBalanceAfterLiquidityAdded + expectedEthAmountInThisTransaction
        );
        assertEq(exchangeBTokenBalanceAfterTokenToExchangeSwap, exchangeBTokenBalanceAfterLiquidityAdded - tokenBToBuy);
        assertEq(aliceEthBalanceAfterTokenToExchangeSwap, aliceEthBalanceAfterLiquidityAdded);
        assertEq(aliceTokenABalanceAfterTokenToExchangeSwap, aliceTokenABalanceAfterLiquidityAdded);
        assertEq(aliceTokenBBalanceAfterTokenToExchangeSwap, aliceTokenBBalanceAfterLiquidityAdded);
        assertEq(bobEthBalanceAfterTokenToExchangeSwap, bobEthBalanceAfterLiquidityAdded);
        assertEq(bobTokenABalanceAfterTokenToExchangeSwap, bobTokenABalanceAfterLiquidityAdded - expectedTokenAToSell);
        assertEq(bobTokenBBalanceAfterTokenToExchangeSwap, bobTokenBBalanceAfterLiquidityAdded + tokenBToBuy);

        assertEq(expectedTokenAToSell, actualTokenASold);
    }

    ////////////////////////////////////////
    //tokenToExchangeOutputTransfer       //
    ////////////////////////////////////////
    function test__tokenToExchangeOutputTransferIntegrationTestExecutedSuccessfully()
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
            exchangeA.tokenToExchangeOutputTransfer(tokenBToBuy, maxTokenAToSell, deadline, user, address(exchangeB));
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterTokenToExchangeTransfer = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterTokenToExchangeTransfer = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthBalanceAfterTokenToExchangeTransfer = address(exchangeB).balance;
        uint256 exchangeBTokenBalanceAfterTokenToExchangeTransfer = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthBalanceAfterTokenToExchangeTransfer = alice.balance;
        uint256 aliceTokenABalanceAfterTokenToExchangeTransfer = tokenA.balanceOf(alice);
        uint256 aliceTokenBBalanceAfterTokenToExchangeTransfer = tokenB.balanceOf(alice);
        uint256 bobEthBalanceAfterTokenToExchangeTransfer = bob.balance;
        uint256 bobTokenABalanceAfterTokenToExchangeTransfer = tokenA.balanceOf(bob);
        uint256 bobTokenBBalanceAfterTokenToExchangeTransfer = tokenB.balanceOf(bob);
        uint256 userEthBalanceAfterTokenToExchangeTransfer = user.balance;
        uint256 userTokenABalanceAfterTokenToExchangeTransfer = tokenA.balanceOf(user);
        uint256 userTokenBBalanceAfterTokenToExchangeTransfer = tokenB.balanceOf(user);

        assertEq(
            exchangeAEthBalanceAfterTokenToExchangeTransfer,
            exchangeAEthBalanceAfterLiquidityAdded - expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeATokenBalanceAfterTokenToExchangeTransfer,
            exchangeATokenBalanceAfterLiquidityAdded + expectedTokenAToSell
        );
        assertEq(
            exchangeBEthBalanceAfterTokenToExchangeTransfer,
            exchangeBEthBalanceAfterLiquidityAdded + expectedEthAmountInThisTransaction
        );
        assertEq(
            exchangeBTokenBalanceAfterTokenToExchangeTransfer, exchangeBTokenBalanceAfterLiquidityAdded - tokenBToBuy
        );
        assertEq(aliceEthBalanceAfterTokenToExchangeTransfer, aliceEthBalanceAfterLiquidityAdded);
        assertEq(aliceTokenABalanceAfterTokenToExchangeTransfer, aliceTokenABalanceAfterLiquidityAdded);
        assertEq(aliceTokenBBalanceAfterTokenToExchangeTransfer, aliceTokenBBalanceAfterLiquidityAdded);
        assertEq(bobEthBalanceAfterTokenToExchangeTransfer, bobEthBalanceAfterLiquidityAdded);
        assertEq(
            bobTokenABalanceAfterTokenToExchangeTransfer, bobTokenABalanceAfterLiquidityAdded - expectedTokenAToSell
        );
        assertEq(bobTokenBBalanceAfterTokenToExchangeTransfer, bobTokenBBalanceAfterLiquidityAdded);
        assertEq(userEthBalanceAfterTokenToExchangeTransfer, userEthBalanceAfterLiquidityAdded);
        assertEq(userTokenABalanceAfterTokenToExchangeTransfer, userTokenABalanceAfterLiquidityAdded);
        assertEq(userTokenBBalanceAfterTokenToExchangeTransfer, userTokenBBalanceAfterLiquidityAdded + tokenBToBuy);

        assertEq(expectedTokenAToSell, actualTokenASold);
    }
}
