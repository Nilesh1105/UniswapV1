// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {UniswapV1ExchangeTest, RejectEth} from "./UniswapV1ExchangeTest.t.sol";
import {UniswapV1ExchangeHarness} from "./UniswapV1ExchangeHarness.sol";
import {ERC20MockFailed} from "../mocks/ERC20MockFailed.sol";

contract EthToTokenTest is UniswapV1ExchangeTest {
    // uint256 public ethReserve = 10 ether;
    // uint256 public tokenReserve = 100 ether;
    // address public alice = makeAddr("alice");

    ////////////////////////////////////////
    //_ethToTokenInput                    //
    ////////////////////////////////////////
    function test__ethToTokenInputRevertIfEthSoldAmountIsZero() public fundAuto(0, 0) {
        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);
        exchange.ethToTokenInputExposed(0, 1 ether, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    function test__ethToTokenInputRevertIfDeadlinePassed() public {
        uint256 currentBlockTimeStamp = block.timestamp;
        uint256 deadline = currentBlockTimeStamp - 1;
        uint256 ethSold = 1 ether;

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, deadline, currentBlockTimeStamp
            )
        );
        exchange.ethToTokenInputExposed(ethSold, 5 ether, deadline, alice, alice);
        vm.stopPrank();
    }

    function test__ethToTokenInputRevertIfSenderAddressIsZero() public {
        uint256 ethSold = 1 ether;

        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__SenderAddressIsZero.selector);
        exchange.ethToTokenInputExposed(ethSold, 1, block.timestamp, address(0), alice);
        vm.stopPrank();
    }

    function test__ethToTokenInputRevertIfRecipientAddressIsZero() public {
        uint256 ethSold = 1 ether;

        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__SenderAddressIsZero.selector);
        exchange.ethToTokenInputExposed(ethSold, 1, block.timestamp, alice, address(0));
        vm.stopPrank();
    }

    function test__ethToTokenInputRevertIfTokensBoughtLessThanRequiredTokens() public fundAuto(0, 0) {
        uint256 ethSold = 1 ether;

        uint256 minTokensRequired = 10 ether;

        vm.startPrank(alice);
        vm.expectPartialRevert(UniswapV1Exchange.UniswapV1Exchange__InsufficientTokensBought.selector);
        exchange.ethToTokenInputExposed(ethSold, minTokensRequired, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    function test___ethToTokenInputRevertIfTokensBoughtIsLessThenRequiredTokens() public fundAuto(0, 0) {
        uint256 ethSold = 1 ether;
        uint256 minTokens = 10 ether;

        uint256 ethReserve = address(exchange).balance - ethSold;
        uint256 tokenReserve = token.balanceOf(address(exchange));
        uint256 tokensBought = exchange.getInputPriceExposed(ethSold, ethReserve, tokenReserve);

        vm.deal(alice, ethSold);

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientTokensBought.selector, tokensBought, minTokens
            )
        );
        exchange.ethToTokenInputExposed(ethSold, minTokens, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    function test__ethToTokenInputRevertsIfTokenTransferFailed() public {
        ERC20MockFailed failedToken = new ERC20MockFailed();
        UniswapV1ExchangeHarness failedExchange = new UniswapV1ExchangeHarness(address(failedToken));
        failedToken.mint(address(failedExchange), tokenReserve);
        vm.deal(address(failedExchange), ethReserve);

        uint256 ethSold = 1 ether;
        uint256 minTokens = 5 ether;
        uint256 ethReserveOfFailedExchange = address(failedExchange).balance - ethSold;
        uint256 tokenReserveOfFailedExchange = failedToken.balanceOf(address(failedExchange));

        uint256 tokensBought =
            failedExchange.getInputPriceExposed(ethSold, ethReserveOfFailedExchange, tokenReserveOfFailedExchange);
        vm.deal(alice, ethSold);

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__TokenTransferFailed.selector,
                address(failedExchange),
                alice,
                tokensBought
            )
        );
        failedExchange.ethToTokenInputExposed(ethSold, minTokens, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    ////////////////////////////////////////
    //ethToTokenInputSwap                 //
    ////////////////////////////////////////
    function test__ethToTokenInputSwapExecutesSuccessfully() public fundAuto(0, 0) {
        uint256 ethSold = 1 ether;
        uint256 minTokens = 5 ether;
        vm.deal(alice, ethSold);

        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenBalanceBefore = token.balanceOf(alice);
        uint256 exchangeEthBalanceBefore = address(exchange).balance;
        uint256 exchangeTokenBalanceBefore = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceBefore, ethSold);
        assertEq(aliceTokenBalanceBefore, 0);
        assertEq(exchangeEthBalanceBefore, exchange.getEthReserve());
        assertEq(exchangeTokenBalanceBefore, exchange.getTokenReserve());

        vm.startPrank(alice);
        uint256 tokensBought = exchange.ethToTokenInputSwap{value: ethSold}(minTokens, block.timestamp);
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenBalanceAfter = token.balanceOf(alice);
        uint256 exchangeEthBalanceAfter = address(exchange).balance;
        uint256 exchangeTokenBalanceAfter = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceAfter, 0);
        assertEq(aliceTokenBalanceAfter, tokensBought);
        assertEq(exchangeEthBalanceAfter, exchange.getEthReserve());
        assertEq(exchangeTokenBalanceAfter, exchange.getTokenReserve());
    }

    function test__ethToTokenInputTransferExecutesSuccessfully() public fundAuto(0, 0) {
        uint256 ethSold = 1 ether;
        uint256 minTokens = 5 ether;
        vm.deal(alice, ethSold);

        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenBalanceBefore = token.balanceOf(alice);
        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenBalanceBefore = token.balanceOf(bob);
        uint256 exchangeEthBalanceBefore = address(exchange).balance;
        uint256 exchangeTokenBalanceBefore = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceBefore, ethSold);
        assertEq(aliceTokenBalanceBefore, 0);
        assertEq(bobEthBalanceBefore, 0);
        assertEq(bobTokenBalanceBefore, 0);
        assertEq(exchangeEthBalanceBefore, exchange.getEthReserve());
        assertEq(exchangeTokenBalanceBefore, exchange.getTokenReserve());

        vm.startPrank(alice);
        uint256 tokensBought = exchange.ethToTokenInputTransfer{value: ethSold}(minTokens, block.timestamp, bob);
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenBalanceAfter = token.balanceOf(alice);
        uint256 bobEthBalanceAfter = bob.balance;
        uint256 bobTokenBalanceAfter = token.balanceOf(bob);
        uint256 exchangeEthBalanceAfter = address(exchange).balance;
        uint256 exchangeTokenBalanceAfter = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceAfter, 0);
        assertEq(aliceTokenBalanceAfter, 0);
        assertEq(bobEthBalanceAfter, 0);
        assertEq(bobTokenBalanceAfter, tokensBought);
        assertEq(exchangeEthBalanceAfter, exchange.getEthReserve());
        assertEq(exchangeTokenBalanceAfter, exchange.getTokenReserve());
    }

    function test__ethToTokenInputSwapRevertsIfEthSoldMoreThanEthReserve() public fundAuto(0, 0) {
        uint256 ethSold = 11 ether;

        vm.deal(alice, 11 ether);

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__EthSoldAmountIsMoreThanEthReserve.selector, ethSold, ethReserve
            )
        );
        exchange.ethToTokenInputSwap{value: ethSold}(1 ether, block.timestamp);
        vm.stopPrank();
    }

    function test__ethToTokenInputSwapRevertsIfEthSoldIsEqualToEthReserve() public fundAuto(0, 0) {
        uint256 ethSold = exchange.getEthReserve();

        vm.deal(alice, ethSold);

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__EthSoldAmountIsMoreThanEthReserve.selector, ethSold, ethReserve
            )
        );
        exchange.ethToTokenInputSwap{value: ethSold}(1 ether, block.timestamp);
        vm.stopPrank();
    }

    ////////////////////////////////////////
    //_ethToTokenOutput                   //
    ////////////////////////////////////////
    function test__ethToTokenOutputRevertsIfMaxEthIsZero() public {
        uint256 tokensBought = 10 ether;
        uint256 maxEth = 1 ether;
        vm.deal(alice, maxEth);

        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);
        exchange.ethToTokenOutputExposed(0, tokensBought, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    function test__ethToTokenOutputRevertsIfDeadlinePassed() public {
        uint256 deadline = block.timestamp + 1;
        uint256 tokensBought = 10 ether;
        uint256 maxEth = 1 ether;

        vm.warp(block.timestamp + 15 minutes);
        vm.deal(alice, maxEth);

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, deadline, block.timestamp
            )
        );
        exchange.ethToTokenOutputExposed(maxEth, tokensBought, deadline, alice, alice);
        vm.stopPrank();
    }

    function test__ethToTokenOutputRevertsIfSenderAddressIsZero() public {
        uint256 maxEth = 1 ether;
        uint256 tokensBought = 10 ether;

        vm.deal(alice, maxEth);

        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__SenderAddressIsZero.selector);
        exchange.ethToTokenOutputExposed(maxEth, tokensBought, block.timestamp, address(0), alice);
        vm.stopPrank();
    }

    function test__ethToTokenOutputRevertsIfReceiverAddressIsZero() public {
        uint256 maxEth = 1 ether;
        uint256 tokensBought = 10 ether;

        vm.deal(alice, maxEth);

        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__SenderAddressIsZero.selector);
        exchange.ethToTokenOutputExposed(maxEth, tokensBought, block.timestamp, alice, address(0));
        vm.stopPrank();
    }

    ////////////////////////////////////////
    //ethToTokenOutputSwap                //
    ////////////////////////////////////////
    function test__ethToTokenOutputSwapReturnsExpectedAmount() public fundAuto(0, 0) {
        uint256 maxEth = 1 ether;
        uint256 tokenBought = 5 ether;

        vm.deal(alice, maxEth);

        uint256 ethReserve = exchange.getEthReserve(); //InputReserve
        uint256 tokenReserve = exchange.getTokenReserve(); //OutputReserve

        console.log("Eth Reserve:", ethReserve);
        console.log("Tokens Reserve", tokenReserve);

        uint256 expectedEthSold = ((ethReserve * tokenBought * 1000) / ((tokenReserve - tokenBought) * 997)) + 1;

        vm.startPrank(alice);
        uint256 actualEthSold = exchange.ethToTokenOutputSwap{value: maxEth}(tokenBought, block.timestamp);
        vm.stopPrank();

        assertEq(expectedEthSold, actualEthSold);
    }

    function test__ethToTokenOutputSwapExecutesAsExpected() public fundAuto(0, 0) {
        uint256 maxEth = 1 ether;
        uint256 tokensBought = 5 ether;

        vm.deal(alice, maxEth);

        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenBalanceBefore = token.balanceOf(alice);
        uint256 exchangeEthBalanceBefore = address(exchange).balance;
        uint256 exchangeTokenBalanceBefore = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceBefore, maxEth);
        assertEq(aliceTokenBalanceBefore, 0);
        assertEq(exchangeEthBalanceBefore, ethReserve);
        assertEq(exchangeTokenBalanceBefore, tokenReserve);

        uint256 actualEthSold = exchange.getEthToTokenOutputPrice(tokensBought);
        uint256 ethToRefund = maxEth - actualEthSold;

        vm.startPrank(alice);
        exchange.ethToTokenOutputSwap{value: maxEth}(tokensBought, block.timestamp);
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenBalanceAfter = token.balanceOf(alice);
        uint256 exchangeEthBalanceAfter = address(exchange).balance;
        uint256 exchangeTokenBalanceAfter = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceAfter, ethToRefund);
        assertEq(aliceTokenBalanceAfter, tokensBought);
        assertEq(exchangeEthBalanceAfter, exchangeEthBalanceBefore + actualEthSold);
        assertEq(exchangeTokenBalanceAfter, exchangeTokenBalanceBefore - tokensBought);
    }

    function test__ethToTokenOutputSwapRevertsIfMaxEthAmountIsMoreThanEthReserve() public {
        uint256 ethReserve = exchange.getEthReserve();
        uint256 maxEth = ethReserve + 1 ether;
        uint256 tokensBought = 10 ether;

        vm.deal(alice, maxEth);

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__MaxEthIsMoreThanEthReserve.selector, maxEth, ethReserve
            )
        );
        exchange.ethToTokenOutputSwap{value: maxEth}(tokensBought, block.timestamp);
        vm.stopPrank();
    }

    function test__ethToTokenOutputSwapRevertsIfActualEthSoldIsMoreThanEthLimit() public fundAuto(0, 0) {
        uint256 maxEth = 1 ether;
        uint256 tokensBought = 50 ether;
        uint256 actualEthSold = exchange.getEthToTokenOutputPrice(tokensBought);

        vm.deal(alice, maxEth);

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__EthSoldLimitExceed.selector, maxEth, actualEthSold
            )
        );
        exchange.ethToTokenOutputSwap{value: maxEth}(tokensBought, block.timestamp);
        vm.stopPrank();
    }

    function test__ethToTokenOutputSwapRevertsIfEthTransferFailed() public fundAuto(0, 0) {
        rejectEth = new RejectEth();
        uint256 maxEth = 1 ether;
        uint256 tokensBought = 5 ether;
        uint256 actualEthSold = exchange.getEthToTokenOutputPrice(tokensBought);
        uint256 ethToRefund = maxEth - actualEthSold;

        vm.deal(address(rejectEth), maxEth);

        vm.startPrank(address(rejectEth));
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__EthTransferFailed.selector,
                address(exchange),
                address(rejectEth),
                ethToRefund
            )
        );
        exchange.ethToTokenOutputSwap{value: maxEth}(tokensBought, block.timestamp);
        vm.stopPrank();
    }

    function test__ethToTokenOutputSwapRevertsIfTokenTransferFailedToSender() public {
        ERC20MockFailed failedToken = new ERC20MockFailed();
        UniswapV1ExchangeHarness failedExchange = new UniswapV1ExchangeHarness(address(failedToken));

        uint256 maxEth = 1 ether;
        uint256 tokensBought = 5 ether;

        vm.deal(address(failedExchange), ethReserve);
        failedToken.mint(address(failedExchange), tokenReserve);
        vm.deal(alice, maxEth);

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__TokenTransferFailed.selector,
                address(failedExchange),
                alice,
                tokensBought
            )
        );
        failedExchange.ethToTokenOutputSwap{value: maxEth}(tokensBought, block.timestamp);
        vm.stopPrank();
    }

    ////////////////////////////////////////
    //ethToTokenOutputTransfer            //
    ////////////////////////////////////////
    function test__ethToTokenOutputTransferReturnsExpectedAmount() public fundAuto(0, 0) {
        uint256 maxEth = 1 ether;
        uint256 tokenBought = 5 ether;

        vm.deal(alice, maxEth);

        uint256 ethReserve = exchange.getEthReserve(); //InputReserve
        uint256 tokenReserve = exchange.getTokenReserve(); //OutputReserve

        uint256 expectedEthSold = ((ethReserve * tokenBought * 1000) / ((tokenReserve - tokenBought) * 997)) + 1;

        vm.startPrank(alice);
        uint256 actualEthSold = exchange.ethToTokenOutputTransfer{value: maxEth}(tokenBought, block.timestamp, bob);
        vm.stopPrank();

        assertEq(expectedEthSold, actualEthSold);
    }

    function test__ethToTokenOutputTransferExecutesAsExpected() public fundAuto(0, 0) {
        uint256 maxEth = 1 ether;
        uint256 tokensBought = 5 ether;

        vm.deal(alice, maxEth);

        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenBalanceBefore = token.balanceOf(alice);
        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenBalanceBefore = token.balanceOf(bob);
        uint256 exchangeEthBalanceBefore = address(exchange).balance;
        uint256 exchangeTokenBalanceBefore = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceBefore, maxEth);
        assertEq(aliceTokenBalanceBefore, 0);
        assertEq(bobEthBalanceBefore, 0);
        assertEq(bobTokenBalanceBefore, 0);
        assertEq(exchangeEthBalanceBefore, ethReserve);
        assertEq(exchangeTokenBalanceBefore, tokenReserve);

        uint256 actualEthSold = exchange.getEthToTokenOutputPrice(tokensBought);
        uint256 ethToRefund = maxEth - actualEthSold;

        vm.startPrank(alice);
        exchange.ethToTokenOutputTransfer{value: maxEth}(tokensBought, block.timestamp, bob);
        vm.stopPrank();

        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenBalanceAfter = token.balanceOf(alice);
        uint256 bobEthBalanceAfter = bob.balance;
        uint256 bobTokenBalanceAfter = token.balanceOf(bob);
        uint256 exchangeEthBalanceAfter = address(exchange).balance;
        uint256 exchangeTokenBalanceAfter = token.balanceOf(address(exchange));

        assertEq(aliceEthBalanceAfter, ethToRefund);
        assertEq(aliceTokenBalanceAfter, 0);
        assertEq(bobEthBalanceAfter, 0);
        assertEq(bobTokenBalanceAfter, tokensBought);
        assertEq(exchangeEthBalanceAfter, exchangeEthBalanceBefore + actualEthSold);
        assertEq(exchangeTokenBalanceAfter, exchangeTokenBalanceBefore - tokensBought);
    }

    ////////////////////////////////////////
    //_tokenToEthOutput                   //
    ////////////////////////////////////////
    function test__tokenToEthOutputReturnsExpectedAmount()
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 30000 ether)
    {
        uint256 tokenReserve = token.balanceOf(address(exchange)); //InputReserve
        uint256 ethReserve = address(exchange).balance; //OutputReserve
        uint256 minEthToBuy = 5 ether;
        uint256 maxTokenToSell = 12000 ether;
        uint256 deadline = block.timestamp;

        uint256 expectedAmount = (((tokenReserve * minEthToBuy) * 1000) / ((ethReserve - minEthToBuy) * 997)) + 1;

        vm.startPrank(alice);
        token.approve(address(exchange), maxTokenToSell);
        uint256 actualAmount = exchange.tokenToEthOutputExposed(maxTokenToSell, minEthToBuy, deadline, alice, alice);
        vm.stopPrank();

        assertEq(actualAmount, expectedAmount);
    }

    function test__tokenToEthOutputEmitsEventAsExpected()
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 30000 ether)
    {
        uint256 ethReserve = address(exchange).balance;
        uint256 tokenReserve = token.balanceOf(address(exchange));
        uint256 minEthToBuy = 5 ether;
        uint256 maxTokenToSell = 12000 ether;
        uint256 deadline = block.timestamp;

        uint256 actualTokenSold = (((tokenReserve * minEthToBuy) * 1000) / ((ethReserve - minEthToBuy) * 997)) + 1;

        vm.startPrank(alice);
        token.approve(address(exchange), maxTokenToSell);
        vm.expectEmit(true, true, false, true, address(exchange));
        emit UniswapV1Exchange.EthPurchase(alice, alice, actualTokenSold, minEthToBuy);
        exchange.tokenToEthOutputExposed(maxTokenToSell, minEthToBuy, deadline, alice, alice);
        vm.stopPrank();
    }

    ////////////////////////////////////////
    //tokenToEthOutputSwap                //
    ////////////////////////////////////////
    function test__tokenToEthOutputSwapExecutesSuccessfully()
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 30000 ether)
    {
        uint256 minEthToBuy = 5 ether;
        uint256 maxTokenToSell = 12000 ether;
        uint256 deadline = block.timestamp;

        uint256 exchangeEthReserveBefore = address(exchange).balance;
        uint256 exchangeTokenReserveBefore = token.balanceOf(address(exchange));
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenBalanceBefore = token.balanceOf(alice);

        assertEq(exchangeEthReserveBefore, 50 ether);
        assertEq(exchangeTokenReserveBefore, 100000 ether);
        assertEq(aliceEthBalanceBefore, 10 ether);
        assertEq(aliceTokenBalanceBefore, 30000 ether);

        vm.startPrank(alice);
        token.approve(address(exchange), maxTokenToSell);
        uint256 actualTokenSold = exchange.tokenToEthOutputSwap(maxTokenToSell, minEthToBuy, deadline);
        vm.stopPrank();

        uint256 exchangeEthReserveAfter = address(exchange).balance;
        uint256 exchangeTokenReserveAfter = token.balanceOf(address(exchange));
        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenBalanceAfter = token.balanceOf(alice);

        assertEq(exchangeEthReserveAfter, exchangeEthReserveBefore - minEthToBuy);
        assertEq(exchangeTokenReserveAfter, exchangeTokenReserveBefore + actualTokenSold);
        assertEq(aliceEthBalanceAfter, aliceEthBalanceBefore + minEthToBuy);
        assertEq(aliceTokenBalanceAfter, aliceTokenBalanceBefore - actualTokenSold);
    }

    ////////////////////////////////////////
    //tokenToEthOutputTransfer            //
    ////////////////////////////////////////
    function test__tokenToEthOutputTransferExecutesSuccessfully()
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 30000 ether)
    {
        uint256 minEthToBuy = 5 ether;
        uint256 maxTokenToSell = 12000 ether;
        uint256 deadline = block.timestamp;

        uint256 exchangeEthReserveBefore = address(exchange).balance;
        uint256 exchangeTokenReserveBefore = token.balanceOf(address(exchange));
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 aliceTokenBalanceBefore = token.balanceOf(alice);
        uint256 bobEthBalanceBefore = bob.balance;
        uint256 bobTokenBalanceBefore = token.balanceOf(bob);

        assertEq(exchangeEthReserveBefore, 50 ether);
        assertEq(exchangeTokenReserveBefore, 100000 ether);
        assertEq(aliceEthBalanceBefore, 10 ether);
        assertEq(aliceTokenBalanceBefore, 30000 ether);
        assertEq(bobEthBalanceBefore, 0);
        assertEq(bobTokenBalanceBefore, 0);

        vm.startPrank(alice);
        token.approve(address(exchange), maxTokenToSell);
        uint256 actualTokenSold = exchange.tokenToEthOutputTransfer(maxTokenToSell, minEthToBuy, deadline, bob);
        vm.stopPrank();

        uint256 exchangeEthReserveAfter = address(exchange).balance;
        uint256 exchangeTokenReserveAfter = token.balanceOf(address(exchange));
        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 aliceTokenBalanceAfter = token.balanceOf(alice);
        uint256 bobEthBalanceAfter = bob.balance;
        uint256 bobTokenBalanceAfter = token.balanceOf(bob);

        assertEq(exchangeEthReserveAfter, exchangeEthReserveBefore - minEthToBuy);
        assertEq(exchangeTokenReserveAfter, exchangeTokenReserveBefore + actualTokenSold);
        assertEq(aliceEthBalanceAfter, aliceEthBalanceBefore);
        assertEq(aliceTokenBalanceAfter, aliceTokenBalanceBefore - actualTokenSold);
        assertEq(bobEthBalanceAfter, minEthToBuy);
        assertEq(bobTokenBalanceAfter, 0);
    }
}
