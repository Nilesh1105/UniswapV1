// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {BaseIntegrationTest} from "./BaseIntegrationTest.t.sol";

contract TokenToEthIntegrationTest is BaseIntegrationTest {
    ////////////////////////////////////////
    //tokenToEthInputSwap                 //
    ////////////////////////////////////////
    function test__tokenToEthInputSwapExecutedSuccessfullyIntegrationTest()
        public
        fundAlice(10000 ether, 20000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthBalanceBeforeAnything = alice.balance;
        uint256 aliceTokenABalanceBeforeAnything = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceBeforeAnything = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceBeforeAnything = bob.balance;
        uint256 bobTokenABalanceBeforeAnything = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceBeforeAnything = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceBeforeAnything = address(exchangeA).balance;
        uint256 exchangeATokenABalanceBeforeAnything = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceBeforeAnything, 10000 ether);
        assertEq(aliceTokenABalanceBeforeAnything, 20000000 ether);
        assertEq(aliceLPTokenBalanceBeforeAnything, 0);
        assertEq(bobEthBalanceBeforeAnything, 500 ether);
        assertEq(bobTokenABalanceBeforeAnything, 1000000 ether);
        assertEq(bobLPTokenBalanceBeforeAnything, 0);
        assertEq(exchangeAEthBalanceBeforeAnything, 0);
        assertEq(exchangeATokenABalanceBeforeAnything, 0);

        uint256 aliceEthToAddLiquidity = 7000 ether;
        uint256 aliceMaxTokenAToAddLiquidity = 14000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceMaxTokenAToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthToAddLiquidity}(0, aliceMaxTokenAToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 aliceEthBalanceAfterLiquidityAdded = alice.balance;
        uint256 aliceTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfterLiquidityAdded = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceAfterLiquidityAdded = bob.balance;
        uint256 bobTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceAfterLiquidityAdded = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceAfterLiquidityAdded = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfterLiquidityAdded = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfterLiquidityAdded, aliceEthBalanceBeforeAnything - aliceEthToAddLiquidity);
        assertEq(aliceTokenABalanceAfterLiquidityAdded, aliceTokenABalanceBeforeAnything - aliceMaxTokenAToAddLiquidity);
        assertEq(aliceLPTokenBalanceAfterLiquidityAdded, aliceEthToAddLiquidity);
        assertEq(bobEthBalanceAfterLiquidityAdded, bobEthBalanceBeforeAnything);
        assertEq(bobTokenABalanceAfterLiquidityAdded, bobTokenABalanceBeforeAnything);
        assertEq(bobLPTokenBalanceAfterLiquidityAdded, bobLPTokenBalanceBeforeAnything);
        assertEq(exchangeAEthBalanceAfterLiquidityAdded, aliceEthToAddLiquidity);
        assertEq(exchangeATokenABalanceAfterLiquidityAdded, aliceMaxTokenAToAddLiquidity);

        uint256 bobMaxTokenAToSell = 20000 ether;
        uint256 bobMinEthToBuy = exchangeA.getTokenToEthInputPrice(bobMaxTokenAToSell);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), bobMaxTokenAToSell);
        uint256 actualEthBought = exchangeA.tokenToEthInputSwap(bobMaxTokenAToSell, bobMinEthToBuy, deadline);
        vm.stopPrank();

        uint256 aliceEthBalanceAfterSwap = alice.balance;
        uint256 aliceTokenABalanceAfterSwap = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfterSwap = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceAfterSwap = bob.balance;
        uint256 bobTokenABalanceAfterSwap = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceAfterSwap = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceAfterSwap = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfterSwap = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfterSwap, aliceEthBalanceBeforeAnything - aliceEthToAddLiquidity);
        assertEq(aliceTokenABalanceAfterSwap, aliceTokenABalanceBeforeAnything - aliceMaxTokenAToAddLiquidity);
        assertEq(aliceLPTokenBalanceAfterSwap, aliceEthToAddLiquidity);
        assertEq(bobEthBalanceAfterSwap, bobEthBalanceBeforeAnything + actualEthBought);
        assertEq(bobTokenABalanceAfterSwap, bobTokenABalanceBeforeAnything - bobMaxTokenAToSell);
        assertEq(bobLPTokenBalanceAfterSwap, bobLPTokenBalanceBeforeAnything);
        assertEq(exchangeAEthBalanceAfterSwap, aliceEthToAddLiquidity - actualEthBought);
        assertEq(exchangeATokenABalanceAfterSwap, aliceMaxTokenAToAddLiquidity + bobMaxTokenAToSell);
    }

    function test__tokenToEthInputSwapRevertsIfMinEthToBuyIsMoreThanActualEthReceived()
        public
        fundAlice(10000 ether, 20000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthToAddLiquidity = 7000 ether;
        uint256 aliceMaxTokenAToAddLiquidity = 14000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceMaxTokenAToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthToAddLiquidity}(0, aliceMaxTokenAToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 bobMaxTokenAToSell = 20000 ether;
        uint256 actualEthBought = exchangeA.getTokenToEthInputPrice(bobMaxTokenAToSell);
        uint256 minEthToBuy = actualEthBought + 1 ether;

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), 20000 ether);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientEthBought.selector, minEthToBuy, actualEthBought
            )
        );
        exchangeA.tokenToEthInputSwap(bobMaxTokenAToSell, minEthToBuy, deadline);
        vm.stopPrank();
    }

    function test__tokenToEthInputSwapRevertsIfDeadlineIsPassed()
        public
        fundAlice(10000 ether, 20000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthToAddLiquidity = 7000 ether;
        uint256 aliceMaxTokenAToAddLiquidity = 14000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceMaxTokenAToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthToAddLiquidity}(0, aliceMaxTokenAToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 bobMaxTokenAToSell = 20000 ether;
        uint256 actualEthBought = exchangeA.getTokenToEthInputPrice(bobMaxTokenAToSell);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), 20000 ether);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, deadline - 1, deadline
            )
        );
        exchangeA.tokenToEthInputSwap(bobMaxTokenAToSell, actualEthBought, deadline - 1);
        vm.stopPrank();
    }

    ////////////////////////////////////////
    //tokenToEthInputTransfer             //
    ////////////////////////////////////////
    function test__tokenToEthInputTransferExecutedSuccessfullyIntegrationTest()
        public
        fundAlice(10000 ether, 20000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthBalanceBeforeAnything = alice.balance;
        uint256 aliceTokenABalanceBeforeAnything = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceBeforeAnything = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceBeforeAnything = bob.balance;
        uint256 bobTokenABalanceBeforeAnything = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceBeforeAnything = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceBeforeAnything = address(exchangeA).balance;
        uint256 exchangeATokenABalanceBeforeAnything = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceBeforeAnything, 10000 ether);
        assertEq(aliceTokenABalanceBeforeAnything, 20000000 ether);
        assertEq(aliceLPTokenBalanceBeforeAnything, 0);
        assertEq(bobEthBalanceBeforeAnything, 500 ether);
        assertEq(bobTokenABalanceBeforeAnything, 1000000 ether);
        assertEq(bobLPTokenBalanceBeforeAnything, 0);
        assertEq(exchangeAEthBalanceBeforeAnything, 0);
        assertEq(exchangeATokenABalanceBeforeAnything, 0);

        uint256 aliceEthToAddLiquidity = 7000 ether;
        uint256 aliceMaxTokenAToAddLiquidity = 14000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceMaxTokenAToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthToAddLiquidity}(0, aliceMaxTokenAToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 aliceEthBalanceAfterLiquidityAdded = alice.balance;
        uint256 aliceTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfterLiquidityAdded = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceAfterLiquidityAdded = bob.balance;
        uint256 bobTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceAfterLiquidityAdded = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceAfterLiquidityAdded = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfterLiquidityAdded = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfterLiquidityAdded, aliceEthBalanceBeforeAnything - aliceEthToAddLiquidity);
        assertEq(aliceTokenABalanceAfterLiquidityAdded, aliceTokenABalanceBeforeAnything - aliceMaxTokenAToAddLiquidity);
        assertEq(aliceLPTokenBalanceAfterLiquidityAdded, aliceEthToAddLiquidity);
        assertEq(bobEthBalanceAfterLiquidityAdded, bobEthBalanceBeforeAnything);
        assertEq(bobTokenABalanceAfterLiquidityAdded, bobTokenABalanceBeforeAnything);
        assertEq(bobLPTokenBalanceAfterLiquidityAdded, bobLPTokenBalanceBeforeAnything);
        assertEq(exchangeAEthBalanceAfterLiquidityAdded, aliceEthToAddLiquidity);
        assertEq(exchangeATokenABalanceAfterLiquidityAdded, aliceMaxTokenAToAddLiquidity);

        address user = makeAddr("user");
        uint256 bobMaxTokenAToSell = 20000 ether;
        uint256 bobMinEthToBuy = exchangeA.getTokenToEthInputPrice(bobMaxTokenAToSell);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), bobMaxTokenAToSell);
        uint256 actualEthBought = exchangeA.tokenToEthInputTransfer(bobMaxTokenAToSell, bobMinEthToBuy, deadline, user);
        vm.stopPrank();

        uint256 aliceEthBalanceAfterSwap = alice.balance;
        uint256 aliceTokenABalanceAfterSwap = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfterSwap = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceAfterSwap = bob.balance;
        uint256 bobTokenABalanceAfterSwap = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceAfterSwap = exchangeA.balanceOf(bob);
        uint256 userEthBalanceAfterSwap = user.balance;
        uint256 userTokenABalanceAfterSwap = tokenA.balanceOf(user);
        uint256 userLPTokenBalanceAfterSwap = exchangeA.balanceOf(user);
        uint256 exchangeAEthBalanceAfterSwap = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfterSwap = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfterSwap, aliceEthBalanceBeforeAnything - aliceEthToAddLiquidity);
        assertEq(aliceTokenABalanceAfterSwap, aliceTokenABalanceBeforeAnything - aliceMaxTokenAToAddLiquidity);
        assertEq(aliceLPTokenBalanceAfterSwap, aliceEthToAddLiquidity);
        assertEq(bobEthBalanceAfterSwap, bobEthBalanceBeforeAnything);
        assertEq(bobTokenABalanceAfterSwap, bobTokenABalanceBeforeAnything - bobMaxTokenAToSell);
        assertEq(bobLPTokenBalanceAfterSwap, bobLPTokenBalanceBeforeAnything);
        assertEq(userEthBalanceAfterSwap, bobMinEthToBuy);
        assertEq(userTokenABalanceAfterSwap, 0);
        assertEq(userLPTokenBalanceAfterSwap, 0);
        assertEq(exchangeAEthBalanceAfterSwap, aliceEthToAddLiquidity - actualEthBought);
        assertEq(exchangeATokenABalanceAfterSwap, aliceMaxTokenAToAddLiquidity + bobMaxTokenAToSell);
    }

    function test__tokenToEthInputTransferRevertsIfMinEthToBuyIsMoreThanActualEthReceived()
        public
        fundAlice(10000 ether, 20000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthToAddLiquidity = 7000 ether;
        uint256 aliceMaxTokenAToAddLiquidity = 14000000 ether;
        uint256 deadline = block.timestamp;
        address user = makeAddr("user");

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceMaxTokenAToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthToAddLiquidity}(0, aliceMaxTokenAToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 bobMaxTokenAToSell = 20000 ether;
        uint256 actualEthBought = exchangeA.getTokenToEthInputPrice(bobMaxTokenAToSell);
        uint256 minEthToBuy = actualEthBought + 1 ether;

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), 20000 ether);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientEthBought.selector, minEthToBuy, actualEthBought
            )
        );
        exchangeA.tokenToEthInputTransfer(bobMaxTokenAToSell, minEthToBuy, deadline, user);
        vm.stopPrank();
    }

    function test__tokenToEthInputTransferRevertsIfDeadlineIsPassed()
        public
        fundAlice(10000 ether, 20000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthToAddLiquidity = 7000 ether;
        uint256 aliceMaxTokenAToAddLiquidity = 14000000 ether;
        uint256 deadline = block.timestamp;
        address user = makeAddr("user");

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceMaxTokenAToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthToAddLiquidity}(0, aliceMaxTokenAToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 bobMaxTokenAToSell = 20000 ether;
        uint256 actualEthBought = exchangeA.getTokenToEthInputPrice(bobMaxTokenAToSell);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), 20000 ether);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, deadline - 1, deadline
            )
        );
        exchangeA.tokenToEthInputTransfer(bobMaxTokenAToSell, actualEthBought, deadline - 1, user);
        vm.stopPrank();
    }

    ////////////////////////////////////////
    //tokenToEthOutputSwap                //
    ////////////////////////////////////////
    function test__tokenToEthOutputSwapExecutedSuccessfullyIntegrationTest()
        public
        fundAlice(10000 ether, 20000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthBalanceBeforeAnything = alice.balance;
        uint256 aliceTokenABalanceBeforeAnything = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceBeforeAnything = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceBeforeAnything = bob.balance;
        uint256 bobTokenABalanceBeforeAnything = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceBeforeAnything = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceBeforeAnything = address(exchangeA).balance;
        uint256 exchangeATokenABalanceBeforeAnything = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceBeforeAnything, 10000 ether);
        assertEq(aliceTokenABalanceBeforeAnything, 20000000 ether);
        assertEq(aliceLPTokenBalanceBeforeAnything, 0);
        assertEq(bobEthBalanceBeforeAnything, 500 ether);
        assertEq(bobTokenABalanceBeforeAnything, 1000000 ether);
        assertEq(bobLPTokenBalanceBeforeAnything, 0);
        assertEq(exchangeAEthBalanceBeforeAnything, 0);
        assertEq(exchangeATokenABalanceBeforeAnything, 0);

        uint256 aliceEthToAddLiquidity = 7000 ether;
        uint256 aliceMaxTokenAToAddLiquidity = 14000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceMaxTokenAToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthToAddLiquidity}(0, aliceMaxTokenAToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 aliceEthBalanceAfterLiquidityAdded = alice.balance;
        uint256 aliceTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfterLiquidityAdded = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceAfterLiquidityAdded = bob.balance;
        uint256 bobTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceAfterLiquidityAdded = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceAfterLiquidityAdded = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfterLiquidityAdded = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfterLiquidityAdded, aliceEthBalanceBeforeAnything - aliceEthToAddLiquidity);
        assertEq(aliceTokenABalanceAfterLiquidityAdded, aliceTokenABalanceBeforeAnything - aliceMaxTokenAToAddLiquidity);
        assertEq(aliceLPTokenBalanceAfterLiquidityAdded, aliceEthToAddLiquidity);
        assertEq(bobEthBalanceAfterLiquidityAdded, bobEthBalanceBeforeAnything);
        assertEq(bobTokenABalanceAfterLiquidityAdded, bobTokenABalanceBeforeAnything);
        assertEq(bobLPTokenBalanceAfterLiquidityAdded, bobLPTokenBalanceBeforeAnything);
        assertEq(exchangeAEthBalanceAfterLiquidityAdded, aliceEthToAddLiquidity);
        assertEq(exchangeATokenABalanceAfterLiquidityAdded, aliceMaxTokenAToAddLiquidity);

        uint256 exactEthToBuy = 100 ether;
        uint256 tokenRequiredToBuyExactEth = exchangeA.getTokenToEthOutputPrice(exactEthToBuy);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), tokenRequiredToBuyExactEth);
        uint256 exactTokenSold = exchangeA.tokenToEthOutputSwap(tokenRequiredToBuyExactEth, exactEthToBuy, deadline);
        vm.stopPrank();

        uint256 aliceEthBalanceAfterSwap = alice.balance;
        uint256 aliceTokenABalanceAfterSwap = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfterSwap = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceAfterSwap = bob.balance;
        uint256 bobTokenABalanceAfterSwap = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceAfterSwap = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceAfterSwap = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfterSwap = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfterSwap, aliceEthBalanceBeforeAnything - aliceEthToAddLiquidity);
        assertEq(aliceTokenABalanceAfterSwap, aliceTokenABalanceBeforeAnything - aliceMaxTokenAToAddLiquidity);
        assertEq(aliceLPTokenBalanceAfterSwap, aliceEthToAddLiquidity);
        assertEq(bobEthBalanceAfterSwap, bobEthBalanceBeforeAnything + exactEthToBuy);
        assertEq(bobTokenABalanceAfterSwap, bobTokenABalanceBeforeAnything - tokenRequiredToBuyExactEth);
        assertEq(bobLPTokenBalanceAfterSwap, bobLPTokenBalanceBeforeAnything);
        assertEq(exchangeAEthBalanceAfterSwap, aliceEthToAddLiquidity - exactEthToBuy);
        assertEq(exchangeATokenABalanceAfterSwap, aliceMaxTokenAToAddLiquidity + tokenRequiredToBuyExactEth);
        assertEq(exactTokenSold, tokenRequiredToBuyExactEth);
    }

    function test__tokenToEthOutputSwapRevertsIfActualTokensSoldIsMoreThanMaxTokenToSellLimit()
        public
        fundAlice(10000 ether, 20000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthToAddLiquidity = 7000 ether;
        uint256 aliceMaxTokenAToAddLiquidity = 14000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceMaxTokenAToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthToAddLiquidity}(0, aliceMaxTokenAToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 exactEthToBuy = 100 ether;
        uint256 tokenRequiredToBuyExactEth = exchangeA.getTokenToEthOutputPrice(exactEthToBuy);
        uint256 maxTokenToSell = tokenRequiredToBuyExactEth - 1 ether;

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), tokenRequiredToBuyExactEth);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__ActualTokensSoldIsMoreThanTokenToSellLimit.selector,
                tokenRequiredToBuyExactEth,
                maxTokenToSell
            )
        );
        exchangeA.tokenToEthOutputSwap(maxTokenToSell, exactEthToBuy, deadline);
        vm.stopPrank();
    }

    function test__tokenToEthOutputSwapRevertsIfDeadlineIsPassed()
        public
        fundAlice(10000 ether, 20000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthToAddLiquidity = 7000 ether;
        uint256 aliceMaxTokenAToAddLiquidity = 14000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceMaxTokenAToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthToAddLiquidity}(0, aliceMaxTokenAToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 exactEthToBuy = 100 ether;
        uint256 tokenRequiredToBuyExactEth = exchangeA.getTokenToEthOutputPrice(exactEthToBuy);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), tokenRequiredToBuyExactEth);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, deadline - 1, block.timestamp
            )
        );
        exchangeA.tokenToEthOutputSwap(tokenRequiredToBuyExactEth, exactEthToBuy, deadline - 1);
        vm.stopPrank();
    }

    ////////////////////////////////////////
    //tokenToEthOutputTransfer            //
    ////////////////////////////////////////
    function test__tokenToEthOutputTransferExecutedSuccessfullyIntegrationTest()
        public
        fundAlice(10000 ether, 20000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        address user = makeAddr("user");

        // uint256 aliceEthBalanceBeforeAnything = alice.balance;
        // uint256 aliceTokenABalanceBeforeAnything = tokenA.balanceOf(alice);
        // uint256 aliceLPTokenBalanceBeforeAnything = exchangeA.balanceOf(alice);
        // uint256 bobEthBalanceBeforeAnything = bob.balance;
        // uint256 bobTokenABalanceBeforeAnything = tokenA.balanceOf(bob);
        // uint256 bobLPTokenBalanceBeforeAnything = exchangeA.balanceOf(bob);
        // uint256 userEthBalanceBeforeAnything = user.balance;
        // uint256 userTokenABalanceBeforeAnything = tokenA.balanceOf(user);
        // uint256 userLPTokenBalanceBeforeAnything = exchangeA.balanceOf(user);
        // uint256 exchangeAEthBalanceBeforeAnything = address(exchangeA).balance;
        // uint256 exchangeATokenABalanceBeforeAnything = tokenA.balanceOf(address(exchangeA));

        // assertEq(aliceEthBalanceBeforeAnything, 10000 ether);
        // assertEq(aliceTokenABalanceBeforeAnything, 20000000 ether);
        // assertEq(aliceLPTokenBalanceBeforeAnything, 0);
        // assertEq(bobEthBalanceBeforeAnything, 500 ether);
        // assertEq(bobTokenABalanceBeforeAnything, 1000000 ether);
        // assertEq(bobLPTokenBalanceBeforeAnything, 0);
        // assertEq(userEthBalanceBeforeAnything, 0);
        // assertEq(userTokenABalanceBeforeAnything, 0);
        // assertEq(userLPTokenBalanceBeforeAnything, 0);
        // assertEq(exchangeAEthBalanceBeforeAnything, 0);
        // assertEq(exchangeATokenABalanceBeforeAnything, 0);

        uint256 aliceEthToAddLiquidity = 7000 ether;
        uint256 aliceMaxTokenAToAddLiquidity = 14000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceMaxTokenAToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthToAddLiquidity}(0, aliceMaxTokenAToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 aliceEthBalanceAfterLiquidityAdded = alice.balance;
        uint256 aliceTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfterLiquidityAdded = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceAfterLiquidityAdded = bob.balance;
        uint256 bobTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceAfterLiquidityAdded = exchangeA.balanceOf(bob);
        uint256 userEthBalanceAfterLiquidityAdded = user.balance;
        uint256 userTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(user);
        uint256 userLPTokenBalanceAfterLiquidityAdded = exchangeA.balanceOf(user);
        uint256 exchangeAEthBalanceAfterLiquidityAdded = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfterLiquidityAdded = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfterLiquidityAdded, 10000 ether - aliceEthToAddLiquidity);
        assertEq(aliceTokenABalanceAfterLiquidityAdded, 20000000 ether - aliceMaxTokenAToAddLiquidity);
        assertEq(aliceLPTokenBalanceAfterLiquidityAdded, aliceEthToAddLiquidity);
        assertEq(bobEthBalanceAfterLiquidityAdded, 500 ether);
        assertEq(bobTokenABalanceAfterLiquidityAdded, 1000000 ether);
        assertEq(bobLPTokenBalanceAfterLiquidityAdded, 0);
        assertEq(userEthBalanceAfterLiquidityAdded, 0);
        assertEq(userTokenABalanceAfterLiquidityAdded, 0);
        assertEq(userLPTokenBalanceAfterLiquidityAdded, 0);
        assertEq(exchangeAEthBalanceAfterLiquidityAdded, aliceEthToAddLiquidity);
        assertEq(exchangeATokenABalanceAfterLiquidityAdded, aliceMaxTokenAToAddLiquidity);

        uint256 exactEthToBuy = 100 ether;
        uint256 tokenRequiredToBuyExactEth = exchangeA.getTokenToEthOutputPrice(exactEthToBuy);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), tokenRequiredToBuyExactEth);
        uint256 exactTokenSold =
            exchangeA.tokenToEthOutputTransfer(tokenRequiredToBuyExactEth, exactEthToBuy, deadline, user);
        vm.stopPrank();

        uint256 aliceEthBalanceAfterSwap = alice.balance;
        uint256 aliceTokenABalanceAfterSwap = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfterSwap = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceAfterSwap = bob.balance;
        uint256 bobTokenABalanceAfterSwap = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceAfterSwap = exchangeA.balanceOf(bob);
        uint256 userEthBalanceAfterSwap = user.balance;
        uint256 userTokenABalanceAfterSwap = tokenA.balanceOf(user);
        uint256 userLPTokenBalanceAfterSwap = exchangeA.balanceOf(user);
        uint256 exchangeAEthBalanceAfterSwap = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfterSwap = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfterSwap, 10000 ether - aliceEthToAddLiquidity);
        assertEq(aliceTokenABalanceAfterSwap, 20000000 ether - aliceMaxTokenAToAddLiquidity);
        assertEq(aliceLPTokenBalanceAfterSwap, aliceEthToAddLiquidity);
        assertEq(bobEthBalanceAfterSwap, 500 ether);
        assertEq(bobTokenABalanceAfterSwap, 1000000 ether - tokenRequiredToBuyExactEth);
        assertEq(bobLPTokenBalanceAfterSwap, 0);
        assertEq(userEthBalanceAfterSwap, exactEthToBuy);
        assertEq(userTokenABalanceAfterSwap, 0);
        assertEq(userLPTokenBalanceAfterSwap, 0);
        assertEq(exchangeAEthBalanceAfterSwap, aliceEthToAddLiquidity - exactEthToBuy);
        assertEq(exchangeATokenABalanceAfterSwap, aliceMaxTokenAToAddLiquidity + tokenRequiredToBuyExactEth);
        assertEq(exactTokenSold, tokenRequiredToBuyExactEth);
    }

    function test__tokenToEthOutputTransferRevertsIfActualTokensSoldIsMoreThanMaxTokenToSellLimit()
        public
        fundAlice(10000 ether, 20000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        address user = makeAddr("user");

        uint256 aliceEthToAddLiquidity = 7000 ether;
        uint256 aliceMaxTokenAToAddLiquidity = 14000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceMaxTokenAToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthToAddLiquidity}(0, aliceMaxTokenAToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 exactEthToBuy = 100 ether;
        uint256 tokenRequiredToBuyExactEth = exchangeA.getTokenToEthOutputPrice(exactEthToBuy);
        uint256 maxTokenToSell = tokenRequiredToBuyExactEth - 1 ether;

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), tokenRequiredToBuyExactEth);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__ActualTokensSoldIsMoreThanTokenToSellLimit.selector,
                tokenRequiredToBuyExactEth,
                maxTokenToSell
            )
        );
        exchangeA.tokenToEthOutputTransfer(maxTokenToSell, exactEthToBuy, deadline, user);
        vm.stopPrank();
    }

    function test__tokenToEthOutputTransferRevertsIfDeadlineIsPassed()
        public
        fundAlice(10000 ether, 20000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        address user = makeAddr("user");
        uint256 aliceEthToAddLiquidity = 7000 ether;
        uint256 aliceMaxTokenAToAddLiquidity = 14000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceMaxTokenAToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthToAddLiquidity}(0, aliceMaxTokenAToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 exactEthToBuy = 100 ether;
        uint256 tokenRequiredToBuyExactEth = exchangeA.getTokenToEthOutputPrice(exactEthToBuy);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), tokenRequiredToBuyExactEth);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, deadline - 1, block.timestamp
            )
        );
        exchangeA.tokenToEthOutputTransfer(tokenRequiredToBuyExactEth, exactEthToBuy, deadline - 1, user);
        vm.stopPrank();
    }
}
