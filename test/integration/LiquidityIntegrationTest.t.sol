// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {console} from "forge-std/Test.sol";
import {BaseIntegrationTest} from "./BaseIntegrationTest.t.sol";

contract LiquidityIntegrationTest is BaseIntegrationTest {
    ////////////////////////////////////////
    //addLiquidity                        //
    ////////////////////////////////////////
    function test__firstLiquidityAddedSuccessfully() public fundAlice(10 ether, 20000 ether) {
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenABalanceBefore = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceBefore = exchangeA.balanceOf(alice);
        uint256 exchangeAEthBalanceBefore = address(exchangeA).balance;
        uint256 exchangeATokenABalanceBefore = tokenA.balanceOf(address(exchangeA));
        uint256 deadline = block.timestamp;

        assertEq(aliceEthBalanceBefore, 10 ether);
        assertEq(aliceTokenABalanceBefore, 20000 ether);
        assertEq(aliceLPTokenBalanceBefore, 0 ether);
        assertEq(exchangeAEthBalanceBefore, 0 ether);
        assertEq(exchangeATokenABalanceBefore, 0 ether);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenABalanceBefore);
        uint256 lpTokenReceived =
            exchangeA.addLiquidity{value: aliceEthBalanceBefore}(0 ether, aliceTokenABalanceBefore, deadline);
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenABalanceAfter = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfter = exchangeA.balanceOf(alice);
        uint256 exchangeAEthBalanceAfter = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfter = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfter, 0);
        assertEq(aliceTokenABalanceAfter, 0 ether);
        assertEq(aliceLPTokenBalanceAfter, lpTokenReceived);
        assertEq(aliceLPTokenBalanceAfter, 10 ether);
        assertEq(exchangeAEthBalanceAfter, aliceEthBalanceBefore);
        assertEq(exchangeATokenABalanceAfter, aliceTokenABalanceBefore);
    }

    function test__secondLiquidityAddedSuccessfully()
        public
        fundAlice(10 ether, 20000 ether)
        fundBob(1000 ether, 500000000 ether)
    {
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenABalanceBefore = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceBefore = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenABalanceBefore = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceBefore = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceBefore = address(exchangeA).balance;
        uint256 exchangeATokenABalanceBefore = tokenA.balanceOf(address(exchangeA));

        uint256 deadline = block.timestamp;
        uint256 bobEthToAddLiquidity = 500 ether;
        uint256 bobMinLiquidityRequired = 495 ether;
        uint256 bobMaxTokenToAddLiquidity = 1025000 ether;

        assertEq(aliceEthBalanceBefore, 10 ether);
        assertEq(aliceTokenABalanceBefore, 20000 ether);
        assertEq(aliceLPTokenBalanceBefore, 0 ether);
        assertEq(bobEthBalanceBefore, 1000 ether);
        assertEq(bobTokenABalanceBefore, 500000000 ether);
        assertEq(bobLPTokenBalanceBefore, 0 ether);
        assertEq(exchangeAEthBalanceBefore, 0 ether);
        assertEq(exchangeATokenABalanceBefore, 0 ether);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenABalanceBefore);
        uint256 aliceLPTokenReceived =
            exchangeA.addLiquidity{value: aliceEthBalanceBefore}(0 ether, aliceTokenABalanceBefore, deadline);
        vm.stopPrank();

        uint256 ethReserveOfExchhangeAAfterAliceTransaction = address(exchangeA).balance;
        uint256 tokenReserveOfExchangeAAfterAliceTransaction = tokenA.balanceOf(address(exchangeA));
        uint256 actualTokenAToBeAddByBob =
            (tokenReserveOfExchangeAAfterAliceTransaction
                    * bobEthToAddLiquidity
                    / ethReserveOfExchhangeAAfterAliceTransaction) + 1;

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), bobMaxTokenToAddLiquidity);
        uint256 bobLPTokenReceived = exchangeA.addLiquidity{value: bobEthToAddLiquidity}(
            bobMinLiquidityRequired, bobMaxTokenToAddLiquidity, deadline
        );
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenABalanceAfter = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfter = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceAfter = bob.balance;
        uint256 bobTokenABalanceAfter = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceAfter = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceAfter = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfter = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfter, 0);
        assertEq(aliceTokenABalanceAfter, 0 ether);
        assertEq(aliceLPTokenBalanceAfter, aliceLPTokenReceived);
        assertEq(bobEthBalanceAfter, bobEthBalanceBefore - bobEthToAddLiquidity);
        assertEq(bobTokenABalanceAfter, bobTokenABalanceBefore - actualTokenAToBeAddByBob);
        assertEq(bobLPTokenBalanceAfter, bobLPTokenReceived);
        assertEq(exchangeAEthBalanceAfter, aliceEthBalanceBefore + bobEthToAddLiquidity);
        assertEq(exchangeATokenABalanceAfter, aliceTokenABalanceBefore + actualTokenAToBeAddByBob);
    }

    ////////////////////////////////////////
    //withdrawLiquidity                   //
    ////////////////////////////////////////
    function test__firstUsersEntireLiquidityWithdrawnSuccessfully() public fundAlice(10 ether, 20000 ether) {
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenABalanceBefore = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceBefore = exchangeA.balanceOf(alice);
        uint256 exchangeAEthBalanceBefore = address(exchangeA).balance;
        uint256 exchangeATokenABalanceBefore = tokenA.balanceOf(address(exchangeA));

        uint256 deadline = block.timestamp;

        assertEq(aliceEthBalanceBefore, 10 ether);
        assertEq(aliceTokenABalanceBefore, 20000 ether);
        assertEq(aliceLPTokenBalanceBefore, 0 ether);
        assertEq(exchangeAEthBalanceBefore, 0 ether);
        assertEq(exchangeATokenABalanceBefore, 0 ether);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenABalanceBefore);
        exchangeA.addLiquidity{value: aliceEthBalanceBefore}(0 ether, aliceTokenABalanceBefore, deadline);
        vm.stopPrank();

        uint256 lPTokenToWithdraw = exchangeA.balanceOf(alice);

        vm.startPrank(alice);
        (uint256 ethWithdrawn, uint256 tokenWithdrawn) =
            exchangeA.withdrawLiquidity(lPTokenToWithdraw, 10 ether, 20 ether, deadline);
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenABalanceAfter = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfter = exchangeA.balanceOf(alice);
        uint256 exchangeAEthBalanceAfter = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfter = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfter, ethWithdrawn);
        assertEq(aliceEthBalanceAfter, aliceEthBalanceBefore);
        assertEq(aliceTokenABalanceAfter, tokenWithdrawn);
        assertEq(aliceTokenABalanceAfter, aliceTokenABalanceBefore);
        assertEq(aliceLPTokenBalanceAfter, 0 ether);
        assertEq(exchangeAEthBalanceAfter, 0 ether);
        assertEq(exchangeATokenABalanceAfter, 0 ether);
    }

    function test__firstUsersPartialLiquidityWithdrawnSuccessfully() public fundAlice(10 ether, 20000 ether) {
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenABalanceBefore = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceBefore = exchangeA.balanceOf(alice);
        uint256 exchangeAEthBalanceBefore = address(exchangeA).balance;
        uint256 exchangeATokenABalanceBefore = tokenA.balanceOf(address(exchangeA));

        uint256 deadline = block.timestamp;

        assertEq(aliceEthBalanceBefore, 10 ether);
        assertEq(aliceTokenABalanceBefore, 20000 ether);
        assertEq(aliceLPTokenBalanceBefore, 0 ether);
        assertEq(exchangeAEthBalanceBefore, 0 ether);
        assertEq(exchangeATokenABalanceBefore, 0 ether);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenABalanceBefore);
        exchangeA.addLiquidity{value: aliceEthBalanceBefore}(0 ether, aliceTokenABalanceBefore, deadline);
        vm.stopPrank();

        uint256 lPTokenToWithdraw = 5 ether;

        vm.startPrank(alice);
        (uint256 ethWithdrawn, uint256 tokenWithdrawn) =
            exchangeA.withdrawLiquidity(lPTokenToWithdraw, 5 ether, 10000 ether, deadline);
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenABalanceAfter = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfter = exchangeA.balanceOf(alice);
        uint256 exchangeAEthBalanceAfter = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfter = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfter, ethWithdrawn);
        assertEq(aliceEthBalanceAfter, aliceEthBalanceBefore / 2);
        assertEq(aliceTokenABalanceAfter, tokenWithdrawn);
        assertEq(aliceTokenABalanceAfter, aliceTokenABalanceBefore / 2);
        assertEq(aliceLPTokenBalanceAfter, 5 ether);
        assertEq(exchangeAEthBalanceAfter, aliceEthBalanceBefore / 2);
        assertEq(exchangeATokenABalanceAfter, aliceTokenABalanceBefore / 2);
    }

    function test__secondUsersEntireLiquidityRemovedSuccessfully()
        public
        fundAlice(10 ether, 20000 ether)
        fundBob(1000 ether, 500000000 ether)
    {
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenABalanceBefore = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceBefore = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenABalanceBefore = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceBefore = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceBefore = address(exchangeA).balance;
        uint256 exchangeATokenABalanceBefore = tokenA.balanceOf(address(exchangeA));

        uint256 deadline = block.timestamp;
        uint256 bobEthToAddLiquidity = 500 ether;
        uint256 bobMinLiquidityRequired = 495 ether;
        uint256 bobMaxTokenToAddLiquidity = 1025000 ether;

        assertEq(aliceEthBalanceBefore, 10 ether);
        assertEq(aliceTokenABalanceBefore, 20000 ether);
        assertEq(aliceLPTokenBalanceBefore, 0 ether);
        assertEq(bobEthBalanceBefore, 1000 ether);
        assertEq(bobTokenABalanceBefore, 500000000 ether);
        assertEq(bobLPTokenBalanceBefore, 0 ether);
        assertEq(exchangeAEthBalanceBefore, 0 ether);
        assertEq(exchangeATokenABalanceBefore, 0 ether);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenABalanceBefore);
        uint256 aliceLPTokenReceived =
            exchangeA.addLiquidity{value: aliceEthBalanceBefore}(0 ether, aliceTokenABalanceBefore, deadline);
        vm.stopPrank();

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), bobMaxTokenToAddLiquidity);
        exchangeA.addLiquidity{value: bobEthToAddLiquidity}(
            bobMinLiquidityRequired, bobMaxTokenToAddLiquidity, deadline
        );
        vm.stopPrank();

        uint256 lPTokenToWithdrawForBob = exchangeA.balanceOf(bob);

        vm.startPrank(bob);
        exchangeA.withdrawLiquidity(lPTokenToWithdrawForBob, bobEthToAddLiquidity, bobMinLiquidityRequired, deadline);
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenABalanceAfter = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfter = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceAfter = bob.balance;
        uint256 bobTokenABalanceAfter = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceAfter = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceAfter = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfter = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfter, 0);
        assertEq(aliceTokenABalanceAfter, 0 ether);
        assertEq(aliceLPTokenBalanceAfter, aliceLPTokenReceived);
        assertApproxEqAbs(bobEthBalanceAfter, bobEthBalanceBefore, 1);
        assertApproxEqAbs(bobEthBalanceAfter, 1000 ether, 1);
        assertApproxEqAbs(bobTokenABalanceAfter, bobTokenABalanceBefore, 1);
        assertApproxEqAbs(bobTokenABalanceAfter, 500000000 ether, 1);
        assertEq(bobLPTokenBalanceAfter, 0 ether);
        assertEq(exchangeAEthBalanceAfter, aliceEthBalanceBefore);
        assertApproxEqAbs(exchangeATokenABalanceAfter, aliceTokenABalanceBefore, 1);
    }

    function test__secondUsersPartialLiquidityRemovedSuccessfully()
        public
        fundAlice(10 ether, 20000 ether)
        fundBob(1000 ether, 500000000 ether)
    {
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenABalanceBefore = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceBefore = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenABalanceBefore = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceBefore = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceBefore = address(exchangeA).balance;
        uint256 exchangeATokenABalanceBefore = tokenA.balanceOf(address(exchangeA));

        uint256 deadline = block.timestamp;
        uint256 bobEthToAddLiquidity = 500 ether;
        uint256 bobMinLiquidityRequired = 495 ether;
        uint256 bobMaxTokenToAddLiquidity = 1025000 ether;

        assertEq(aliceEthBalanceBefore, 10 ether);
        assertEq(aliceTokenABalanceBefore, 20000 ether);
        assertEq(aliceLPTokenBalanceBefore, 0 ether);
        assertEq(bobEthBalanceBefore, 1000 ether);
        assertEq(bobTokenABalanceBefore, 500000000 ether);
        assertEq(bobLPTokenBalanceBefore, 0 ether);
        assertEq(exchangeAEthBalanceBefore, 0 ether);
        assertEq(exchangeATokenABalanceBefore, 0 ether);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), aliceTokenABalanceBefore);
        uint256 aliceLPTokenReceived =
            exchangeA.addLiquidity{value: aliceEthBalanceBefore}(0 ether, aliceTokenABalanceBefore, deadline);
        vm.stopPrank();

        vm.startPrank(bob);
        tokenA.approve(address(exchangeA), bobMaxTokenToAddLiquidity);
        exchangeA.addLiquidity{value: bobEthToAddLiquidity}(
            bobMinLiquidityRequired, bobMaxTokenToAddLiquidity, deadline
        );
        vm.stopPrank();

        uint256 lPBalanceAfterBobLiquidityAdded = exchangeA.totalSupply();
        uint256 exchangeAEthBalanceAfterBobLiquidityAdded = address(exchangeA).balance;
        uint256 exchangeATokenBalanceAfterBobLiquidityAdded = tokenA.balanceOf(address(exchangeA));

        bobEthBalanceBefore - bob.balance;
        uint256 bobTokenAAdded = bobTokenABalanceBefore - tokenA.balanceOf(bob);

        uint256 bobLPTokenToWithdraw = 100 ether;
        uint256 minEthRequiredToWithdrawForBob =
            bobLPTokenToWithdraw * exchangeAEthBalanceAfterBobLiquidityAdded / lPBalanceAfterBobLiquidityAdded;
        uint256 minTokenRequiredToWithdrawForBob =
            bobLPTokenToWithdraw * exchangeATokenBalanceAfterBobLiquidityAdded / lPBalanceAfterBobLiquidityAdded;

        vm.startPrank(bob);
        (uint256 ethReceived, uint256 tokenReceived) = exchangeA.withdrawLiquidity(
            bobLPTokenToWithdraw, minEthRequiredToWithdrawForBob, minTokenRequiredToWithdrawForBob, deadline
        );
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenABalanceAfter = tokenA.balanceOf(alice);
        uint256 aliceLPTokenBalanceAfter = exchangeA.balanceOf(alice);
        uint256 bobEthBalanceAfter = bob.balance;
        uint256 bobTokenABalanceAfter = tokenA.balanceOf(bob);
        uint256 bobLPTokenBalanceAfter = exchangeA.balanceOf(bob);
        uint256 exchangeAEthBalanceAfter = address(exchangeA).balance;
        uint256 exchangeATokenABalanceAfter = tokenA.balanceOf(address(exchangeA));

        assertEq(aliceEthBalanceAfter, 0);
        assertEq(aliceTokenABalanceAfter, 0 ether);
        assertEq(aliceLPTokenBalanceAfter, aliceLPTokenReceived);
        assertApproxEqAbs(bobEthBalanceAfter, bobEthBalanceBefore - bobEthToAddLiquidity + ethReceived, 1);
        assertApproxEqAbs(bobTokenABalanceAfter, bobTokenABalanceBefore - bobTokenAAdded + tokenReceived, 1);
        assertEq(bobLPTokenBalanceAfter, 400 ether);
        assertEq(exchangeA.totalSupply(), 410 ether);
        assertEq(ethReceived, minEthRequiredToWithdrawForBob);
        assertEq(tokenReceived, minTokenRequiredToWithdrawForBob);
        assertApproxEqAbs(exchangeAEthBalanceAfter, exchangeAEthBalanceAfterBobLiquidityAdded - ethReceived, 1);
        assertApproxEqAbs(exchangeATokenABalanceAfter, exchangeATokenBalanceAfterBobLiquidityAdded - tokenReceived, 1);
    }
}
