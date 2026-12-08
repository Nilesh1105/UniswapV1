// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {UniswapV1ExchangeTest} from "../unit/UniswapV1ExchangeTest.t.sol";

contract TokenToEthFuzzTest is UniswapV1ExchangeTest {
    ////////////////////////////////////////
    // tokenToEthInputSwap
    ////////////////////////////////////////

    function testFuzz__tokenToEthInputSwapExecutesSuccessfully(uint256 _tokenToSell)
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 30000 ether)
    {
        uint256 tokenReserveBefore = exchange.getTokenReserve();
        uint256 ethReserveBefore = exchange.getEthReserve();

        uint256 tokenToSell = bound(_tokenToSell, 1e9, token.balanceOf(alice));

        uint256 expectedEthBought =
            (tokenToSell * 997 * ethReserveBefore) / ((tokenReserveBefore * 1000) + (tokenToSell * 997));

        uint256 aliceTokenBefore = token.balanceOf(alice);
        uint256 aliceEthBefore = alice.balance;

        uint256 exchangeTokenBefore = token.balanceOf(address(exchange));
        uint256 exchangeEthBefore = address(exchange).balance;

        vm.startPrank(alice);
        token.approve(address(exchange), tokenToSell);

        uint256 actualEthBought = exchange.tokenToEthInputSwap(tokenToSell, expectedEthBought, block.timestamp);
        vm.stopPrank();

        assertEq(actualEthBought, expectedEthBought);

        assertEq(token.balanceOf(alice), aliceTokenBefore - tokenToSell);
        assertEq(alice.balance, aliceEthBefore + actualEthBought);

        assertEq(token.balanceOf(address(exchange)), exchangeTokenBefore + tokenToSell);
        assertEq(address(exchange).balance, exchangeEthBefore - actualEthBought);
    }

    ////////////////////////////////////////
    // tokenToEthInputTransfer
    ////////////////////////////////////////

    function testFuzz__tokenToEthInputTransferExecutesSuccessfully(uint256 _tokenToSell)
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 30000 ether)
    {
        uint256 tokenReserveBefore = exchange.getTokenReserve();
        uint256 ethReserveBefore = exchange.getEthReserve();

        uint256 tokenToSell = bound(_tokenToSell, 1e9, token.balanceOf(alice));

        uint256 expectedEthBought =
            (tokenToSell * 997 * ethReserveBefore) / ((tokenReserveBefore * 1000) + (tokenToSell * 997));

        uint256 aliceTokenBefore = token.balanceOf(alice);
        uint256 aliceEthBefore = alice.balance;
        uint256 bobEthBefore = bob.balance;

        uint256 exchangeTokenBefore = token.balanceOf(address(exchange));
        uint256 exchangeEthBefore = address(exchange).balance;

        vm.startPrank(alice);
        token.approve(address(exchange), tokenToSell);

        uint256 actualEthBought = exchange.tokenToEthInputTransfer(tokenToSell, expectedEthBought, block.timestamp, bob);
        vm.stopPrank();

        assertEq(actualEthBought, expectedEthBought);

        assertEq(token.balanceOf(alice), aliceTokenBefore - tokenToSell);
        assertEq(alice.balance, aliceEthBefore);
        assertEq(bob.balance, bobEthBefore + actualEthBought);

        assertEq(token.balanceOf(address(exchange)), exchangeTokenBefore + tokenToSell);
        assertEq(address(exchange).balance, exchangeEthBefore - actualEthBought);
    }

    ////////////////////////////////////////
    // tokenToEthOutputSwap
    ////////////////////////////////////////

    function testFuzz__tokenToEthOutputSwapExecutesSuccessfully(uint256 _ethToBuy, uint256 _maxTokenToSell)
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 30000 ether)
    {
        uint256 tokenReserveBefore = exchange.getTokenReserve();
        uint256 ethReserveBefore = exchange.getEthReserve();

        uint256 ethToBuy = bound(_ethToBuy, 1e9, ethReserveBefore / 5);

        uint256 expectedTokenSold = ((tokenReserveBefore * ethToBuy * 1000) / ((ethReserveBefore - ethToBuy) * 997)) + 1;

        uint256 aliceTokenBefore = token.balanceOf(alice);
        uint256 aliceEthBefore = alice.balance;

        uint256 maxTokenToSell = bound(_maxTokenToSell, expectedTokenSold, aliceTokenBefore);

        uint256 exchangeTokenBefore = token.balanceOf(address(exchange));
        uint256 exchangeEthBefore = address(exchange).balance;

        vm.startPrank(alice);
        token.approve(address(exchange), maxTokenToSell);

        uint256 actualTokenSold = exchange.tokenToEthOutputSwap(maxTokenToSell, ethToBuy, block.timestamp);
        vm.stopPrank();

        assertEq(actualTokenSold, expectedTokenSold);

        assertEq(token.balanceOf(alice), aliceTokenBefore - actualTokenSold);
        assertEq(alice.balance, aliceEthBefore + ethToBuy);

        assertEq(token.balanceOf(address(exchange)), exchangeTokenBefore + actualTokenSold);
        assertEq(address(exchange).balance, exchangeEthBefore - ethToBuy);
    }

    ////////////////////////////////////////
    // tokenToEthOutputTransfer
    ////////////////////////////////////////

    function testFuzz__tokenToEthOutputTransferExecutesSuccessfully(uint256 _ethToBuy, uint256 _maxTokenToSell)
        public
        fundAuto(50 ether, 100000 ether)
        fundAlice(10 ether, 30000 ether)
    {
        uint256 tokenReserveBefore = exchange.getTokenReserve();
        uint256 ethReserveBefore = exchange.getEthReserve();

        uint256 ethToBuy = bound(_ethToBuy, 1e9, ethReserveBefore / 5);

        uint256 expectedTokenSold = ((tokenReserveBefore * ethToBuy * 1000) / ((ethReserveBefore - ethToBuy) * 997)) + 1;

        uint256 aliceTokenBefore = token.balanceOf(alice);
        uint256 aliceEthBefore = alice.balance;
        uint256 bobTokenBefore = token.balanceOf(bob);
        uint256 bobEthBefore = bob.balance;

        uint256 maxTokenToSell = bound(_maxTokenToSell, expectedTokenSold, aliceTokenBefore);

        uint256 exchangeTokenBefore = token.balanceOf(address(exchange));
        uint256 exchangeEthBefore = address(exchange).balance;

        vm.startPrank(alice);
        token.approve(address(exchange), maxTokenToSell);

        uint256 actualTokenSold = exchange.tokenToEthOutputTransfer(maxTokenToSell, ethToBuy, block.timestamp, bob);
        vm.stopPrank();

        assertEq(actualTokenSold, expectedTokenSold);

        assertEq(token.balanceOf(alice), aliceTokenBefore - actualTokenSold);
        assertEq(alice.balance, aliceEthBefore);

        assertEq(token.balanceOf(bob), bobTokenBefore);
        assertEq(bob.balance, bobEthBefore + ethToBuy);

        assertEq(token.balanceOf(address(exchange)), exchangeTokenBefore + actualTokenSold);
        assertEq(address(exchange).balance, exchangeEthBefore - ethToBuy);
    }
}
