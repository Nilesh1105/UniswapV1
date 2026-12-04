// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {console} from "forge-std/Test.sol";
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
        ERC20MockFailed failedToken = new ERC20MockFailed();
        UniswapV1ExchangeHarness failedExchange = new UniswapV1ExchangeHarness(address(failedToken));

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
}
