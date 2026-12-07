// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {console} from "forge-std/console.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {BaseIntegrationTest} from "./BaseIntegrationTest.t.sol";

contract EthToTokenIntegrationTest is BaseIntegrationTest {
    ////////////////////////////////////////
    //ethToTokenInputSwap                 //
    ////////////////////////////////////////
    function test__ethToTokenInputSwapReturnsExpetcedAmountIntegrationTest()
        public
        fundAlice(2000 ether, 4000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthAmountToAddLiquidity = 1500 ether;
        uint256 aliceTokenAAmountToAddLiquidity = 3000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenAAmountToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthAmountToAddLiquidity}(0, aliceTokenAAmountToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 bobEthAmountToSwap = 50 ether;
        uint256 expectedTokenToReceive = exchangeA.getEthToTokenInputPrice(bobEthAmountToSwap);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), expectedTokenToReceive + 1 ether);
        uint256 actualTokenReceived =
            exchangeA.ethToTokenInputSwap{value: bobEthAmountToSwap}(expectedTokenToReceive - 1 ether, deadline);
        vm.stopPrank();

        assertEq(actualTokenReceived, expectedTokenToReceive);
    }

    function test__ethToTokenInputSwapExecutedSuccessfullyIntegrationTest()
        public
        fundAlice(2000 ether, 4000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 exchangeAEthBalanceBefore = address(exchangeA).balance;
        uint256 exchangeATokenBalanceBefore = tokenA.balanceOf(address(exchangeA));
        uint256 aliceEthBalanceBefore = address(alice).balance;
        uint256 aliceTokenABalanceBefore = tokenA.balanceOf(address(alice));
        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenABalanceBefore = tokenA.balanceOf(bob);

        assertEq(exchangeAEthBalanceBefore, 0);
        assertEq(exchangeATokenBalanceBefore, 0);
        assertEq(aliceEthBalanceBefore, 2000 ether);
        assertEq(aliceTokenABalanceBefore, 4000000 ether);
        assertEq(bobEthBalanceBefore, 500 ether);
        assertEq(bobTokenABalanceBefore, 1000000 ether);

        uint256 aliceEthAmountToAddLiquidity = 1500 ether;
        uint256 aliceTokenAAmountToAddLiquidity = 3000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenAAmountToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthAmountToAddLiquidity}(0, aliceTokenAAmountToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterLiquidityAdded = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterLiquidityAdded = tokenA.balanceOf(address(exchangeA));
        uint256 aliceEthBalanceAfterLiquidityAdded = address(alice).balance;
        uint256 aliceTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(address(alice));
        uint256 bobEthBalanceAfterLiquidityAdded = bob.balance;
        uint256 bobTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(bob);

        assertEq(exchangeAEthBalanceAfterLiquidityAdded, aliceEthAmountToAddLiquidity);
        assertEq(exchangeAEthBalanceAfterLiquidityAdded, 1500 ether);
        assertEq(exchangeATokenBalanceAfterLiquidityAdded, aliceTokenAAmountToAddLiquidity);
        assertEq(exchangeATokenBalanceAfterLiquidityAdded, 3000000 ether);
        assertEq(aliceEthBalanceAfterLiquidityAdded, aliceEthBalanceBefore - aliceEthAmountToAddLiquidity);
        assertEq(aliceTokenABalanceAfterLiquidityAdded, aliceTokenABalanceBefore - aliceTokenAAmountToAddLiquidity);
        assertEq(bobEthBalanceAfterLiquidityAdded, 500 ether);
        assertEq(bobTokenABalanceAfterLiquidityAdded, 1000000 ether);

        uint256 bobEthAmountToSwap = 50 ether;
        uint256 expectedTokenToReceive = exchangeA.getEthToTokenInputPrice(bobEthAmountToSwap);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), expectedTokenToReceive + 1 ether);
        uint256 actualTokenReceived =
            exchangeA.ethToTokenInputSwap{value: bobEthAmountToSwap}(expectedTokenToReceive - 1 ether, deadline);
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterSwap = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterSwap = tokenA.balanceOf(address(exchangeA));
        uint256 aliceEthBalanceAfterSwap = address(alice).balance;
        uint256 aliceTokenABalanceAfterSwap = tokenA.balanceOf(address(alice));
        uint256 bobEthBalanceAfterSwap = bob.balance;
        uint256 bobTokenABalanceAfterSwap = tokenA.balanceOf(bob);

        assertEq(exchangeAEthBalanceAfterSwap, aliceEthAmountToAddLiquidity + bobEthAmountToSwap);
        assertEq(exchangeATokenBalanceAfterSwap, aliceTokenAAmountToAddLiquidity - expectedTokenToReceive);
        assertEq(aliceEthBalanceAfterSwap, aliceEthBalanceBefore - aliceEthAmountToAddLiquidity);
        assertEq(aliceTokenABalanceAfterSwap, aliceTokenABalanceBefore - aliceTokenAAmountToAddLiquidity);
        assertEq(bobEthBalanceAfterSwap, bobEthBalanceAfterLiquidityAdded - bobEthAmountToSwap);
        assertEq(bobTokenABalanceAfterSwap, bobTokenABalanceAfterLiquidityAdded + actualTokenReceived);
    }

    function test__ethToTokenInputSwapRevertsIfActualTokensAreLessThanRequiredTokens()
        public
        fundAlice(2000 ether, 4000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthAmountToAddLiquidity = 1500 ether;
        uint256 aliceTokenAAmountToAddLiquidity = 3000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenAAmountToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthAmountToAddLiquidity}(0, aliceTokenAAmountToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 bobEthAmountToSwap = 50 ether;
        uint256 expectedTokenToReceive = exchangeA.getEthToTokenInputPrice(bobEthAmountToSwap);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), expectedTokenToReceive + 1 ether);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientTokensBought.selector,
                expectedTokenToReceive,
                expectedTokenToReceive + 1 ether
            )
        );
        exchangeA.ethToTokenInputSwap{value: bobEthAmountToSwap}(expectedTokenToReceive + 1 ether, deadline);
        vm.stopPrank();
    }

    function test__ethToTokenInputSwapRevertsIfDeadlineIsPassed()
        public
        fundAlice(2000 ether, 4000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthAmountToAddLiquidity = 1500 ether;
        uint256 aliceTokenAAmountToAddLiquidity = 3000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenAAmountToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthAmountToAddLiquidity}(0, aliceTokenAAmountToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 bobEthAmountToSwap = 50 ether;
        uint256 expectedTokenToReceive = exchangeA.getEthToTokenInputPrice(bobEthAmountToSwap);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), expectedTokenToReceive + 1 ether);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, deadline - 1, block.timestamp
            )
        );
        exchangeA.ethToTokenInputSwap{value: bobEthAmountToSwap}(expectedTokenToReceive, deadline - 1);
        vm.stopPrank();
    }

    ////////////////////////////////////////
    //ethToTokenInputTransfer             //
    ////////////////////////////////////////
    function test__ethToTokenInputTransferExecutedSuccessfullyIntegrationTest()
        public
        fundAlice(2000 ether, 4000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 exchangeAEthBalanceBefore = address(exchangeA).balance;
        uint256 exchangeATokenBalanceBefore = tokenA.balanceOf(address(exchangeA));
        uint256 aliceEthBalanceBefore = address(alice).balance;
        uint256 aliceTokenABalanceBefore = tokenA.balanceOf(address(alice));
        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenABalanceBefore = tokenA.balanceOf(bob);

        assertEq(exchangeAEthBalanceBefore, 0);
        assertEq(exchangeATokenBalanceBefore, 0);
        assertEq(aliceEthBalanceBefore, 2000 ether);
        assertEq(aliceTokenABalanceBefore, 4000000 ether);
        assertEq(bobEthBalanceBefore, 500 ether);
        assertEq(bobTokenABalanceBefore, 1000000 ether);

        uint256 aliceEthAmountToAddLiquidity = 1500 ether;
        uint256 aliceTokenAAmountToAddLiquidity = 3000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenAAmountToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthAmountToAddLiquidity}(0, aliceTokenAAmountToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterLiquidityAdded = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterLiquidityAdded = tokenA.balanceOf(address(exchangeA));
        uint256 aliceEthBalanceAfterLiquidityAdded = address(alice).balance;
        uint256 aliceTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(address(alice));
        uint256 bobEthBalanceAfterLiquidityAdded = bob.balance;
        uint256 bobTokenABalanceAfterLiquidityAdded = tokenA.balanceOf(bob);

        assertEq(exchangeAEthBalanceAfterLiquidityAdded, aliceEthAmountToAddLiquidity);
        assertEq(exchangeAEthBalanceAfterLiquidityAdded, 1500 ether);
        assertEq(exchangeATokenBalanceAfterLiquidityAdded, aliceTokenAAmountToAddLiquidity);
        assertEq(exchangeATokenBalanceAfterLiquidityAdded, 3000000 ether);
        assertEq(aliceEthBalanceAfterLiquidityAdded, aliceEthBalanceBefore - aliceEthAmountToAddLiquidity);
        assertEq(aliceTokenABalanceAfterLiquidityAdded, aliceTokenABalanceBefore - aliceTokenAAmountToAddLiquidity);
        assertEq(bobEthBalanceAfterLiquidityAdded, 500 ether);
        assertEq(bobTokenABalanceAfterLiquidityAdded, 1000000 ether);

        uint256 aliceEthAmountToSwap = 50 ether;
        uint256 expectedTokenToReceive = exchangeA.getEthToTokenInputPrice(aliceEthAmountToSwap);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), expectedTokenToReceive + 1 ether);
        uint256 actualTokenReceived = exchangeA.ethToTokenInputTransfer{value: aliceEthAmountToSwap}(
            expectedTokenToReceive - 1 ether, deadline, bob
        );
        vm.stopPrank();

        uint256 exchangeAEthBalanceAfterSwap = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterSwap = tokenA.balanceOf(address(exchangeA));
        uint256 aliceEthBalanceAfterSwap = address(alice).balance;
        uint256 aliceTokenABalanceAfterSwap = tokenA.balanceOf(address(alice));
        uint256 bobEthBalanceAfterSwap = bob.balance;
        uint256 bobTokenABalanceAfterSwap = tokenA.balanceOf(bob);

        assertEq(exchangeAEthBalanceAfterSwap, aliceEthAmountToAddLiquidity + aliceEthAmountToSwap);
        assertEq(exchangeATokenBalanceAfterSwap, aliceTokenAAmountToAddLiquidity - expectedTokenToReceive);
        assertEq(aliceEthBalanceAfterSwap, aliceEthBalanceBefore - aliceEthAmountToAddLiquidity - aliceEthAmountToSwap);
        assertEq(aliceTokenABalanceAfterSwap, aliceTokenABalanceBefore - aliceTokenAAmountToAddLiquidity);
        assertEq(bobEthBalanceAfterSwap, bobEthBalanceAfterLiquidityAdded);
        assertEq(bobTokenABalanceAfterSwap, bobTokenABalanceAfterLiquidityAdded + actualTokenReceived);
    }

    function test__ethToTokenInputTransferRevertsIfActualTokensAreLessThanRequiredTokens()
        public
        fundAlice(2000 ether, 4000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthAmountToAddLiquidity = 1500 ether;
        uint256 aliceTokenAAmountToAddLiquidity = 3000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenAAmountToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthAmountToAddLiquidity}(0, aliceTokenAAmountToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 bobEthAmountToSwap = 50 ether;
        uint256 expectedTokenToReceive = exchangeA.getEthToTokenInputPrice(bobEthAmountToSwap);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), expectedTokenToReceive + 1 ether);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientTokensBought.selector,
                expectedTokenToReceive,
                expectedTokenToReceive + 1 ether
            )
        );
        exchangeA.ethToTokenInputTransfer{value: bobEthAmountToSwap}(expectedTokenToReceive + 1 ether, deadline, bob);
        vm.stopPrank();
    }

    function test__ethToTokenInputTransferRevertsIfDeadlineIsPassed()
        public
        fundAlice(2000 ether, 4000000 ether)
        fundBob(500 ether, 1000000 ether)
    {
        uint256 aliceEthAmountToAddLiquidity = 1500 ether;
        uint256 aliceTokenAAmountToAddLiquidity = 3000000 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenAAmountToAddLiquidity);
        exchangeA.addLiquidity{value: aliceEthAmountToAddLiquidity}(0, aliceTokenAAmountToAddLiquidity, deadline);
        vm.stopPrank();

        uint256 bobEthAmountToSwap = 50 ether;
        uint256 expectedTokenToReceive = exchangeA.getEthToTokenInputPrice(bobEthAmountToSwap);

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), expectedTokenToReceive + 1 ether);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, deadline - 1, block.timestamp
            )
        );
        exchangeA.ethToTokenInputTransfer{value: bobEthAmountToSwap}(expectedTokenToReceive, deadline - 1, bob);
        vm.stopPrank();
    }
}
