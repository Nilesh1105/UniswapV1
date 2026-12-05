// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Exchange.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {ERC20MockFailed} from "../mocks/ERC20MockFailed.sol";
import {UniswapV1ExchangeTest} from "./UniswapV1ExchangeTest.t.sol";

contract LiquidityTest is UniswapV1ExchangeTest {
    ////////////////////////////////////////
    //addLiquidity                        //
    ////////////////////////////////////////
    //************************************************FirstLiquidityProvider************************************************/
    function test__firstliquidityProviderAddsLiquiditySuccessfully() public fundAlice(20 ether, 100000 ether) {
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenBalanceBefore = token.balanceOf(alice);
        uint256 aliceLpTokenBalanceBefore = exchange.balanceOf(alice);
        uint256 exchangeEthBalanceBefore = address(exchange).balance;
        uint256 exchangeTokenBalanceBefore = token.balanceOf(address(exchange));
        uint256 exchangeLpTokenBalanceBefore = exchange.balanceOf(address(exchange));
        uint256 ethTransfer = 10 ether;
        uint256 tokenTransfer = 20000 ether;

        assertEq(aliceEthBalanceBefore, 20 ether);
        assertEq(aliceTokenBalanceBefore, 100000 ether);
        assertEq(aliceLpTokenBalanceBefore, 0);
        assertEq(exchangeEthBalanceBefore, 0);
        assertEq(exchangeTokenBalanceBefore, 0);
        assertEq(exchangeLpTokenBalanceBefore, 0);

        vm.startPrank(alice);
        token.approve(address(exchange), tokenTransfer);
        exchange.addLiquidity{value: ethTransfer}(0, tokenTransfer, block.timestamp);
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenBalanceAfter = token.balanceOf(alice);
        uint256 aliceLpTokenBalanceAfter = exchange.balanceOf(alice);
        uint256 exchangeEthBalanceAfter = address(exchange).balance;
        uint256 exchangeTokenBalanceAfter = token.balanceOf(address(exchange));
        uint256 exchangeLpTokenBalanceAfter = exchange.balanceOf(address(exchange));

        assertEq(aliceEthBalanceAfter, aliceEthBalanceBefore - ethTransfer);
        assertEq(aliceTokenBalanceAfter, aliceTokenBalanceBefore - tokenTransfer);
        assertEq(aliceLpTokenBalanceAfter, ethTransfer);
        assertEq(exchangeEthBalanceAfter, ethTransfer);
        assertEq(exchangeTokenBalanceAfter, tokenTransfer);
        assertEq(exchangeLpTokenBalanceAfter, 0);
        assertEq(aliceLpTokenBalanceAfter, exchange.totalSupply());
    }

    function test__firstliquidityProviderReturnsLpTokenAmountAsExpected() public fundAlice(20 ether, 100000 ether) {
        uint256 ethTransfer = 10 ether;
        uint256 tokenTransfer = 20000 ether;
        uint256 expectedValue = ethTransfer;

        vm.startPrank(alice);
        token.approve(address(exchange), tokenTransfer);
        uint256 returnedValue = exchange.addLiquidity{value: ethTransfer}(0, tokenTransfer, block.timestamp);
        vm.stopPrank();

        assertEq(expectedValue, returnedValue);
    }

    function test__firstLiquidityProviderBoundryEthAmountTransferSuccessfully()
        public
        fundAlice(20 ether, 100000 ether)
    {
        uint256 boundryEthAmount = 1e9;
        uint256 tokenTransfer = 1000 ether;
        vm.startPrank(alice);
        token.approve(address(exchange), tokenTransfer);
        exchange.addLiquidity{value: boundryEthAmount}(0, tokenTransfer, block.timestamp);
        vm.stopPrank();

        uint256 aliceLpBalanceAfter = exchange.balanceOf(alice);

        assertEq(boundryEthAmount, aliceLpBalanceAfter);
    }

    function test__firstLiquidityProviderEmitsEventAsExpected() public fundAlice(20 ether, 100000 ether) {
        uint256 ethTransfer = 10 ether;
        uint256 tokenTransfer = 20000 ether;

        vm.startPrank(alice);
        token.approve(address(exchange), tokenTransfer);
        vm.expectEmit(true, false, false, true, address(exchange));
        emit UniswapV1Exchange.LiquidityAdded(alice, address(exchange), address(token), ethTransfer, tokenTransfer);
        exchange.addLiquidity{value: ethTransfer}(0, tokenTransfer, block.timestamp);
        vm.stopPrank();
    }

    function test__addLiquidityRevertsIfEthAmountIsZero() public fundAlice(ethReserve, tokenReserve) {
        uint256 maxTokens = 10 ether;

        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__EthValueMustBeMoreThanZero.selector);
        exchange.addLiquidity(0, maxTokens, block.timestamp);
        vm.stopPrank();
    }

    function test__addLiquidityRevertsIfTokenAmountIsZero() public fundAlice(ethReserve, tokenReserve) {
        uint256 aliceEthBalanceBefore = alice.balance;

        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__TokensValueMustBeMoreThanZero.selector);
        exchange.addLiquidity{value: aliceEthBalanceBefore}(0, 0, block.timestamp);
        vm.stopPrank();
    }

    function test__addLiquidityRevertsIfFirstLiquidityProviderTransfersEthLessThanExpected()
        public
        fundAlice(100 ether, 100000 ether)
    {
        uint256 ethTransfer = 1e8;
        uint256 tokenTransfer = 10000 ether;

        vm.startPrank(alice);
        token.approve(address(exchange), tokenTransfer);
        vm.expectRevert(
            abi.encodeWithSelector(UniswapV1Exchange.UniswapV1Exchange__InsufficientEthAmount.selector, ethTransfer)
        );
        exchange.addLiquidity{value: ethTransfer}(0, tokenTransfer, block.timestamp);
        vm.stopPrank();
    }

    function test__addLiquidityRevertsIfTokenTranferFailedWhenFirstLiquidityAddsSomeLiquidity() public {
        UniswapV1Factory factory = new UniswapV1Factory();
        ERC20MockFailed failedToken = new ERC20MockFailed();
        UniswapV1Exchange failedExchange =
            new UniswapV1Exchange(address(factory), address(failedToken), "failedLpToken", "faileLP");

        uint256 ethTransfer = 10 ether;
        uint256 tokenTransfer = 20000 ether;

        vm.deal(alice, ethTransfer);
        failedToken.mint(alice, tokenTransfer);

        vm.startPrank(alice);
        failedToken.approve(address(failedExchange), tokenTransfer);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__TokenTransferFailed.selector,
                alice,
                address(failedExchange),
                tokenTransfer
            )
        );
        failedExchange.addLiquidity{value: ethTransfer}(0, tokenTransfer, block.timestamp);
        vm.stopPrank();
    }

    //************************************************SubsequentLiquidityProvider************************************************/
    function test__addLiquidityExecutesAsExpectedWhenSubsequentLiquidityProviderAddsLiquidity()
        public
        fundBob(30 ether, 100000 ether)
    {
        uint256 aliceEthLiquidity = 10 ether;
        uint256 aliceTokenLiquidity = 20000 ether;
        uint256 aliceEthBalance = 1000 ether;
        uint256 aliceTokenBalance = 100000 ether;
        uint256 aliceLpToken =
            addFirstLiquidity(aliceEthLiquidity, aliceTokenLiquidity, aliceEthBalance, aliceTokenBalance);

        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenBalanceBefore = token.balanceOf(bob);
        uint256 bobEthTransfer = 15 ether;
        uint256 bobMaxTokenTransfer = 400000 ether;
        uint256 exchangeEthBalanceBefore = address(exchange).balance;
        uint256 exchangeTokenBalanceBefore = token.balanceOf(address(exchange));
        uint256 totalLpSupplyBefore = exchange.totalSupply();

        assertEq(bobEthBalanceBefore, 30 ether);
        assertEq(bobTokenBalanceBefore, 100000 ether);
        assertEq(exchangeEthBalanceBefore, aliceEthLiquidity);
        assertEq(exchangeTokenBalanceBefore, aliceTokenLiquidity);

        vm.startPrank(bob);
        token.approve(address(exchange), bobMaxTokenTransfer);
        uint256 bobLpTokenAfter =
            exchange.addLiquidity{value: bobEthTransfer}(1 ether, bobMaxTokenTransfer, block.timestamp);
        vm.stopPrank();

        // Doing some calculations again manually to check correctness
        uint256 expectedBobLpToken = (totalLpSupplyBefore * bobEthTransfer) / exchangeEthBalanceBefore;
        uint256 expectedBobToken = ((bobEthTransfer * exchangeTokenBalanceBefore) / exchangeEthBalanceBefore) + 1;

        uint256 bobEthBalanceAfter = bob.balance;
        uint256 bobTokenBalanceAfter = token.balanceOf(bob);
        uint256 exchangeEthBalanceAfter = address(exchange).balance;
        uint256 exchangeTokenBalanceAfter = token.balanceOf(address(exchange));
        uint256 totalLpSupplyAfter = exchange.totalSupply();

        assertEq(bobEthBalanceAfter, bobEthBalanceBefore - bobEthTransfer);
        assertEq(bobTokenBalanceAfter, bobTokenBalanceBefore - expectedBobToken);
        assertEq(exchangeEthBalanceAfter, exchangeEthBalanceBefore + bobEthTransfer);
        assertEq(exchangeTokenBalanceAfter, exchangeTokenBalanceBefore + expectedBobToken);

        assertEq(bobLpTokenAfter, expectedBobLpToken);
        assertEq(totalLpSupplyAfter, aliceLpToken + bobLpTokenAfter);
    }

    function test__addLiquidityEmitsEventWhenLiquidityAddedBySubsequentLiquidityProvider()
        public
        fundBob(30 ether, 100000 ether)
    {
        uint256 aliceEthLiquidity = 10 ether;
        uint256 aliceTokenLiquidity = 20000 ether;
        uint256 aliceEthBalance = 1000 ether;
        uint256 aliceTokenBalance = 100000 ether;
        addFirstLiquidity(aliceEthLiquidity, aliceTokenLiquidity, aliceEthBalance, aliceTokenBalance);

        uint256 exchangeTokenBalanceBefore = token.balanceOf(address(exchange));
        uint256 exchangeEthBalanceBefore = address(exchange).balance;
        uint256 bobEthTransfer = 15 ether;
        uint256 bobMaxTokenTransfer = 400000 ether;

        // Doing some calculations again manually to check correctness
        uint256 expectedBobToken = ((bobEthTransfer * exchangeTokenBalanceBefore) / exchangeEthBalanceBefore) + 1;

        vm.startPrank(bob);
        token.approve(address(exchange), bobMaxTokenTransfer);
        vm.expectEmit(true, false, false, true, address(exchange));
        emit UniswapV1Exchange.LiquidityAdded(bob, address(exchange), address(token), bobEthTransfer, expectedBobToken);
        exchange.addLiquidity{value: bobEthTransfer}(1 ether, bobMaxTokenTransfer, block.timestamp);
        vm.stopPrank();
    }

    function test__addLiquidityRevertsIfSubsequentLiquidityProviderSetsMinLiquidityAsZero()
        public
        fundBob(30 ether, 100000 ether)
    {
        uint256 aliceEthLiquidity = 10 ether;
        uint256 aliceTokenLiquidity = 20000 ether;
        uint256 aliceEthBalance = 1000 ether;
        uint256 aliceTokenBalance = 100000 ether;
        addFirstLiquidity(aliceEthLiquidity, aliceTokenLiquidity, aliceEthBalance, aliceTokenBalance);
        uint256 bobEthTransfer = 15 ether;
        uint256 bobMaxTokenTransfer = 400000 ether;

        vm.startPrank(bob);
        token.approve(address(exchange), bobMaxTokenTransfer);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__MinLiquidityIsZero.selector);
        exchange.addLiquidity{value: bobEthTransfer}(0, bobMaxTokenTransfer, block.timestamp);
        vm.stopPrank();
    }

    function test__addLiquidityRevertsIfActualTokensToAddIsMoreThanAllowedTokens()
        public
        fundBob(30 ether, 100000 ether)
    {
        uint256 aliceEthLiquidity = 10 ether;
        uint256 aliceTokenLiquidity = 20000 ether;
        uint256 aliceEthBalance = 1000 ether;
        uint256 aliceTokenBalance = 100000 ether;
        addFirstLiquidity(aliceEthLiquidity, aliceTokenLiquidity, aliceEthBalance, aliceTokenBalance);
        uint256 bobEthTransfer = 15 ether;
        uint256 bobMaxTokenTransfer = 10000 ether;
        uint256 exchangeEthBalanceBefore = address(exchange).balance;
        uint256 exchangeTokenBalanceBefore = token.balanceOf(address(exchange));

        uint256 actualTokensToAdd = ((exchangeTokenBalanceBefore * bobEthTransfer) / exchangeEthBalanceBefore) + 1;

        vm.startPrank(bob);
        token.approve(address(exchange), bobMaxTokenTransfer);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__RequiredTokensIsLessThanAllowedTokens.selector,
                actualTokensToAdd,
                bobMaxTokenTransfer
            )
        );
        exchange.addLiquidity{value: bobEthTransfer}(1, bobMaxTokenTransfer, block.timestamp);
        vm.stopPrank();
    }

    function test__addLiquidityRevertsIfMintedLiquidityIsLessThenExpectedLiquidityWhenSubsequentLPWantsToAddLiquidity()
        public
        fundBob(30 ether, 100000 ether)
    {
        uint256 aliceEthLiquidity = 10 ether;
        uint256 aliceTokenLiquidity = 20000 ether;
        uint256 aliceEthBalance = 1000 ether;
        uint256 aliceTokenBalance = 100000 ether;
        addFirstLiquidity(aliceEthLiquidity, aliceTokenLiquidity, aliceEthBalance, aliceTokenBalance);

        uint256 bobEthTransfer = 15 ether;
        uint256 bobMaxTokenTransfer = 40000 ether;
        uint256 totalLpMinted = exchange.totalSupply();
        uint256 exchangeEthBalanceBefore = address(exchange).balance;

        uint256 minLiquidityTokenRequired = 10000 ether;

        uint256 lpTokenToMint = ((totalLpMinted * bobEthTransfer) / exchangeEthBalanceBefore);

        vm.startPrank(bob);
        token.approve(address(exchange), bobMaxTokenTransfer);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientLiquidityTokensMinted.selector,
                minLiquidityTokenRequired,
                lpTokenToMint
            )
        );
        exchange.addLiquidity{value: bobEthTransfer}(minLiquidityTokenRequired, bobMaxTokenTransfer, block.timestamp);
        vm.stopPrank();
    }

    function test__addLiquidityRevertsIfTokenTransferFailedWhenSubsequentLiquidityProviderAddsLiquidity() public {
        UniswapV1Factory factory = new UniswapV1Factory();
        ERC20MockFailed failedToken = new ERC20MockFailed();
        UniswapV1Exchange failedExchange =
            new UniswapV1Exchange(address(factory), address(failedToken), "FailedLPToken", "FLP");

        uint256 ethToFundExchange = 10 ether;
        uint256 tokenToFundExchange = 20000 ether;
        uint256 ethToFundBob = 20 ether;
        uint256 tokenToFundBob = 40000 ether;

        vm.deal(address(failedExchange), ethToFundExchange);
        failedToken.mint(address(failedExchange), tokenToFundExchange);
        vm.deal(bob, ethToFundBob);
        failedToken.mint(bob, tokenToFundBob);
        uint256 bobEthToTransfer = 10 ether;
        uint256 failedExchangeTokenBalance = failedToken.balanceOf(address(failedExchange));
        uint256 failedExchangeEthBalance = address(failedExchange).balance;

        uint256 actualRequiredTokens = ((bobEthToTransfer * failedExchangeTokenBalance) / failedExchangeEthBalance) + 1;

        vm.startPrank(bob);
        failedToken.approve(address(failedExchange), actualRequiredTokens + 1);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__TokenTransferFailed.selector,
                bob,
                address(failedExchange),
                actualRequiredTokens
            )
        );
        failedExchange.addLiquidity{value: bobEthToTransfer}(1, actualRequiredTokens, block.timestamp);
        vm.stopPrank();
    }

    //****************************************SubsequentLiquidityProviderWithSomeSwaps****************************************//

    ////////////////////////////////////////
    //withdrawLiquidity                   //
    ////////////////////////////////////////
    //************************************************FirstLiquidityProvider************************************************//
    function test__withdrawLiquidityWorksAppropriatelyForFirstUser() public {
        uint256 aliceEthBalance = 50 ether;
        uint256 aliceTokenBalance = 200000 ether;
        uint256 aliceEthToTransfer = 10 ether;
        uint256 aliceTokenToTransfer = 20000 ether;
        uint256 aliceLpTokenAfterLiquidityAdded =
            addFirstLiquidity(aliceEthToTransfer, aliceTokenToTransfer, aliceEthBalance, aliceTokenBalance);

        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenBalanceBefore = token.balanceOf(alice);
        uint256 exchangeEthBalanceBefore = address(exchange).balance;
        uint256 exchangeTokenBalanceBefore = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceBefore, aliceEthBalance - aliceEthToTransfer);
        assertEq(aliceTokenBalanceBefore, aliceTokenBalance - aliceTokenToTransfer);
        assertEq(exchangeEthBalanceBefore, aliceEthToTransfer);
        assertEq(exchangeTokenBalanceBefore, aliceTokenToTransfer);

        vm.startPrank(alice);
        exchange.withdrawLiquidity(
            aliceLpTokenAfterLiquidityAdded, aliceEthToTransfer, aliceTokenToTransfer, block.timestamp
        );
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenBalanceAfter = token.balanceOf(alice);
        uint256 exchangeEthBalanceAfter = address(exchange).balance;
        uint256 exchangeTokenBalanceAfter = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceAfter, aliceEthBalance);
        assertEq(aliceTokenBalanceAfter, aliceTokenBalance);
        assertEq(exchangeEthBalanceAfter, 0);
        assertEq(exchangeTokenBalanceAfter, 0);
    }

    function test__withdrawLiquidityWorksAppropriatelyForFirstUserWhenPartialLiquidityWithdrawn() public {
        uint256 aliceEthBalance = 50 ether;
        uint256 aliceTokenBalance = 200000 ether;
        uint256 aliceEthToTransfer = 10 ether;
        uint256 aliceTokenToTransfer = 20000 ether;
        uint256 aliceLpTokenAfterLiquidityAdded =
            addFirstLiquidity(aliceEthToTransfer, aliceTokenToTransfer, aliceEthBalance, aliceTokenBalance);

        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenBalanceBefore = token.balanceOf(alice);
        uint256 exchangeEthBalanceBefore = address(exchange).balance;
        uint256 exchangeTokenBalanceBefore = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceBefore, aliceEthBalance - aliceEthToTransfer);
        assertEq(aliceTokenBalanceBefore, aliceTokenBalance - aliceTokenToTransfer);
        assertEq(exchangeEthBalanceBefore, aliceEthToTransfer);
        assertEq(exchangeTokenBalanceBefore, aliceTokenToTransfer);

        uint256 aliceLpTokenToWithdraw = 5 ether; //total LP tokens if alice: 10 ether
        uint256 totalSupplyOfLpToken = exchange.totalSupply();
        uint256 ethAvailableForWithdrawWithRespectToPartialLpToken =
            (aliceLpTokenToWithdraw * exchangeEthBalanceBefore) / totalSupplyOfLpToken;
        uint256 tokenAvailableForWithdrawWithRespectToPartialLpToken =
            (aliceLpTokenToWithdraw * exchangeTokenBalanceBefore) / totalSupplyOfLpToken;

        vm.startPrank(alice);
        exchange.withdrawLiquidity(aliceLpTokenToWithdraw, 4 ether, 9000 ether, block.timestamp);
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenBalanceAfter = token.balanceOf(alice);
        uint256 exchangeEthBalanceAfter = address(exchange).balance;
        uint256 exchangeTokenBalanceAfter = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceAfter, aliceEthBalanceBefore + ethAvailableForWithdrawWithRespectToPartialLpToken);
        assertEq(aliceTokenBalanceAfter, aliceTokenBalanceBefore + tokenAvailableForWithdrawWithRespectToPartialLpToken);
        assertEq(exchangeEthBalanceAfter, exchangeEthBalanceBefore - ethAvailableForWithdrawWithRespectToPartialLpToken);
        assertEq(
            exchangeTokenBalanceAfter, exchangeTokenBalanceBefore - tokenAvailableForWithdrawWithRespectToPartialLpToken
        );
    }

    function test__withdrawLiquidityReturnsExpectedValues() public {
        uint256 aliceEthBalance = 50 ether;
        uint256 aliceTokenBalance = 200000 ether;
        uint256 aliceEthToTransfer = 10 ether;
        uint256 aliceTokenToTransfer = 20000 ether;
        uint256 aliceLpTokenAfterLiquidityAdded =
            addFirstLiquidity(aliceEthToTransfer, aliceTokenToTransfer, aliceEthBalance, aliceTokenBalance);

        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenBalanceBefore = token.balanceOf(alice);
        uint256 exchangeEthBalanceBefore = address(exchange).balance;
        uint256 exchangeTokenBalanceBefore = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceBefore, aliceEthBalance - aliceEthToTransfer);
        assertEq(aliceTokenBalanceBefore, aliceTokenBalance - aliceTokenToTransfer);
        assertEq(exchangeEthBalanceBefore, aliceEthToTransfer);
        assertEq(exchangeTokenBalanceBefore, aliceTokenToTransfer);

        vm.startPrank(alice);
        (uint256 ethWithdrawn, uint256 tokenWithdrawn) = exchange.withdrawLiquidity(
            aliceLpTokenAfterLiquidityAdded, aliceEthToTransfer, aliceTokenToTransfer, block.timestamp
        );
        vm.stopPrank();

        assertEq(ethWithdrawn, aliceEthToTransfer);
        assertEq(tokenWithdrawn, aliceTokenToTransfer);
    }

    function test__withdrawLiquidityWithdrawsAllLpTokensWhenMaxUintIsPassed() public {
        uint256 aliceEthBalance = 50 ether;
        uint256 aliceTokenBalance = 200000 ether;
        uint256 aliceEthToTransfer = 10 ether;
        uint256 aliceTokenToTransfer = 20000 ether;

        uint256 aliceLpTokens =
            addFirstLiquidity(aliceEthToTransfer, aliceTokenToTransfer, aliceEthBalance, aliceTokenBalance);

        vm.startPrank(alice);
        exchange.withdrawLiquidity(type(uint256).max, aliceEthToTransfer, aliceTokenToTransfer, block.timestamp);
        vm.stopPrank();

        assertEq(exchange.balanceOf(alice), 0);
        assertEq(exchange.totalSupply(), 0);

        assertEq(alice.balance, aliceEthBalance);
        assertEq(token.balanceOf(alice), aliceTokenBalance);

        assertEq(address(exchange).balance, 0);
        assertEq(token.balanceOf(address(exchange)), 0);
    }

    function test__withdrawLiquidityWorksCorrectlyForMultipleLiquidityProviders()
        public
        fundBob(30 ether, 100000 ether)
    {
        uint256 aliceEthLiquidity = 10 ether;
        uint256 aliceTokenLiquidity = 20000 ether;

        uint256 aliceLpTokens = addFirstLiquidity(aliceEthLiquidity, aliceTokenLiquidity, 50 ether, 200000 ether);

        uint256 bobEthLiquidity = 10 ether;
        uint256 bobMaxTokens = 20001 ether;

        vm.startPrank(bob);
        token.approve(address(exchange), bobMaxTokens);

        uint256 bobLpTokens = exchange.addLiquidity{value: bobEthLiquidity}(1, bobMaxTokens, block.timestamp);
        vm.stopPrank();

        // Calculate Alice's expected withdrawal.
        uint256 totalSupplyBefore = exchange.totalSupply();
        uint256 ethReserveBefore = address(exchange).balance;
        uint256 tokenReserveBefore = token.balanceOf(address(exchange));

        uint256 expectedAliceEth = (aliceLpTokens * ethReserveBefore) / totalSupplyBefore;

        uint256 expectedAliceTokens = (aliceLpTokens * tokenReserveBefore) / totalSupplyBefore;

        // Alice withdraws.
        vm.prank(alice);
        exchange.withdrawLiquidity(aliceLpTokens, expectedAliceEth, expectedAliceTokens, block.timestamp);

        assertEq(alice.balance, 50 ether);
        assertEq(token.balanceOf(alice), 200000 ether);
        assertEq(exchange.balanceOf(alice), 0);

        // Calculate Bob's expected withdrawal using the remaining reserves.
        uint256 expectedBobEth = (bobLpTokens * address(exchange).balance) / exchange.totalSupply();

        uint256 expectedBobTokens = (bobLpTokens * token.balanceOf(address(exchange))) / exchange.totalSupply();

        // Bob withdraws.
        vm.prank(bob);
        exchange.withdrawLiquidity(bobLpTokens, expectedBobEth, expectedBobTokens, block.timestamp);

        assertEq(exchange.balanceOf(bob), 0);
        assertEq(exchange.totalSupply(), 0);

        assertEq(bob.balance, 30 ether);
        assertEq(token.balanceOf(bob), 100000 ether);

        assertEq(address(exchange).balance, 0);
        assertEq(token.balanceOf(address(exchange)), 0);
    }

    function test__withdrawLiquidityRevertsIfMinEthIsZero() public {
        vm.prank(alice);

        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);

        exchange.withdrawLiquidity(1 ether, 0, 1, block.timestamp);
    }

    function test__withdrawLiquidityRevertsIfMinTokensIsZero() public {
        vm.prank(alice);

        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);

        exchange.withdrawLiquidity(1 ether, 1, 0, block.timestamp);
    }

    function test__withdrawLiquidityRevertsIfDeadlineHasPassed() public fundAlice(20 ether, 100000 ether) {
        uint256 ethToTransfer = 10 ether;
        uint256 tokenToTransfer = 20000 ether;

        uint256 lpTokens = addFirstLiquidity(ethToTransfer, tokenToTransfer, 20 ether, 100000 ether);

        uint256 expiredDeadline = block.timestamp - 1;

        vm.startPrank(alice);

        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, expiredDeadline, block.timestamp
            )
        );

        exchange.withdrawLiquidity(lpTokens, ethToTransfer, tokenToTransfer, expiredDeadline);

        vm.stopPrank();
    }

    function test__withdrawLiquidityRevertsIfLpTokensToWithdrawIsZero() public {
        vm.prank(alice);

        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__LpTokensToWithdrawIsZero.selector);

        exchange.withdrawLiquidity(0, 1, 1, block.timestamp);
    }

    function test__withdrawLiquidityRevertsIfUserHasInsufficientLpTokens() public fundAlice(20 ether, 100000 ether) {
        uint256 ethToTransfer = 10 ether;
        uint256 tokenToTransfer = 20000 ether;

        addFirstLiquidity(ethToTransfer, tokenToTransfer, 20 ether, 100000 ether);

        uint256 requestedLpTokens = 1 ether;

        vm.startPrank(bob);

        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__LpTokensAvailableToWithdrawIsLessThanRequestedLpTokens.selector,
                0,
                requestedLpTokens
            )
        );

        exchange.withdrawLiquidity(requestedLpTokens, 1, 1, block.timestamp);

        vm.stopPrank();
    }

    function test__withdrawLiquidityRevertsIfAvailableEthIsLessThanRequiredEth()
        public
        fundAlice(20 ether, 100000 ether)
    {
        uint256 ethToTransfer = 10 ether;
        uint256 tokenToTransfer = 20000 ether;

        uint256 lpTokens = addFirstLiquidity(ethToTransfer, tokenToTransfer, 20 ether, 100000 ether);

        uint256 requiredEth = ethToTransfer + 1;

        vm.startPrank(alice);

        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__EthAvailableToWithdrawIsLessThanRequiredEth.selector,
                ethToTransfer,
                requiredEth
            )
        );

        exchange.withdrawLiquidity(lpTokens, requiredEth, tokenToTransfer, block.timestamp);

        vm.stopPrank();
    }

    function test__withdrawLiquidityRevertsIfAvailableTokensAreLessThanRequiredTokens()
        public
        fundAlice(20 ether, 100000 ether)
    {
        uint256 ethToTransfer = 10 ether;
        uint256 tokenToTransfer = 20000 ether;

        uint256 lpTokens = addFirstLiquidity(ethToTransfer, tokenToTransfer, 20 ether, 100000 ether);

        uint256 requiredTokens = tokenToTransfer + 1;

        vm.startPrank(alice);

        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__TokenAvailableToWithdrawIsLessThanRequiredToken.selector,
                tokenToTransfer,
                requiredTokens
            )
        );

        exchange.withdrawLiquidity(lpTokens, ethToTransfer, requiredTokens, block.timestamp);

        vm.stopPrank();
    }

    function test__withdrawLiquidityRevertsIfMaxUintIsPassedWithZeroLpBalance() public {
        vm.prank(alice);

        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__LpTokensToWithdrawIsZero.selector);

        exchange.withdrawLiquidity(type(uint256).max, 1, 1, block.timestamp);
    }
}
