// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Factory.sol";
import {UniswapV1ExchangeHarness, UniswapV1FactoryHarness} from "../unit/UniswapV1ExchangeHarness.sol";

contract TokenToTokenFuzzTest is Test {
    UniswapV1FactoryHarness public factory;
    ERC20Mock public tokenA;
    ERC20Mock public tokenB;
    UniswapV1ExchangeHarness public exchangeA;
    UniswapV1ExchangeHarness public exchangeB;

    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    modifier fundExchangeA(uint256 ethAmount, uint256 tokenAmount) {
        vm.deal(address(exchangeA), ethAmount);
        tokenA.mint(address(exchangeA), tokenAmount);
        _;
    }

    modifier fundExchangeB(uint256 ethAmount, uint256 tokenAmount) {
        vm.deal(address(exchangeB), ethAmount);
        tokenB.mint(address(exchangeB), tokenAmount);
        _;
    }

    modifier fundAlice(uint256 ethAmount, uint256 tokenAAmount, uint256 tokenBAmount) {
        vm.deal(alice, ethAmount);
        tokenA.mint(alice, tokenAAmount);
        tokenB.mint(alice, tokenBAmount);
        _;
    }

    function setUp() public {
        factory = new UniswapV1FactoryHarness();

        tokenA = new ERC20Mock();
        tokenB = new ERC20Mock();

        exchangeA = UniswapV1ExchangeHarness(factory.createExchange(address(tokenA), "UNI-TOKEN_A", "UTA"));

        exchangeB = UniswapV1ExchangeHarness(factory.createExchange(address(tokenB), "UNI-TOKEN_B", "UTB"));
    }

    ////////////////////////////////////////
    // tokenToTokenInputSwap
    ////////////////////////////////////////

    function testFuzz__tokenToTokenInputSwap(uint256 rawTokenAToSell)
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        uint256 tokenAToSell = bound(rawTokenAToSell, 1e9, 50000 ether);

        uint256 ethReserveA = address(exchangeA).balance;
        uint256 tokenReserveA = tokenA.balanceOf(address(exchangeA));
        uint256 ethReserveB = address(exchangeB).balance;
        uint256 tokenReserveB = tokenB.balanceOf(address(exchangeB));

        uint256 expectedEthBought = exchangeA.getInputPriceExposed(tokenAToSell, tokenReserveA, ethReserveA);

        uint256 expectedTokenBBought = exchangeB.getInputPriceExposed(expectedEthBought, ethReserveB, tokenReserveB);

        uint256 aliceTokenABefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBBefore = tokenB.balanceOf(alice);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenAToSell);

        uint256 actualTokenBBought =
            exchangeA.tokenToTokenInputSwap(tokenAToSell, 1, 1, block.timestamp, address(tokenB));
        vm.stopPrank();

        assertEq(actualTokenBBought, expectedTokenBBought);
        assertEq(tokenA.balanceOf(alice), aliceTokenABefore - tokenAToSell);
        assertEq(tokenB.balanceOf(alice), aliceTokenBBefore + actualTokenBBought);

        assertEq(address(exchangeA).balance, ethReserveA - expectedEthBought);
        assertEq(tokenA.balanceOf(address(exchangeA)), tokenReserveA + tokenAToSell);

        assertEq(address(exchangeB).balance, ethReserveB + expectedEthBought);
        assertEq(tokenB.balanceOf(address(exchangeB)), tokenReserveB - actualTokenBBought);
    }

    ////////////////////////////////////////
    // tokenToTokenInputTransfer
    ////////////////////////////////////////

    function testFuzz__tokenToTokenInputTransfer(uint256 rawTokenAToSell)
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        uint256 tokenAToSell = bound(rawTokenAToSell, 1e9, 50000 ether);

        uint256 ethReserveA = address(exchangeA).balance;
        uint256 tokenReserveA = tokenA.balanceOf(address(exchangeA));
        uint256 ethReserveB = address(exchangeB).balance;
        uint256 tokenReserveB = tokenB.balanceOf(address(exchangeB));

        uint256 expectedEthBought = exchangeA.getInputPriceExposed(tokenAToSell, tokenReserveA, ethReserveA);

        uint256 expectedTokenBBought = exchangeB.getInputPriceExposed(expectedEthBought, ethReserveB, tokenReserveB);

        uint256 aliceTokenABefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBBefore = tokenB.balanceOf(alice);
        uint256 bobTokenBBefore = tokenB.balanceOf(bob);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenAToSell);

        uint256 actualTokenBBought =
            exchangeA.tokenToTokenInputTransfer(tokenAToSell, 1, 1, block.timestamp, bob, address(tokenB));
        vm.stopPrank();

        assertEq(actualTokenBBought, expectedTokenBBought);
        assertEq(tokenA.balanceOf(alice), aliceTokenABefore - tokenAToSell);
        assertEq(tokenB.balanceOf(alice), aliceTokenBBefore);
        assertEq(tokenB.balanceOf(bob), bobTokenBBefore + actualTokenBBought);

        assertEq(address(exchangeA).balance, ethReserveA - expectedEthBought);
        assertEq(tokenA.balanceOf(address(exchangeA)), tokenReserveA + tokenAToSell);

        assertEq(address(exchangeB).balance, ethReserveB + expectedEthBought);
        assertEq(tokenB.balanceOf(address(exchangeB)), tokenReserveB - actualTokenBBought);
    }

    ////////////////////////////////////////
    // tokenToTokenOutputSwap
    ////////////////////////////////////////

    function testFuzz__tokenToTokenOutputSwap(uint256 rawTokenBToBuy, uint256 rawMaxTokenAToSell)
        public
        fundExchangeA(2000 ether, 4000000 ether)
        fundExchangeB(4000 ether, 6000 ether)
        fundAlice(35 ether, 135000 ether, 40 ether)
    {
        uint256 tokenBToBuy = bound(rawTokenBToBuy, 1e9, 15 ether);

        uint256 ethReserveA = address(exchangeA).balance;
        uint256 tokenReserveA = tokenA.balanceOf(address(exchangeA));
        uint256 ethReserveB = address(exchangeB).balance;
        uint256 tokenReserveB = tokenB.balanceOf(address(exchangeB));

        uint256 ethRequired = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 expectedTokenASold = exchangeA.getTokenToEthOutputPrice(ethRequired);

        uint256 maxTokenAToSell = bound(rawMaxTokenAToSell, expectedTokenASold, 135000 ether);

        uint256 aliceTokenABefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBBefore = tokenB.balanceOf(alice);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), maxTokenAToSell);

        uint256 actualTokenASold =
            exchangeA.tokenToTokenOutputSwap(tokenBToBuy, maxTokenAToSell, block.timestamp, address(tokenB));
        vm.stopPrank();

        assertEq(actualTokenASold, expectedTokenASold);
        assertEq(tokenA.balanceOf(alice), aliceTokenABefore - actualTokenASold);
        assertEq(tokenB.balanceOf(alice), aliceTokenBBefore + tokenBToBuy);

        assertEq(address(exchangeA).balance, ethReserveA - ethRequired);
        assertEq(tokenA.balanceOf(address(exchangeA)), tokenReserveA + actualTokenASold);

        assertEq(address(exchangeB).balance, ethReserveB + ethRequired);
        assertEq(tokenB.balanceOf(address(exchangeB)), tokenReserveB - tokenBToBuy);
    }

    ////////////////////////////////////////
    // tokenToTokenOutputTransfer
    ////////////////////////////////////////

    function testFuzz__tokenToTokenOutputTransfer(uint256 rawTokenBToBuy, uint256 rawMaxTokenAToSell)
        public
        fundExchangeA(2000 ether, 4000000 ether)
        fundExchangeB(4000 ether, 6000 ether)
        fundAlice(35 ether, 135000 ether, 40 ether)
    {
        uint256 tokenBToBuy = bound(rawTokenBToBuy, 1e9, 15 ether);

        uint256 ethReserveA = address(exchangeA).balance;
        uint256 tokenReserveA = tokenA.balanceOf(address(exchangeA));
        uint256 ethReserveB = address(exchangeB).balance;
        uint256 tokenReserveB = tokenB.balanceOf(address(exchangeB));

        uint256 ethRequired = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 expectedTokenASold = exchangeA.getTokenToEthOutputPrice(ethRequired);

        uint256 maxTokenAToSell = bound(rawMaxTokenAToSell, expectedTokenASold, 135000 ether);

        uint256 aliceTokenABefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBBefore = tokenB.balanceOf(alice);
        uint256 bobTokenBBefore = tokenB.balanceOf(bob);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), maxTokenAToSell);

        uint256 actualTokenASold =
            exchangeA.tokenToTokenOutputTransfer(tokenBToBuy, maxTokenAToSell, block.timestamp, bob, address(tokenB));
        vm.stopPrank();

        assertEq(actualTokenASold, expectedTokenASold);
        assertEq(tokenA.balanceOf(alice), aliceTokenABefore - actualTokenASold);
        assertEq(tokenB.balanceOf(alice), aliceTokenBBefore);
        assertEq(tokenB.balanceOf(bob), bobTokenBBefore + tokenBToBuy);

        assertEq(address(exchangeA).balance, ethReserveA - ethRequired);
        assertEq(tokenA.balanceOf(address(exchangeA)), tokenReserveA + actualTokenASold);

        assertEq(address(exchangeB).balance, ethReserveB + ethRequired);
        assertEq(tokenB.balanceOf(address(exchangeB)), tokenReserveB - tokenBToBuy);
    }

    ////////////////////////////////////////
    // tokenToExchangeInputSwap
    ////////////////////////////////////////

    function testFuzz__tokenToExchangeInputSwap(uint256 rawTokenAToSell)
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        uint256 tokenAToSell = bound(rawTokenAToSell, 1e9, 50000 ether);

        uint256 ethReserveA = address(exchangeA).balance;
        uint256 tokenReserveA = tokenA.balanceOf(address(exchangeA));
        uint256 ethReserveB = address(exchangeB).balance;
        uint256 tokenReserveB = tokenB.balanceOf(address(exchangeB));

        uint256 expectedEthBought = exchangeA.getInputPriceExposed(tokenAToSell, tokenReserveA, ethReserveA);

        uint256 expectedTokenBBought = exchangeB.getInputPriceExposed(expectedEthBought, ethReserveB, tokenReserveB);

        uint256 aliceTokenABefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBBefore = tokenB.balanceOf(alice);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenAToSell);

        uint256 actualTokenBBought =
            exchangeA.tokenToExchangeInputSwap(tokenAToSell, 1, 1, block.timestamp, address(exchangeB));
        vm.stopPrank();

        assertEq(actualTokenBBought, expectedTokenBBought);
        assertEq(tokenA.balanceOf(alice), aliceTokenABefore - tokenAToSell);
        assertEq(tokenB.balanceOf(alice), aliceTokenBBefore + actualTokenBBought);

        assertEq(address(exchangeA).balance, ethReserveA - expectedEthBought);
        assertEq(tokenA.balanceOf(address(exchangeA)), tokenReserveA + tokenAToSell);

        assertEq(address(exchangeB).balance, ethReserveB + expectedEthBought);
        assertEq(tokenB.balanceOf(address(exchangeB)), tokenReserveB - actualTokenBBought);
    }

    ////////////////////////////////////////
    // tokenToExchangeInputTransfer
    ////////////////////////////////////////

    function testFuzz__tokenToExchangeInputTransfer(uint256 rawTokenAToSell)
        public
        fundExchangeA(150 ether, 300000 ether)
        fundExchangeB(100 ether, 200 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        uint256 tokenAToSell = bound(rawTokenAToSell, 1e9, 50000 ether);

        uint256 ethReserveA = address(exchangeA).balance;
        uint256 tokenReserveA = tokenA.balanceOf(address(exchangeA));
        uint256 ethReserveB = address(exchangeB).balance;
        uint256 tokenReserveB = tokenB.balanceOf(address(exchangeB));

        uint256 expectedEthBought = exchangeA.getInputPriceExposed(tokenAToSell, tokenReserveA, ethReserveA);

        uint256 expectedTokenBBought = exchangeB.getInputPriceExposed(expectedEthBought, ethReserveB, tokenReserveB);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenAToSell);

        uint256 actualTokenBBought =
            exchangeA.tokenToExchangeInputTransfer(tokenAToSell, 1, 1, block.timestamp, bob, address(exchangeB));
        vm.stopPrank();

        assertEq(actualTokenBBought, expectedTokenBBought);
        assertEq(tokenA.balanceOf(alice), 50000 ether - tokenAToSell);
        assertEq(tokenB.balanceOf(alice), 50 ether);
        assertEq(tokenB.balanceOf(bob), actualTokenBBought);

        assertEq(address(exchangeA).balance, ethReserveA - expectedEthBought);
        assertEq(tokenA.balanceOf(address(exchangeA)), tokenReserveA + tokenAToSell);

        assertEq(address(exchangeB).balance, ethReserveB + expectedEthBought);
        assertEq(tokenB.balanceOf(address(exchangeB)), tokenReserveB - actualTokenBBought);
    }

    ////////////////////////////////////////
    // tokenToExchangeOutputSwap
    ////////////////////////////////////////

    function testFuzz__tokenToExchangeOutputSwap(uint256 rawTokenBToBuy, uint256 rawMaxTokenAToSell)
        public
        fundExchangeA(45000 ether, 67500000 ether)
        fundExchangeB(3750 ether, 10000 ether)
        fundAlice(30 ether, 70000 ether, 10 ether)
    {
        uint256 tokenBToBuy = bound(rawTokenBToBuy, 1e9, 3 ether);

        uint256 ethReserveA = address(exchangeA).balance;
        uint256 tokenReserveA = tokenA.balanceOf(address(exchangeA));
        uint256 ethReserveB = address(exchangeB).balance;
        uint256 tokenReserveB = tokenB.balanceOf(address(exchangeB));

        uint256 ethRequired = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 expectedTokenASold = exchangeA.getTokenToEthOutputPrice(ethRequired);

        uint256 maxTokenAToSell = bound(rawMaxTokenAToSell, expectedTokenASold, 70000 ether);

        uint256 aliceTokenABefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBBefore = tokenB.balanceOf(alice);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), maxTokenAToSell);

        uint256 actualTokenASold =
            exchangeA.tokenToExchangeOutputSwap(tokenBToBuy, maxTokenAToSell, block.timestamp, address(exchangeB));
        vm.stopPrank();

        assertEq(actualTokenASold, expectedTokenASold);
        assertEq(tokenA.balanceOf(alice), aliceTokenABefore - actualTokenASold);
        assertEq(tokenB.balanceOf(alice), aliceTokenBBefore + tokenBToBuy);

        assertEq(address(exchangeA).balance, ethReserveA - ethRequired);
        assertEq(tokenA.balanceOf(address(exchangeA)), tokenReserveA + actualTokenASold);

        assertEq(address(exchangeB).balance, ethReserveB + ethRequired);
        assertEq(tokenB.balanceOf(address(exchangeB)), tokenReserveB - tokenBToBuy);
    }

    ////////////////////////////////////////
    // tokenToExchangeOutputTransfer
    ////////////////////////////////////////

    function testFuzz__tokenToExchangeOutputTransfer(uint256 rawTokenBToBuy, uint256 rawMaxTokenAToSell)
        public
        fundExchangeA(45000 ether, 67500000 ether)
        fundExchangeB(3750 ether, 10000 ether)
        fundAlice(30 ether, 70000 ether, 10 ether)
    {
        uint256 tokenBToBuy = bound(rawTokenBToBuy, 1e9, 3 ether);

        uint256 ethReserveA = address(exchangeA).balance;
        uint256 tokenReserveA = tokenA.balanceOf(address(exchangeA));
        uint256 ethReserveB = address(exchangeB).balance;
        uint256 tokenReserveB = tokenB.balanceOf(address(exchangeB));

        uint256 ethRequired = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 expectedTokenASold = exchangeA.getTokenToEthOutputPrice(ethRequired);

        uint256 maxTokenAToSell = bound(rawMaxTokenAToSell, expectedTokenASold, 70000 ether);

        uint256 aliceTokenABefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBBefore = tokenB.balanceOf(alice);
        uint256 bobTokenBBefore = tokenB.balanceOf(bob);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), maxTokenAToSell);

        uint256 actualTokenASold = exchangeA.tokenToExchangeOutputTransfer(
            tokenBToBuy, maxTokenAToSell, block.timestamp, bob, address(exchangeB)
        );
        vm.stopPrank();

        assertEq(actualTokenASold, expectedTokenASold);
        assertEq(tokenA.balanceOf(alice), aliceTokenABefore - actualTokenASold);
        assertEq(tokenB.balanceOf(alice), aliceTokenBBefore);
        assertEq(tokenB.balanceOf(bob), bobTokenBBefore + tokenBToBuy);

        assertEq(address(exchangeA).balance, ethReserveA - ethRequired);
        assertEq(tokenA.balanceOf(address(exchangeA)), tokenReserveA + actualTokenASold);

        assertEq(address(exchangeB).balance, ethReserveB + ethRequired);
        assertEq(tokenB.balanceOf(address(exchangeB)), tokenReserveB - tokenBToBuy);
    }
}
