// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {UniswapV1ExchangeTest} from "../unit/UniswapV1ExchangeTest.t.sol";

contract EthToTokenFuzzTest is UniswapV1ExchangeTest {
    ////////////////////////////////////////
    // ethToTokenInputSwap                //
    ////////////////////////////////////////

    function testFuzz__ethToTokenInputSwapExecutesSuccessfully(uint256 _ethSold) public fundAuto(0, 0) {
        uint256 ethReserveBefore = exchange.getEthReserve();

        uint256 ethSold = bound(_ethSold, 1e9, ethReserveBefore - 1);

        vm.deal(alice, ethSold);

        uint256 aliceEthBefore = alice.balance;
        uint256 aliceTokenBefore = token.balanceOf(alice);
        uint256 exchangeEthBefore = address(exchange).balance;
        uint256 exchangeTokenBefore = token.balanceOf(address(exchange));

        vm.prank(alice);
        uint256 tokensBought = exchange.ethToTokenInputSwap{value: ethSold}(1, block.timestamp);

        assertGt(tokensBought, 0);

        assertEq(alice.balance, aliceEthBefore - ethSold);
        assertEq(token.balanceOf(alice), aliceTokenBefore + tokensBought);

        assertEq(address(exchange).balance, exchangeEthBefore + ethSold);
        assertEq(token.balanceOf(address(exchange)), exchangeTokenBefore - tokensBought);
    }

    ////////////////////////////////////////
    // ethToTokenInputTransfer            //
    ////////////////////////////////////////

    function testFuzz__ethToTokenInputTransferExecutesSuccessfully(uint256 _ethSold) public fundAuto(0, 0) {
        uint256 ethReserveBefore = exchange.getEthReserve();

        uint256 ethSold = bound(_ethSold, 1e9, ethReserveBefore - 1);

        vm.deal(alice, ethSold);

        uint256 aliceEthBefore = alice.balance;
        uint256 aliceTokenBefore = token.balanceOf(alice);
        uint256 bobTokenBefore = token.balanceOf(bob);

        uint256 exchangeEthBefore = address(exchange).balance;
        uint256 exchangeTokenBefore = token.balanceOf(address(exchange));

        vm.prank(alice);
        uint256 tokensBought = exchange.ethToTokenInputTransfer{value: ethSold}(1, block.timestamp, bob);

        assertGt(tokensBought, 0);

        assertEq(alice.balance, aliceEthBefore - ethSold);
        assertEq(token.balanceOf(alice), aliceTokenBefore);
        assertEq(token.balanceOf(bob), bobTokenBefore + tokensBought);

        assertEq(address(exchange).balance, exchangeEthBefore + ethSold);
        assertEq(token.balanceOf(address(exchange)), exchangeTokenBefore - tokensBought);
    }

    ////////////////////////////////////////
    // ethToTokenOutputSwap               //
    ////////////////////////////////////////

    function testFuzz__ethToTokenOutputSwapExecutesSuccessfully(uint256 _tokensBought, uint256 _maxEth)
        public
        fundAuto(0, 0)
    {
        uint256 ethReserveBefore = exchange.getEthReserve();
        uint256 tokenReserveBefore = exchange.getTokenReserve();

        // Restrict token output to a quarter of the reserve.
        uint256 tokensBought = bound(_tokensBought, 1e9, tokenReserveBefore / 4);

        uint256 expectedEthSold = exchange.getEthToTokenOutputPrice(tokensBought);

        uint256 maxEth = bound(_maxEth, expectedEthSold, ethReserveBefore - 1);

        vm.deal(alice, maxEth);

        uint256 aliceEthBefore = alice.balance;
        uint256 aliceTokenBefore = token.balanceOf(alice);

        uint256 exchangeEthBefore = address(exchange).balance;
        uint256 exchangeTokenBefore = token.balanceOf(address(exchange));

        vm.prank(alice);
        uint256 actualEthSold = exchange.ethToTokenOutputSwap{value: maxEth}(tokensBought, block.timestamp);

        assertEq(actualEthSold, expectedEthSold);

        assertEq(alice.balance, aliceEthBefore - actualEthSold);
        assertEq(token.balanceOf(alice), aliceTokenBefore + tokensBought);

        assertEq(address(exchange).balance, exchangeEthBefore + actualEthSold);

        assertEq(token.balanceOf(address(exchange)), exchangeTokenBefore - tokensBought);
    }

    ////////////////////////////////////////
    // ethToTokenOutputTransfer           //
    ////////////////////////////////////////

    function testFuzz__ethToTokenOutputTransferExecutesSuccessfully(uint256 _tokensBought, uint256 _maxEth)
        public
        fundAuto(0, 0)
    {
        uint256 ethReserveBefore = exchange.getEthReserve();
        uint256 tokenReserveBefore = exchange.getTokenReserve();

        // Restrict token output to a quarter of the reserve.
        uint256 tokensBought = bound(_tokensBought, 1e9, tokenReserveBefore / 4);

        uint256 expectedEthSold = exchange.getEthToTokenOutputPrice(tokensBought);

        uint256 maxEth = bound(_maxEth, expectedEthSold, ethReserveBefore - 1);

        vm.deal(alice, maxEth);

        uint256 aliceEthBefore = alice.balance;
        uint256 aliceTokenBefore = token.balanceOf(alice);
        uint256 bobTokenBefore = token.balanceOf(bob);

        uint256 exchangeEthBefore = address(exchange).balance;
        uint256 exchangeTokenBefore = token.balanceOf(address(exchange));

        vm.prank(alice);
        uint256 actualEthSold = exchange.ethToTokenOutputTransfer{value: maxEth}(tokensBought, block.timestamp, bob);

        assertEq(actualEthSold, expectedEthSold);

        assertEq(alice.balance, aliceEthBefore - actualEthSold);
        assertEq(token.balanceOf(alice), aliceTokenBefore);
        assertEq(token.balanceOf(bob), bobTokenBefore + tokensBought);

        assertEq(address(exchange).balance, exchangeEthBefore + actualEthSold);

        assertEq(token.balanceOf(address(exchange)), exchangeTokenBefore - tokensBought);
    }
}
