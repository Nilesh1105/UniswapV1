// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {UniswapV1ExchangeTest} from "./UniswapV1ExchangeTest.t.sol";
import {UniswapV1ExchangeHarness} from "./UniswapV1ExchangeHarness.sol";
import {ERC20MockFailed} from "../mocks/ERC20MockFailed.sol";

contract EthToTokenTest is UniswapV1ExchangeTest {
    // uint256 public ethReserve = 10 ether;
    // uint256 public tokenReserve = 100 ether;
    // address public alice = makeAddr("alice");

    ////////////////////////////////////////
    //_ethToTokenInput                    //
    ////////////////////////////////////////
    function test__ethToTokenInputRevertIfEthSoldAmountIsZero() public {
        vm.startPrank(alice);
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsNotZero.selector);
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
        // ethToTokenInputExposed(uint256 _ethSold, uint256 _minTokens, uint256 _deadline, address _sender, address _recipient)
        // UniswapV1Exchange__DeadlineIsPassed(_deadline, block.timestamp);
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

    function test__ethToTokenInputRevertIfTokensBoughtLessThanRequiredTokens() public {
        uint256 ethSold = 1 ether;

        uint256 minTokensRequired = 10 ether;

        vm.startPrank(alice);
        vm.expectPartialRevert(UniswapV1Exchange.UniswapV1Exchange__InsufficientTokensBought.selector);
        exchange.ethToTokenInputExposed(ethSold, minTokensRequired, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    function test___ethToTokenInputRevertIfTokensBoughtIsLessThenRequiredTokens() public {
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
            exchange.getInputPriceExposed(ethSold, ethReserveOfFailedExchange, tokenReserveOfFailedExchange);
        vm.deal(alice, ethSold);

        vm.startPrank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__TokenTransferFailed.selector, alice, tokensBought
            )
        );
        failedExchange.ethToTokenInputExposed(ethSold, minTokens, block.timestamp, alice, alice);
        vm.stopPrank();
    }

    ////////////////////////////////////////
    //ethToTokenInputSwap                 //
    ////////////////////////////////////////
    function test__ethToTokenInputSwapRevertsIfEthSoldMoreThanEthReserve() public {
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

    function test__ethToTokenInputSwapExecutesSuccessfully() public {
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

    function test__ethToTokenInputTransferExecutesSuccessfully() public {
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
}
