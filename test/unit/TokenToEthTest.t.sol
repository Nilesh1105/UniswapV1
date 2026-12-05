// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {console} from "forge-std/Test.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Exchange.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {ERC20MockFailed} from "../mocks/ERC20MockFailed.sol";
import {UniswapV1ExchangeHarness} from "./UniswapV1ExchangeHarness.sol";
import {UniswapV1ExchangeTest} from "./UniswapV1ExchangeTest.t.sol";
import {RejectEth} from "./UniswapV1ExchangeTest.t.sol";

contract TokenToEthTest is UniswapV1ExchangeTest {
    ////////////////////////////////////////
    //_tokenToEthInput                    //
    ////////////////////////////////////////
    function test__tokenToEthInputReturnsExpectedPrice()
        public
        fundAuto(1000 ether, 2000000 ether)
        fundAlice(20 ether, 50000 ether)
    {
        uint256 tokenToSell = 10000 ether;
        uint256 minEth = 4 ether;

        uint256 tokenReserve = token.balanceOf(address(exchange)); //InputReserve
        uint256 ethReserve = address(exchange).balance; //OutputReserve
        uint256 numerator = (tokenToSell * 997 * ethReserve);
        uint256 denominator = (tokenReserve * 1000) + (tokenToSell * 997);
        uint256 expectedAmount = numerator / denominator;

        vm.startPrank(alice);
        token.approve(address(exchange), tokenToSell);
        uint256 actualAmount = exchange.tokenToEthInputExposed(tokenToSell, minEth, block.timestamp, alice, alice);
        vm.stopPrank();

        console.log(actualAmount - expectedAmount);

        assertEq(actualAmount, expectedAmount);
    }

    function test__tokenToEthInputSwapExecutesAsExpected()
        public
        fundAuto(1000 ether, 2000000 ether)
        fundAlice(20 ether, 50000 ether)
    {
        uint256 tokenToSell = 10000 ether;
        uint256 minEth = 5 ether;

        uint256 tokenReserveBefore = token.balanceOf(address(exchange)); //InputReserve
        uint256 ethReserveBefore = address(exchange).balance; //OutputReserve
        uint256 aliceTokenBalanceBefore = token.balanceOf(alice);
        uint256 aliceEthBalanceBefore = alice.balance;

        uint256 numerator = (tokenToSell * 997 * ethReserveBefore);
        uint256 denominator = (tokenReserveBefore * 1000) + (tokenToSell * 997);
        uint256 actualEthBought = numerator / denominator;

        assertEq(tokenReserveBefore, 2000000 ether);
        assertEq(ethReserveBefore, 1000 ether);
        assertEq(aliceTokenBalanceBefore, 50000 ether);
        assertEq(aliceEthBalanceBefore, 20 ether);

        vm.startPrank(alice);
        token.approve(address(exchange), tokenToSell);
        exchange.tokenToEthInputExposed(tokenToSell, actualEthBought, block.timestamp, alice, alice);
        vm.stopPrank();

        uint256 tokenReserveAfter = token.balanceOf(address(exchange)); //InputReserve
        uint256 ethReserveAfter = address(exchange).balance; //OutputReserve
        uint256 aliceTokenBalanceAfter = token.balanceOf(alice);
        uint256 aliceEthBalanceAfter = alice.balance;

        assertEq(tokenReserveAfter, tokenReserveBefore + tokenToSell);
        assertEq(ethReserveAfter, ethReserveBefore - actualEthBought);
        assertEq(aliceTokenBalanceAfter, aliceTokenBalanceBefore - tokenToSell);
        assertEq(aliceEthBalanceAfter, aliceEthBalanceBefore + actualEthBought);
    }

    function test__tokenToEthInputTransferExecutesAsExpected()
        public
        fundAuto(1000 ether, 2000000 ether)
        fundAlice(20 ether, 50000 ether)
    {
        uint256 tokenToSell = 10000 ether;
        uint256 minEth = 5 ether;

        uint256 tokenReserveBefore = token.balanceOf(address(exchange)); //InputReserve
        uint256 ethReserveBefore = address(exchange).balance; //OutputReserve
        uint256 aliceTokenBalanceBefore = token.balanceOf(alice);
        uint256 aliceEthBalanceBefore = alice.balance;
        uint256 bobTokenBalanceBefore = token.balanceOf(bob);
        uint256 bobEthBalanceBefore = bob.balance;

        uint256 numerator = (tokenToSell * 997 * ethReserveBefore);
        uint256 denominator = (tokenReserveBefore * 1000) + (tokenToSell * 997);
        uint256 actualEthBought = numerator / denominator;

        assertEq(tokenReserveBefore, 2000000 ether);
        assertEq(ethReserveBefore, 1000 ether);
        assertEq(aliceTokenBalanceBefore, 50000 ether);
        assertEq(aliceEthBalanceBefore, 20 ether);
        assertEq(bobTokenBalanceBefore, 0);
        assertEq(bobEthBalanceBefore, 0);

        vm.startPrank(alice);
        token.approve(address(exchange), tokenToSell);
        exchange.tokenToEthInputExposed(tokenToSell, actualEthBought, block.timestamp, alice, bob);
        vm.stopPrank();

        uint256 tokenReserveAfter = token.balanceOf(address(exchange)); //InputReserve
        uint256 ethReserveAfter = address(exchange).balance; //OutputReserve
        uint256 aliceTokenBalanceAfter = token.balanceOf(alice);
        uint256 aliceEthBalanceAfter = alice.balance;
        uint256 bobTokenBalanceAfter = token.balanceOf(bob);
        uint256 bobEthBalanceAfter = bob.balance;

        assertEq(tokenReserveAfter, tokenReserveBefore + tokenToSell);
        assertEq(ethReserveAfter, ethReserveBefore - actualEthBought);
        assertEq(aliceTokenBalanceAfter, aliceTokenBalanceBefore - tokenToSell);
        assertEq(aliceEthBalanceAfter, aliceEthBalanceBefore);
        assertEq(bobTokenBalanceAfter, 0);
        assertEq(bobEthBalanceAfter, actualEthBought);
    }

    function test__tokenToEthInputEmitsEventAsExpected()
        public
        fundAuto(1000 ether, 2000000 ether)
        fundAlice(20 ether, 50000 ether)
    {
        uint256 tokenToSell = 10000 ether;
        uint256 minEth = 4 ether;

        uint256 tokenReserve = token.balanceOf(address(exchange)); //InputReserve
        uint256 ethReserve = address(exchange).balance; //OutputReserve
        uint256 numerator = (tokenToSell * 997 * ethReserve);
        uint256 denominator = (tokenReserve * 1000) + (tokenToSell * 997);
        uint256 expectedAmount = numerator / denominator;

        vm.startPrank(alice);
        token.approve(address(exchange), tokenToSell);
        vm.expectEmit(true, true, false, true, address(exchange));
        emit UniswapV1Exchange.EthPurchase(alice, alice, tokenToSell, expectedAmount);
        uint256 actualAmount = exchange.tokenToEthInputExposed(tokenToSell, minEth, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthInputRevertsIfMinEthToBuyIsZero()
        public
        fundAuto(10 ether, 20000 ether)
        fundAlice(10 ether, 20000 ether)
    {
        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);
        exchange.tokenToEthInputExposed(10000 ether, 0 ether, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthInputRevertsIfDeadlineIsPassed()
        public
        fundAuto(10 ether, 20000 ether)
        fundAlice(10 ether, 20000 ether)
    {
        uint256 deadline = block.timestamp - 1;
        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, deadline, block.timestamp
            )
        );
        exchange.tokenToEthInputExposed(10000 ether, 1 ether, deadline, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthInputRevertsIfBuyerAddressIsZero()
        public
        fundAuto(10 ether, 20000 ether)
        fundAlice(10 ether, 20000 ether)
    {
        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__SenderAddressIsZero.selector);
        exchange.tokenToEthInputExposed(10000 ether, 1 ether, block.timestamp, address(0), alice);
        vm.stopPrank();
    }

    function test__tokenToEthInputRevertsIfRecipientAddressIsZero()
        public
        fundAuto(10 ether, 20000 ether)
        fundAlice(10 ether, 20000 ether)
    {
        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__SenderAddressIsZero.selector);
        exchange.tokenToEthInputExposed(10000 ether, 1 ether, block.timestamp, alice, address(0));
        vm.stopPrank();
    }

    function test__tokenToEthInputRevertsIfEthToBuyIsMoreThanEthReserve()
        public
        fundAuto(10 ether, 20000 ether)
        fundAlice(20 ether, 20000 ether)
    {
        uint256 ethToBuy = 15 ether;
        uint256 ethReserve = address(exchange).balance;

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientEthReserve.selector, ethReserve, ethToBuy
            )
        );
        exchange.tokenToEthInputExposed(20000 ether, ethToBuy, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthInputRevertsIfEthToBuyIsEqualToEthReserve()
        public
        fundAuto(10 ether, 20000 ether)
        fundAlice(20 ether, 20000 ether)
    {
        uint256 ethReserve = address(exchange).balance;
        uint256 ethToBuy = ethReserve;

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientEthReserve.selector, ethReserve, ethToBuy
            )
        );
        exchange.tokenToEthInputExposed(20000 ether, ethToBuy, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthInputRevertsIfActualEthBoughtIsLessThanReqiredEth()
        public
        fundAuto(10 ether, 20000 ether)
        fundAlice(20 ether, 20000 ether)
    {
        uint256 requiredEth = 6 ether;
        uint256 tokensToSell = 10000 ether;
        uint256 tokenReserve = token.balanceOf(address(exchange));
        uint256 ethReserve = address(exchange).balance;
        uint256 actualEthBought = (tokensToSell * 997 * ethReserve) / ((tokenReserve * 1000) + (tokensToSell * 997));

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientEthBought.selector, requiredEth, actualEthBought
            )
        );
        exchange.tokenToEthInputExposed(10000 ether, requiredEth, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthInputRevertsIfTokenTransferFailed() public {
        UniswapV1Factory factory = new UniswapV1Factory();
        ERC20MockFailed failedToken = new ERC20MockFailed();
        UniswapV1ExchangeHarness failedExchange = new UniswapV1ExchangeHarness(address(factory), address(failedToken));

        vm.deal(address(failedExchange), 10 ether);
        failedToken.mint(address(failedExchange), 20000 ether);

        vm.deal(alice, 5 ether);
        failedToken.mint(address(alice), 5000 ether);
        uint256 tokenToSell = 3000 ether;

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__TokenTransferFailed.selector,
                alice,
                address(failedExchange),
                tokenToSell
            )
        );
        failedExchange.tokenToEthInputExposed(tokenToSell, 1 ether, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthInputRevertsIfEthTransferFailed()
        public
        fundAuto(10 ether, 20000 ether)
        fundAlice(5 ether, 10000 ether)
    {
        RejectEth receiver = new RejectEth();
        uint256 tokenToSell = 2000 ether;
        uint256 tokenReserve = token.balanceOf(address(exchange));
        uint256 ethReserve = address(exchange).balance;
        uint256 ethBought = (tokenToSell * 997 * ethReserve) / ((tokenReserve * 1000) + (tokenToSell * 997));

        vm.startPrank(alice);
        token.approve(address(exchange), tokenToSell);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__EthTransferFailed.selector, address(exchange), receiver, ethBought
            )
        );
        exchange.tokenToEthInputExposed(tokenToSell, 1e9, block.timestamp, alice, address(receiver));
        vm.stopPrank();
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

    function test__tokenToEthOutputRevertsIfMaxTokenToSellIsZero()
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 20000 ether)
    {
        uint256 minEthToBuy = 1 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);
        exchange.tokenToEthOutputExposed(0, minEthToBuy, deadline, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthOutputRevertsIfDeadlineIsPassed()
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 20000 ether)
    {
        uint256 maxTokenToSell = 3000 ether;
        uint256 minEthToBuy = 1 ether;

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, 0, block.timestamp)
        );
        exchange.tokenToEthOutputExposed(maxTokenToSell, minEthToBuy, 0, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthOutputRevertsIfBuyerAddressIsZero()
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 20000 ether)
    {
        uint256 maxTokenToSell = 3000 ether;
        uint256 minEthToBuy = 1 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__SenderAddressIsZero.selector);
        exchange.tokenToEthOutputExposed(maxTokenToSell, minEthToBuy, deadline, address(0), alice);
        vm.stopPrank();
    }

    function test__tokenToEthOutputRevertsIfRecipientAddressIsZero()
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 20000 ether)
    {
        uint256 maxTokenToSell = 3000 ether;
        uint256 minEthToBuy = 1 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__SenderAddressIsZero.selector);
        exchange.tokenToEthOutputExposed(maxTokenToSell, minEthToBuy, deadline, alice, address(0));
        vm.stopPrank();
    }

    function test__tokenToEthOutputRevertsIfEthReserveIsLessThanEthToPurchase()
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(60 ether, 200000 ether)
    {
        uint256 ethReserve = address(exchange).balance;
        uint256 maxTokenToSell = 150000 ether;
        uint256 minEthToBuy = 60 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientEthReserve.selector, ethReserve, minEthToBuy
            )
        );
        exchange.tokenToEthOutputExposed(maxTokenToSell, minEthToBuy, deadline, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthOutputRevertsIfEthReserveIsEqualToEthToPurchase()
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(60 ether, 200000 ether)
    {
        uint256 ethReserve = address(exchange).balance;
        uint256 maxTokenToSell = 150000 ether;
        uint256 minEthToBuy = 50 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientEthReserve.selector, ethReserve, minEthToBuy
            )
        );
        exchange.tokenToEthOutputExposed(maxTokenToSell, minEthToBuy, deadline, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthOutputRevertsIfMaxTokenToSellIsLessThanActualTokenSold()
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 20000 ether)
    {
        uint256 tokenReserve = token.balanceOf(address(exchange)); //InputReserve
        uint256 ethReserve = address(exchange).balance; //OutputReserve

        uint256 maxTokenToSell = 100 ether;
        uint256 minEthToBuy = 1 ether;
        uint256 deadline = block.timestamp;

        uint256 actualTokenSold = (((tokenReserve * minEthToBuy) * 1000) / ((ethReserve - minEthToBuy) * 997)) + 1;

        vm.startPrank(alice);
        token.approve(address(exchange), maxTokenToSell);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__ActualTokensSoldIsMoreThanTokenToSellLimit.selector,
                actualTokenSold,
                maxTokenToSell
            )
        );
        exchange.tokenToEthOutputExposed(maxTokenToSell, minEthToBuy, deadline, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthOutputRevertsIfTokenTransferFailed() public {
        UniswapV1Factory factory = new UniswapV1Factory();
        ERC20MockFailed failedToken = new ERC20MockFailed();
        UniswapV1ExchangeHarness failedExchange = new UniswapV1ExchangeHarness(address(factory), address(failedToken));

        uint256 _failedExchangeTokenReserve = 20000 ether;
        uint256 _failedExchangeEthReserve = 10 ether;

        uint256 maxFailedTokenToSell = 2500 ether;
        uint256 minEthToBuy = 1 ether;
        uint256 deadline = block.timestamp;

        vm.deal(address(failedExchange), _failedExchangeEthReserve);
        failedToken.mint(address(failedExchange), _failedExchangeTokenReserve);
        vm.deal(alice, minEthToBuy * 2);
        failedToken.mint(alice, maxFailedTokenToSell);

        uint256 failedExchangeTokenReserve = failedToken.balanceOf(address(failedExchange));
        uint256 failedExchangeEthReserve = address(failedExchange).balance;

        uint256 actualFailedTokenSold =
            (((failedExchangeTokenReserve * minEthToBuy) * 1000) / ((failedExchangeEthReserve - minEthToBuy) * 997)) + 1;

        vm.startPrank(alice);
        failedToken.approve(address(failedExchange), maxFailedTokenToSell);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__TokenTransferFailed.selector,
                alice,
                address(failedExchange),
                actualFailedTokenSold
            )
        );
        failedExchange.tokenToEthOutputExposed(maxFailedTokenToSell, minEthToBuy, deadline, alice, alice);
        vm.stopPrank();
    }

    function test__tokenToEthOutputRevertsIfEthTransferFailed()
        public
        fundAuto(10 ether, 20000 ether)
        fundAlice(2 ether, 3000 ether)
    {
        uint256 minEthToBuy = 1 ether;
        uint256 maxTokenToSell = 2500 ether;
        uint256 deadline = block.timestamp;

        RejectEth recipient = new RejectEth();

        vm.startPrank(alice);
        token.approve(address(exchange), maxTokenToSell);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__EthTransferFailed.selector,
                address(exchange),
                address(recipient),
                minEthToBuy
            )
        );
        exchange.tokenToEthOutputExposed(maxTokenToSell, minEthToBuy, deadline, alice, address(recipient));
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
