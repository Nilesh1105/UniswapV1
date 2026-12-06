// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Factory.sol";
import {UniswapV1ExchangeHarness, UniswapV1FactoryHarness} from "./UniswapV1ExchangeHarness.sol";
import {UniswapV1ExchangeTest} from "./UniswapV1ExchangeTest.t.sol";
import {ERC20MockFailed} from "../mocks/ERC20MockFailed.sol";

contract TokenToTokenTest is Test {
    UniswapV1FactoryHarness public factory;
    ERC20Mock public tokenA;
    ERC20Mock public tokenB;
    UniswapV1ExchangeHarness public exchangeA;
    UniswapV1ExchangeHarness public exchangeB;
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    modifier fundExchangeA(uint256 _ethAmount, uint256 _tokenAmount) {
        vm.deal(address(exchangeA), _ethAmount);
        tokenA.mint(address(exchangeA), _tokenAmount);
        _;
    }

    modifier fundExchangeB(uint256 _ethAmount, uint256 _tokenAmount) {
        vm.deal(address(exchangeB), _ethAmount);
        tokenB.mint(address(exchangeB), _tokenAmount);
        _;
    }

    modifier fundAlice(uint256 _ethAmount, uint256 _tokenAAmount, uint256 _tokenBAmount) {
        vm.deal(alice, _ethAmount);
        tokenA.mint(alice, _tokenAAmount);
        tokenB.mint(alice, _tokenBAmount);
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
    //_tokenToTokenInput                  //
    ////////////////////////////////////////
    function test__tokenToTokenInputReturnsExpectedAmount()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        uint256 tokenToSell = 3000 ether;
        uint256 minEthToBuy = 1 ether;
        uint256 minTokenToBuy = 1 ether;
        uint256 deadline = block.timestamp;
        address exchangeBAddress = address(exchangeB);

        uint256 exchangeAEthReserve = address(exchangeA).balance;
        uint256 exchangeATokenReserve = tokenA.balanceOf(address(exchangeA));
        uint256 expectedEthBought =
            exchangeA.getInputPriceExposed(tokenToSell, exchangeATokenReserve, exchangeAEthReserve);
        console.log(expectedEthBought, minEthToBuy);

        uint256 exchangeBEthReserve = address(exchangeB).balance;
        uint256 exchangeBTokenReserve = tokenB.balanceOf(address(exchangeB));
        uint256 expectedTokenBought =
            exchangeB.getInputPriceExposed(expectedEthBought, exchangeBEthReserve, exchangeBTokenReserve);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenToSell);
        uint256 actualTokenBought = exchangeA.tokenToTokenInputExposed(
            tokenToSell, minEthToBuy, minTokenToBuy, deadline, alice, alice, exchangeBAddress
        );
        vm.stopPrank();

        assertEq(expectedTokenBought, actualTokenBought);
    }

    function test__tokenToTokenInputEmitsEventAsExpected()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        uint256 tokenToSell = 3000 ether;
        uint256 minEthToBuy = 1 ether;
        uint256 minTokenToBuy = 1 ether;
        uint256 deadline = block.timestamp;
        address exchangeBAddress = address(exchangeB);

        uint256 exchangeAEthReserve = address(exchangeA).balance;
        uint256 exchangeATokenReserve = tokenA.balanceOf(address(exchangeA));
        uint256 expectedEthBought =
            exchangeA.getInputPriceExposed(tokenToSell, exchangeATokenReserve, exchangeAEthReserve);
        console.log(expectedEthBought, minEthToBuy);

        uint256 exchangeBEthReserve = address(exchangeB).balance;
        uint256 exchangeBTokenReserve = tokenB.balanceOf(address(exchangeB));
        uint256 expectedTokenBBought =
            exchangeB.getInputPriceExposed(expectedEthBought, exchangeBEthReserve, exchangeBTokenReserve);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenToSell);
        vm.expectEmit(true, true, false, true, address(exchangeA));
        emit UniswapV1Exchange.TokenToTokenPurchase(
            alice, alice, address(exchangeA), tokenToSell, expectedEthBought, expectedTokenBBought
        );

        exchangeA.tokenToTokenInputExposed(
            tokenToSell, minEthToBuy, minTokenToBuy, deadline, alice, alice, exchangeBAddress
        );
        vm.stopPrank();
    }

    function test__tokenToTokenInputRevertsIfTokenToSellIsZero()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
    {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);

        exchangeA.tokenToTokenInputExposed(0, 1 ether, 1 ether, block.timestamp, alice, alice, address(exchangeB));
    }

    function test__tokenToTokenInputRevertsIfMinEthToBuyIsZero()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
    {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);

        exchangeA.tokenToTokenInputExposed(3000 ether, 0, 1 ether, block.timestamp, alice, alice, address(exchangeB));
    }

    function test__tokenToTokenInputRevertsIfMinTokenToBuyIsZero()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
    {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);

        exchangeA.tokenToTokenInputExposed(3000 ether, 1 ether, 0, block.timestamp, alice, alice, address(exchangeB));
    }

    function test__tokenToTokenInputRevertsIfDeadlineIsPassed()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
    {
        vm.warp(block.timestamp + 10);
        uint256 deadline = block.timestamp - 1;

        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__DeadlineIsPassed.selector, deadline, block.timestamp
            )
        );

        exchangeA.tokenToTokenInputExposed(3000 ether, 1 ether, 1 ether, deadline, alice, alice, address(exchangeB));
    }

    function test__tokenToTokenInputRevertsIfBuyerIsZero()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
    {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__SenderAddressIsZero.selector);

        exchangeA.tokenToTokenInputExposed(
            3000 ether, 1 ether, 1 ether, block.timestamp, address(0), alice, address(exchangeB)
        );
    }

    function test__tokenToTokenInputRevertsIfRecipientIsZero()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
    {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__SenderAddressIsZero.selector);

        exchangeA.tokenToTokenInputExposed(
            3000 ether, 1 ether, 1 ether, block.timestamp, alice, address(0), address(exchangeB)
        );
    }

    function test__tokenToTokenInputRevertsIfExchangeAddressIsZero()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
    {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__InvalidExchangeAddress.selector);

        exchangeA.tokenToTokenInputExposed(3000 ether, 1 ether, 1 ether, block.timestamp, alice, alice, address(0));
    }

    function test__tokenToTokenInputRevertsIfExchangeIsNotRegistered()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
    {
        address invalidExchange = makeAddr("invalidExchange");

        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__InvalidExchangeAddress.selector);

        exchangeA.tokenToTokenInputExposed(3000 ether, 1 ether, 1 ether, block.timestamp, alice, alice, invalidExchange);
    }

    function test__tokenToTokenInputRevertsIfInsufficientEthIsBought()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        uint256 tokenToSell = 3000 ether;
        uint256 expectedEthBought = exchangeA.getInputPriceExposed(
            tokenToSell, tokenA.balanceOf(address(exchangeA)), address(exchangeA).balance
        );

        uint256 minEthToBuy = expectedEthBought + 1;

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenToSell);

        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientEthBought.selector, minEthToBuy, expectedEthBought
            )
        );

        exchangeA.tokenToTokenInputExposed(
            tokenToSell, minEthToBuy, 1 ether, block.timestamp, alice, alice, address(exchangeB)
        );
        vm.stopPrank();
    }

    function test__tokenToTokenInputRevertsIfInsufficientTokensAreBought()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        uint256 tokenToSell = 3000 ether;
        uint256 minEthToTransfer = 1 ether;
        uint256 exchangeAEthreserve = address(exchangeA).balance;
        uint256 exchangeATokenReserve = tokenA.balanceOf(address(exchangeA));
        uint256 actualEthBought =
            exchangeA.getInputPriceExposed(tokenToSell, exchangeATokenReserve, exchangeAEthreserve);

        uint256 exchangeBEthReserve = address(exchangeB).balance; //InputReserve of ExchangeA
        uint256 exchangeBTokenReserve = tokenB.balanceOf(address(exchangeB)); //OutputReserve of ExchangeA
        uint256 actualTokenBought =
            exchangeA.getInputPriceExposed(actualEthBought, exchangeBEthReserve, exchangeBTokenReserve); //minTokenToBuy
        uint256 minTokenRequired = actualTokenBought + 1; //minTokenToBuy
        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenToSell);
        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__InsufficientTokensBought.selector,
                actualTokenBought,
                minTokenRequired
            )
        );
        exchangeA.tokenToTokenInputExposed(
            tokenToSell, minEthToTransfer, minTokenRequired, block.timestamp, alice, alice, address(exchangeB)
        );
        vm.stopPrank();
    }

    ////////////////////////////////////////
    //tokenToTokenInputSwap               //
    ////////////////////////////////////////
    function test__tokenToTokenInputSwapExecutedSuccessfully()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        uint256 exchangeAEthReserveBefore = address(exchangeA).balance;
        uint256 exchangeBEthReserveBefore = address(exchangeB).balance;
        uint256 aliceEthReserveBefore = address(alice).balance;
        uint256 exchangeATokenReserveBefore = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBTokenReserveBefore = tokenB.balanceOf(address(exchangeB));
        uint256 aliceTokenAReserveBefore = tokenA.balanceOf(address(alice));
        uint256 aliceTokenBReserveBefore = tokenB.balanceOf(address(alice));

        assertEq(exchangeAEthReserveBefore, 100 ether);
        assertEq(exchangeBEthReserveBefore, 120 ether);
        assertEq(aliceEthReserveBefore, 20 ether);
        assertEq(exchangeATokenReserveBefore, 200000 ether);
        assertEq(exchangeBTokenReserveBefore, 240 ether);
        assertEq(aliceTokenAReserveBefore, 50000 ether);
        assertEq(aliceTokenBReserveBefore, 50 ether);

        uint256 tokenAToSell = 3000 ether;
        uint256 minEthToBuy = 1 ether;
        uint256 minTokenBToBuy = 1 ether;
        uint256 deadline = block.timestamp;

        uint256 expectedEthBought =
            exchangeA.getInputPriceExposed(tokenAToSell, exchangeATokenReserveBefore, exchangeAEthReserveBefore);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenAToSell);
        uint256 tokenBought =
            exchangeA.tokenToTokenInputSwap(tokenAToSell, minEthToBuy, minTokenBToBuy, deadline, address(tokenB));
        vm.stopPrank();

        uint256 exchangeAEthReserveAfter = address(exchangeA).balance;
        uint256 exchangeBEthReserveAfter = address(exchangeB).balance;
        uint256 aliceEthReserveAfter = address(alice).balance;
        uint256 exchangeATokenReserveAfter = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBTokenReserveAfter = tokenB.balanceOf(address(exchangeB));
        uint256 aliceTokenAReserveAfter = tokenA.balanceOf(address(alice));
        uint256 aliceTokenBReserveAfter = tokenB.balanceOf(address(alice));

        assertEq(exchangeAEthReserveAfter, exchangeAEthReserveBefore - expectedEthBought);
        assertEq(exchangeBEthReserveAfter, exchangeBEthReserveBefore + expectedEthBought);
        assertEq(aliceEthReserveAfter, aliceEthReserveBefore);
        assertEq(exchangeATokenReserveAfter, exchangeATokenReserveBefore + tokenAToSell);
        assertEq(exchangeBTokenReserveAfter, exchangeBTokenReserveBefore - tokenBought);
        assertEq(aliceTokenAReserveAfter, aliceTokenAReserveBefore - tokenAToSell);
        assertEq(aliceTokenBReserveAfter, aliceTokenBReserveBefore + tokenBought);
    }

    ////////////////////////////////////////
    //tokenToTokenInputTransfer           //
    ////////////////////////////////////////
    function test__tokenToTokenInputTransferExecutedSuccessfully()
        public
        fundExchangeA(150 ether, 300000 ether)
        fundExchangeB(100 ether, 200 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        uint256 exchangeAEthReserveBefore = address(exchangeA).balance;
        uint256 exchangeBEthReserveBefore = address(exchangeB).balance;
        uint256 aliceEthReserveBefore = address(alice).balance;
        uint256 bobEthReserveBefore = address(bob).balance;
        uint256 exchangeATokenReserveBefore = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBTokenReserveBefore = tokenB.balanceOf(address(exchangeB));
        uint256 aliceTokenAReserveBefore = tokenA.balanceOf(address(alice));
        uint256 aliceTokenBReserveBefore = tokenB.balanceOf(address(alice));
        uint256 bobTokenAReserveBefore = tokenA.balanceOf(address(bob));
        uint256 bobTokenBReserveBefore = tokenB.balanceOf(address(bob));

        assertEq(exchangeAEthReserveBefore, 150 ether);
        assertEq(exchangeBEthReserveBefore, 100 ether);
        assertEq(aliceEthReserveBefore, 20 ether);
        assertEq(bobEthReserveBefore, 0);
        assertEq(exchangeATokenReserveBefore, 300000 ether);
        assertEq(exchangeBTokenReserveBefore, 200 ether);
        assertEq(aliceTokenAReserveBefore, 50000 ether);
        assertEq(aliceTokenBReserveBefore, 50 ether);
        assertEq(bobTokenAReserveBefore, 0);
        assertEq(bobTokenBReserveBefore, 0);

        uint256 tokenAToSell = 3000 ether;
        uint256 minEthToBuy = 1 ether;
        uint256 minTokenBToBuy = 1 ether;
        uint256 deadline = block.timestamp;

        uint256 expectedEthBought =
            exchangeA.getInputPriceExposed(tokenAToSell, exchangeATokenReserveBefore, exchangeAEthReserveBefore);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenAToSell);
        uint256 tokenBought = exchangeA.tokenToTokenInputTransfer(
            tokenAToSell, minEthToBuy, minTokenBToBuy, deadline, bob, address(tokenB)
        );
        vm.stopPrank();

        uint256 exchangeAEthReserveAfter = address(exchangeA).balance;
        uint256 exchangeBEthReserveAfter = address(exchangeB).balance;
        uint256 aliceEthReserveAfter = address(alice).balance;
        uint256 bobEthReserveAfter = address(bob).balance;
        uint256 exchangeATokenReserveAfter = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBTokenReserveAfter = tokenB.balanceOf(address(exchangeB));
        uint256 aliceTokenAReserveAfter = tokenA.balanceOf(address(alice));
        uint256 aliceTokenBReserveAfter = tokenB.balanceOf(address(alice));
        uint256 bobTokenAReserveAfter = tokenA.balanceOf(address(bob));
        uint256 bobTokenBReserveAfter = tokenB.balanceOf(address(bob));

        assertEq(exchangeAEthReserveAfter, exchangeAEthReserveBefore - expectedEthBought);
        assertEq(exchangeBEthReserveAfter, exchangeBEthReserveBefore + expectedEthBought);
        assertEq(aliceEthReserveAfter, aliceEthReserveBefore);
        assertEq(bobEthReserveAfter, bobEthReserveBefore);
        assertEq(exchangeATokenReserveAfter, exchangeATokenReserveBefore + tokenAToSell);
        assertEq(exchangeBTokenReserveAfter, exchangeBTokenReserveBefore - tokenBought);
        assertEq(aliceTokenAReserveAfter, aliceTokenAReserveBefore - tokenAToSell);
        assertEq(aliceTokenBReserveAfter, aliceTokenBReserveBefore);
        assertEq(bobTokenAReserveAfter, bobTokenAReserveBefore);
        assertEq(bobTokenBReserveAfter, bobTokenBReserveBefore + tokenBought);
    }

    ////////////////////////////////////////
    //_tokenToTokenOutput                 //
    ////////////////////////////////////////
    function test__tokenToTokenOutputReturnsExpectedAmount()
        public
        fundExchangeA(2000 ether, 4000000 ether)
        fundExchangeB(4000 ether, 6000 ether)
        fundAlice(35 ether, 135000 ether, 40 ether)
    {
        uint256 tokenBToBuy = 15 ether;
        uint256 maxTokenAToSell = 21000 ether;
        uint256 deadline = block.timestamp;
        address exchangeAddr = factory.getExchangeAddress(address(tokenB));

        uint256 ethUsedInTransaction = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 expectedTokenASold = exchangeA.getTokenToEthOutputPrice(ethUsedInTransaction);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), maxTokenAToSell);
        uint256 actualTokenASold =
            exchangeA.tokenToTokenOutputExposed(tokenBToBuy, maxTokenAToSell, deadline, alice, alice, exchangeAddr);
        vm.stopPrank();

        assertEq(expectedTokenASold, actualTokenASold);
    }

    function test__tokenToTokenOutputEmitsCorrectEventForSameRecipient()
        public
        fundExchangeA(2000 ether, 4000000 ether)
        fundExchangeB(4000 ether, 6000 ether)
        fundAlice(35 ether, 135000 ether, 40 ether)
    {
        uint256 tokenBToBuy = 15 ether;
        uint256 maxTokenAToSell = 21000 ether;
        uint256 deadline = block.timestamp;
        address exchangeAddr = factory.getExchangeAddress(address(tokenB));

        uint256 ethUsedInTransaction = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 expectedTokenASold = exchangeA.getTokenToEthOutputPrice(ethUsedInTransaction);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), maxTokenAToSell);
        vm.expectEmit(true, true, true, true, address(exchangeA));
        emit UniswapV1Exchange.TokenToTokenPurchase(
            alice, alice, exchangeAddr, expectedTokenASold, ethUsedInTransaction, tokenBToBuy
        );
        exchangeA.tokenToTokenOutputExposed(tokenBToBuy, maxTokenAToSell, deadline, alice, alice, exchangeAddr);
        vm.stopPrank();
    }

    function test__tokenToTokenOutputEmitsCorrectEventForDifferentRecipient()
        public
        fundExchangeA(2000 ether, 4000000 ether)
        fundExchangeB(4000 ether, 6000 ether)
        fundAlice(35 ether, 135000 ether, 40 ether)
    {
        uint256 tokenBToBuy = 15 ether;
        uint256 maxTokenAToSell = 21000 ether;
        uint256 deadline = block.timestamp;
        address exchangeAddr = factory.getExchangeAddress(address(tokenB));

        uint256 ethUsedInTransaction = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 expectedTokenASold = exchangeA.getTokenToEthOutputPrice(ethUsedInTransaction);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), maxTokenAToSell);
        vm.expectEmit(true, true, true, true, address(exchangeA));
        emit UniswapV1Exchange.TokenToTokenPurchase(
            alice, bob, exchangeAddr, expectedTokenASold, ethUsedInTransaction, tokenBToBuy
        );
        exchangeA.tokenToTokenOutputExposed(tokenBToBuy, maxTokenAToSell, deadline, alice, bob, exchangeAddr);
        vm.stopPrank();
    }

    function test__tokenToTokenOutputRevertsIfTokenBToBuyIsZero()
        public
        fundExchangeA(2000 ether, 4000000 ether)
        fundExchangeB(4000 ether, 6000 ether)
    {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);

        exchangeA.tokenToTokenOutputExposed(0, 21000 ether, block.timestamp, alice, alice, address(exchangeB));
    }

    function test__tokenToTokenOutputRevertsIfMaxTokenAToSellIsZero()
        public
        fundExchangeA(2000 ether, 4000000 ether)
        fundExchangeB(4000 ether, 6000 ether)
    {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);

        exchangeA.tokenToTokenOutputExposed(15 ether, 0, block.timestamp, alice, alice, address(exchangeB));
    }

    function test__tokenToTokenOutputRevertsIfBuyerIsZero()
        public
        fundExchangeA(2000 ether, 4000000 ether)
        fundExchangeB(4000 ether, 6000 ether)
    {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__SenderAddressIsZero.selector);

        exchangeA.tokenToTokenOutputExposed(
            15 ether, 21000 ether, block.timestamp, address(0), alice, address(exchangeB)
        );
    }

    function test__tokenToTokenOutputRevertsIfRecipientIsZero()
        public
        fundExchangeA(2000 ether, 4000000 ether)
        fundExchangeB(4000 ether, 6000 ether)
    {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__SenderAddressIsZero.selector);

        exchangeA.tokenToTokenOutputExposed(
            15 ether, 21000 ether, block.timestamp, alice, address(0), address(exchangeB)
        );
    }

    function test__tokenToTokenOutputRevertsIfExchangeAddressIsZero()
        public
        fundExchangeA(2000 ether, 4000000 ether)
        fundExchangeB(4000 ether, 6000 ether)
    {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__InvalidExchangeAddress.selector);

        exchangeA.tokenToTokenOutputExposed(15 ether, 21000 ether, block.timestamp, alice, alice, address(0));
    }

    function test__tokenToTokenOutputRevertsIfExchangeIsNotRegistered()
        public
        fundExchangeA(2000 ether, 4000000 ether)
        fundExchangeB(4000 ether, 6000 ether)
    {
        address invalidExchange = makeAddr("invalidExchange");

        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__InvalidExchangeAddress.selector);

        exchangeA.tokenToTokenOutputExposed(15 ether, 21000 ether, block.timestamp, alice, alice, invalidExchange);
    }

    function test__tokenToTokenOutputRevertsIfExchangeIsSame() public fundExchangeA(2000 ether, 4000000 ether) {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__InvalidExchangeAddress.selector);

        exchangeA.tokenToTokenOutputExposed(15 ether, 21000 ether, block.timestamp, alice, alice, address(exchangeA));
    }

    function test__tokenToTokenOutputRevertsIfActualTokenASoldExceedsMaxLimit()
        public
        fundExchangeA(2000 ether, 4000000 ether)
        fundExchangeB(4000 ether, 6000 ether)
    {
        uint256 tokenBToBuy = 15 ether;

        uint256 actualEthRequired = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);

        uint256 actualTokenASold = exchangeA.getTokenToEthOutputPrice(actualEthRequired);

        uint256 maxTokenAToSell = actualTokenASold - 1;

        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__ActualTokensSoldIsMoreThanTokenToSellLimit.selector,
                actualTokenASold,
                maxTokenAToSell
            )
        );

        exchangeA.tokenToTokenOutputExposed(
            tokenBToBuy, maxTokenAToSell, block.timestamp, alice, alice, address(exchangeB)
        );
    }

    function test__tokenToTokenOutputRevertsIfTokenTransferFailed() public {
        ERC20MockFailed failedToken = new ERC20MockFailed();

        UniswapV1ExchangeHarness failedExchangeA =
            UniswapV1ExchangeHarness(factory.createExchange(address(failedToken), "UNI-FAILED", "UF"));

        vm.deal(address(failedExchangeA), 100 ether);
        failedToken.mint(address(failedExchangeA), 200000 ether);

        vm.deal(address(exchangeB), 120 ether);
        tokenB.mint(address(exchangeB), 240 ether);

        uint256 tokenBToBuy = 10 ether;
        uint256 deadline = block.timestamp;

        uint256 actualEthRequired = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);

        uint256 actualTokenASold = failedExchangeA.getTokenToEthOutputPrice(actualEthRequired);

        uint256 maxTokenAToSell = actualTokenASold;

        failedToken.mint(alice, maxTokenAToSell);

        vm.startPrank(alice);
        failedToken.approve(address(failedExchangeA), maxTokenAToSell);

        vm.expectRevert(
            abi.encodeWithSelector(
                UniswapV1Exchange.UniswapV1Exchange__TokenTransferFailed.selector,
                alice,
                address(failedExchangeA),
                actualTokenASold
            )
        );

        failedExchangeA.tokenToTokenOutputExposed(
            tokenBToBuy, maxTokenAToSell, deadline, alice, alice, address(exchangeB)
        );

        vm.stopPrank();
    }

    ////////////////////////////////////////
    //tokenToTokenOutputSwap              //
    ////////////////////////////////////////
    function test__tokenToTokenOutputSwapExecutedSuccessfully()
        public
        fundExchangeA(45000 ether, 67500000 ether)
        fundExchangeB(3750 ether, 10000 ether)
        fundAlice(30 ether, 70000 ether, 10 ether)
    {
        uint256 tokenBToBuy = 3 ether;
        uint256 maxTokenAToSell = 13000 ether;
        uint256 deadline = block.timestamp;

        uint256 ethForTransaction = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 actualTokenASold = exchangeA.getTokenToEthOutputPrice(ethForTransaction);

        uint256 exchangeAEthReserveBefore = address(exchangeA).balance;
        uint256 exchangeATokenReserveBefore = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthReserveBefore = address(exchangeB).balance;
        uint256 exchangeBTokenReserveBefore = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthReserveBefore = alice.balance;
        uint256 aliceTokenAReserveBefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBReserveBefore = tokenB.balanceOf(alice);

        assertEq(exchangeAEthReserveBefore, 45000 ether);
        assertEq(exchangeATokenReserveBefore, 67500000 ether);
        assertEq(exchangeBEthReserveBefore, 3750 ether);
        assertEq(exchangeBTokenReserveBefore, 10000 ether);
        assertEq(aliceEthReserveBefore, 30 ether);
        assertEq(aliceTokenAReserveBefore, 70000 ether);
        assertEq(aliceTokenBReserveBefore, 10 ether);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), maxTokenAToSell);
        exchangeA.tokenToTokenOutputSwap(tokenBToBuy, maxTokenAToSell, deadline, address(tokenB));
        vm.stopPrank();

        uint256 exchangeAEthReserveAfter = address(exchangeA).balance;
        uint256 exchangeATokenReserveAfter = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthReserveAfter = address(exchangeB).balance;
        uint256 exchangeBTokenReserveAfter = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthReserveAfter = alice.balance;
        uint256 aliceTokenAReserveAfter = tokenA.balanceOf(alice);
        uint256 aliceTokenBReserveAfter = tokenB.balanceOf(alice);

        assertEq(exchangeAEthReserveAfter, exchangeAEthReserveBefore - ethForTransaction);
        assertEq(exchangeATokenReserveAfter, exchangeATokenReserveBefore + actualTokenASold);
        assertEq(exchangeBEthReserveAfter, exchangeBEthReserveBefore + ethForTransaction);
        assertEq(exchangeBTokenReserveAfter, exchangeBTokenReserveBefore - tokenBToBuy);
        assertEq(aliceEthReserveAfter, aliceEthReserveBefore);
        assertEq(aliceTokenAReserveAfter, aliceTokenAReserveBefore - actualTokenASold);
        assertEq(aliceTokenBReserveAfter, aliceTokenBReserveBefore + tokenBToBuy);
    }

    ////////////////////////////////////////
    //tokenToTokenOutputTransfer          //
    ////////////////////////////////////////
    function test__tokenToTokenOutputTransferExecutedSuccessfully()
        public
        fundExchangeA(45000 ether, 67500000 ether)
        fundExchangeB(3750 ether, 10000 ether)
        fundAlice(30 ether, 70000 ether, 10 ether)
    {
        uint256 tokenBToBuy = 3 ether;
        uint256 maxTokenAToSell = 13000 ether;
        uint256 deadline = block.timestamp;

        uint256 ethForTransaction = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 actualTokenASold = exchangeA.getTokenToEthOutputPrice(ethForTransaction);

        uint256 exchangeAEthReserveBefore = address(exchangeA).balance;
        uint256 exchangeATokenReserveBefore = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthReserveBefore = address(exchangeB).balance;
        uint256 exchangeBTokenReserveBefore = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthReserveBefore = alice.balance;
        uint256 aliceTokenAReserveBefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBReserveBefore = tokenB.balanceOf(alice);
        uint256 bobEthReserveBefore = bob.balance;
        uint256 bobTokenAReserveBefore = tokenA.balanceOf(bob);
        uint256 bobTokenBReserveBefore = tokenB.balanceOf(bob);

        assertEq(exchangeAEthReserveBefore, 45000 ether);
        assertEq(exchangeATokenReserveBefore, 67500000 ether);
        assertEq(exchangeBEthReserveBefore, 3750 ether);
        assertEq(exchangeBTokenReserveBefore, 10000 ether);
        assertEq(aliceEthReserveBefore, 30 ether);
        assertEq(aliceTokenAReserveBefore, 70000 ether);
        assertEq(aliceTokenBReserveBefore, 10 ether);
        assertEq(bobEthReserveBefore, 0);
        assertEq(bobTokenAReserveBefore, 0);
        assertEq(bobTokenBReserveBefore, 0);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), maxTokenAToSell);
        exchangeA.tokenToTokenOutputTransfer(tokenBToBuy, maxTokenAToSell, deadline, bob, address(tokenB));
        vm.stopPrank();

        uint256 exchangeAEthReserveAfter = address(exchangeA).balance;
        uint256 exchangeATokenReserveAfter = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthReserveAfter = address(exchangeB).balance;
        uint256 exchangeBTokenReserveAfter = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthReserveAfter = alice.balance;
        uint256 aliceTokenAReserveAfter = tokenA.balanceOf(alice);
        uint256 aliceTokenBReserveAfter = tokenB.balanceOf(alice);
        uint256 bobEthReserveAfter = bob.balance;
        uint256 bobTokenAReserveAfter = tokenA.balanceOf(bob);
        uint256 bobTokenBReserveAfter = tokenB.balanceOf(bob);

        assertEq(exchangeAEthReserveAfter, exchangeAEthReserveBefore - ethForTransaction);
        assertEq(exchangeATokenReserveAfter, exchangeATokenReserveBefore + actualTokenASold);
        assertEq(exchangeBEthReserveAfter, exchangeBEthReserveBefore + ethForTransaction);
        assertEq(exchangeBTokenReserveAfter, exchangeBTokenReserveBefore - tokenBToBuy);
        assertEq(aliceEthReserveAfter, aliceEthReserveBefore);
        assertEq(aliceTokenAReserveAfter, aliceTokenAReserveBefore - actualTokenASold);
        assertEq(aliceTokenBReserveAfter, aliceTokenBReserveBefore);
        assertEq(bobEthReserveAfter, bobEthReserveBefore);
        assertEq(bobTokenAReserveAfter, bobTokenAReserveBefore);
        assertEq(bobTokenBReserveAfter, bobTokenBReserveBefore + tokenBToBuy);
    }

    ////////////////////////////////////////
    //tokenToExchangeInputSwap            //
    ////////////////////////////////////////
    function test__tokenToExchangeInputSwapExecutedSuccessfully()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(120 ether, 240 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        uint256 exchangeAEthReserveBefore = address(exchangeA).balance;
        uint256 exchangeBEthReserveBefore = address(exchangeB).balance;
        uint256 aliceEthReserveBefore = address(alice).balance;
        uint256 exchangeATokenReserveBefore = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBTokenReserveBefore = tokenB.balanceOf(address(exchangeB));
        uint256 aliceTokenAReserveBefore = tokenA.balanceOf(address(alice));
        uint256 aliceTokenBReserveBefore = tokenB.balanceOf(address(alice));

        assertEq(exchangeAEthReserveBefore, 100 ether);
        assertEq(exchangeBEthReserveBefore, 120 ether);
        assertEq(aliceEthReserveBefore, 20 ether);
        assertEq(exchangeATokenReserveBefore, 200000 ether);
        assertEq(exchangeBTokenReserveBefore, 240 ether);
        assertEq(aliceTokenAReserveBefore, 50000 ether);
        assertEq(aliceTokenBReserveBefore, 50 ether);

        uint256 tokenAToSell = 3000 ether;
        uint256 minEthToBuy = 1 ether;
        uint256 minTokenBToBuy = 1 ether;
        uint256 deadline = block.timestamp;

        uint256 expectedEthBought =
            exchangeA.getInputPriceExposed(tokenAToSell, exchangeATokenReserveBefore, exchangeAEthReserveBefore);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenAToSell);
        uint256 tokenBought =
            exchangeA.tokenToExchangeInputSwap(tokenAToSell, minEthToBuy, minTokenBToBuy, deadline, address(exchangeB));
        vm.stopPrank();

        uint256 exchangeAEthReserveAfter = address(exchangeA).balance;
        uint256 exchangeBEthReserveAfter = address(exchangeB).balance;
        uint256 aliceEthReserveAfter = address(alice).balance;
        uint256 exchangeATokenReserveAfter = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBTokenReserveAfter = tokenB.balanceOf(address(exchangeB));
        uint256 aliceTokenAReserveAfter = tokenA.balanceOf(address(alice));
        uint256 aliceTokenBReserveAfter = tokenB.balanceOf(address(alice));

        assertEq(exchangeAEthReserveAfter, exchangeAEthReserveBefore - expectedEthBought);
        assertEq(exchangeBEthReserveAfter, exchangeBEthReserveBefore + expectedEthBought);
        assertEq(aliceEthReserveAfter, aliceEthReserveBefore);
        assertEq(exchangeATokenReserveAfter, exchangeATokenReserveBefore + tokenAToSell);
        assertEq(exchangeBTokenReserveAfter, exchangeBTokenReserveBefore - tokenBought);
        assertEq(aliceTokenAReserveAfter, aliceTokenAReserveBefore - tokenAToSell);
        assertEq(aliceTokenBReserveAfter, aliceTokenBReserveBefore + tokenBought);
    }

    ////////////////////////////////////////
    //tokenToExchangeInputTransfer        //
    ////////////////////////////////////////
    function test__tokenToExchangeInputTransferExecutedSuccessfully()
        public
        fundExchangeA(150 ether, 300000 ether)
        fundExchangeB(100 ether, 200 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        uint256 exchangeAEthReserveBefore = address(exchangeA).balance;
        uint256 exchangeBEthReserveBefore = address(exchangeB).balance;
        uint256 aliceEthReserveBefore = address(alice).balance;
        uint256 bobEthReserveBefore = address(bob).balance;
        uint256 exchangeATokenReserveBefore = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBTokenReserveBefore = tokenB.balanceOf(address(exchangeB));
        uint256 aliceTokenAReserveBefore = tokenA.balanceOf(address(alice));
        uint256 aliceTokenBReserveBefore = tokenB.balanceOf(address(alice));
        uint256 bobTokenAReserveBefore = tokenA.balanceOf(address(bob));
        uint256 bobTokenBReserveBefore = tokenB.balanceOf(address(bob));

        assertEq(exchangeAEthReserveBefore, 150 ether);
        assertEq(exchangeBEthReserveBefore, 100 ether);
        assertEq(aliceEthReserveBefore, 20 ether);
        assertEq(bobEthReserveBefore, 0);
        assertEq(exchangeATokenReserveBefore, 300000 ether);
        assertEq(exchangeBTokenReserveBefore, 200 ether);
        assertEq(aliceTokenAReserveBefore, 50000 ether);
        assertEq(aliceTokenBReserveBefore, 50 ether);
        assertEq(bobTokenAReserveBefore, 0);
        assertEq(bobTokenBReserveBefore, 0);

        uint256 tokenAToSell = 3000 ether;
        uint256 minEthToBuy = 1 ether;
        uint256 minTokenBToBuy = 1 ether;
        uint256 deadline = block.timestamp;

        uint256 expectedEthBought =
            exchangeA.getInputPriceExposed(tokenAToSell, exchangeATokenReserveBefore, exchangeAEthReserveBefore);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), tokenAToSell);
        uint256 tokenBought = exchangeA.tokenToExchangeInputTransfer(
            tokenAToSell, minEthToBuy, minTokenBToBuy, deadline, bob, address(exchangeB)
        );
        vm.stopPrank();

        uint256 exchangeAEthReserveAfter = address(exchangeA).balance;
        uint256 exchangeBEthReserveAfter = address(exchangeB).balance;
        uint256 aliceEthReserveAfter = address(alice).balance;
        uint256 bobEthReserveAfter = address(bob).balance;
        uint256 exchangeATokenReserveAfter = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBTokenReserveAfter = tokenB.balanceOf(address(exchangeB));
        uint256 aliceTokenAReserveAfter = tokenA.balanceOf(address(alice));
        uint256 aliceTokenBReserveAfter = tokenB.balanceOf(address(alice));
        uint256 bobTokenAReserveAfter = tokenA.balanceOf(address(bob));
        uint256 bobTokenBReserveAfter = tokenB.balanceOf(address(bob));

        assertEq(exchangeAEthReserveAfter, exchangeAEthReserveBefore - expectedEthBought);
        assertEq(exchangeBEthReserveAfter, exchangeBEthReserveBefore + expectedEthBought);
        assertEq(aliceEthReserveAfter, aliceEthReserveBefore);
        assertEq(bobEthReserveAfter, bobEthReserveBefore);
        assertEq(exchangeATokenReserveAfter, exchangeATokenReserveBefore + tokenAToSell);
        assertEq(exchangeBTokenReserveAfter, exchangeBTokenReserveBefore - tokenBought);
        assertEq(aliceTokenAReserveAfter, aliceTokenAReserveBefore - tokenAToSell);
        assertEq(aliceTokenBReserveAfter, aliceTokenBReserveBefore);
        assertEq(bobTokenAReserveAfter, bobTokenAReserveBefore);
        assertEq(bobTokenBReserveAfter, bobTokenBReserveBefore + tokenBought);
    }

    ////////////////////////////////////////
    //tokenToExchangeOutputSwap           //
    ////////////////////////////////////////
    function test__tokenToExchangeOutputSwapExecutedSuccessfully()
        public
        fundExchangeA(45000 ether, 67500000 ether)
        fundExchangeB(3750 ether, 10000 ether)
        fundAlice(30 ether, 70000 ether, 10 ether)
    {
        uint256 tokenBToBuy = 3 ether;
        uint256 maxTokenAToSell = 13000 ether;
        uint256 deadline = block.timestamp;

        uint256 ethForTransaction = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 actualTokenASold = exchangeA.getTokenToEthOutputPrice(ethForTransaction);

        uint256 exchangeAEthReserveBefore = address(exchangeA).balance;
        uint256 exchangeATokenReserveBefore = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthReserveBefore = address(exchangeB).balance;
        uint256 exchangeBTokenReserveBefore = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthReserveBefore = alice.balance;
        uint256 aliceTokenAReserveBefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBReserveBefore = tokenB.balanceOf(alice);

        assertEq(exchangeAEthReserveBefore, 45000 ether);
        assertEq(exchangeATokenReserveBefore, 67500000 ether);
        assertEq(exchangeBEthReserveBefore, 3750 ether);
        assertEq(exchangeBTokenReserveBefore, 10000 ether);
        assertEq(aliceEthReserveBefore, 30 ether);
        assertEq(aliceTokenAReserveBefore, 70000 ether);
        assertEq(aliceTokenBReserveBefore, 10 ether);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), maxTokenAToSell);
        exchangeA.tokenToExchangeOutputSwap(tokenBToBuy, maxTokenAToSell, deadline, address(exchangeB));
        vm.stopPrank();

        uint256 exchangeAEthReserveAfter = address(exchangeA).balance;
        uint256 exchangeATokenReserveAfter = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthReserveAfter = address(exchangeB).balance;
        uint256 exchangeBTokenReserveAfter = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthReserveAfter = alice.balance;
        uint256 aliceTokenAReserveAfter = tokenA.balanceOf(alice);
        uint256 aliceTokenBReserveAfter = tokenB.balanceOf(alice);

        assertEq(exchangeAEthReserveAfter, exchangeAEthReserveBefore - ethForTransaction);
        assertEq(exchangeATokenReserveAfter, exchangeATokenReserveBefore + actualTokenASold);
        assertEq(exchangeBEthReserveAfter, exchangeBEthReserveBefore + ethForTransaction);
        assertEq(exchangeBTokenReserveAfter, exchangeBTokenReserveBefore - tokenBToBuy);
        assertEq(aliceEthReserveAfter, aliceEthReserveBefore);
        assertEq(aliceTokenAReserveAfter, aliceTokenAReserveBefore - actualTokenASold);
        assertEq(aliceTokenBReserveAfter, aliceTokenBReserveBefore + tokenBToBuy);
    }

    ////////////////////////////////////////
    //tokenToExchangeOutputTransfer       //
    ////////////////////////////////////////
    function test__tokenToExchangeOutputTransferExecutedSuccessfully()
        public
        fundExchangeA(45000 ether, 67500000 ether)
        fundExchangeB(3750 ether, 10000 ether)
        fundAlice(30 ether, 70000 ether, 10 ether)
    {
        uint256 tokenBToBuy = 3 ether;
        uint256 maxTokenAToSell = 13000 ether;
        uint256 deadline = block.timestamp;

        uint256 ethForTransaction = exchangeB.getEthToTokenOutputPrice(tokenBToBuy);
        uint256 actualTokenASold = exchangeA.getTokenToEthOutputPrice(ethForTransaction);

        uint256 exchangeAEthReserveBefore = address(exchangeA).balance;
        uint256 exchangeATokenReserveBefore = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthReserveBefore = address(exchangeB).balance;
        uint256 exchangeBTokenReserveBefore = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthReserveBefore = alice.balance;
        uint256 aliceTokenAReserveBefore = tokenA.balanceOf(alice);
        uint256 aliceTokenBReserveBefore = tokenB.balanceOf(alice);
        uint256 bobEthReserveBefore = bob.balance;
        uint256 bobTokenAReserveBefore = tokenA.balanceOf(bob);
        uint256 bobTokenBReserveBefore = tokenB.balanceOf(bob);

        assertEq(exchangeAEthReserveBefore, 45000 ether);
        assertEq(exchangeATokenReserveBefore, 67500000 ether);
        assertEq(exchangeBEthReserveBefore, 3750 ether);
        assertEq(exchangeBTokenReserveBefore, 10000 ether);
        assertEq(aliceEthReserveBefore, 30 ether);
        assertEq(aliceTokenAReserveBefore, 70000 ether);
        assertEq(aliceTokenBReserveBefore, 10 ether);
        assertEq(bobEthReserveBefore, 0);
        assertEq(bobTokenAReserveBefore, 0);
        assertEq(bobTokenBReserveBefore, 0);

        vm.startPrank(alice);
        tokenA.approve(address(exchangeA), maxTokenAToSell);
        exchangeA.tokenToExchangeOutputTransfer(tokenBToBuy, maxTokenAToSell, deadline, bob, address(exchangeB));
        vm.stopPrank();

        uint256 exchangeAEthReserveAfter = address(exchangeA).balance;
        uint256 exchangeATokenReserveAfter = tokenA.balanceOf(address(exchangeA));
        uint256 exchangeBEthReserveAfter = address(exchangeB).balance;
        uint256 exchangeBTokenReserveAfter = tokenB.balanceOf(address(exchangeB));
        uint256 aliceEthReserveAfter = alice.balance;
        uint256 aliceTokenAReserveAfter = tokenA.balanceOf(alice);
        uint256 aliceTokenBReserveAfter = tokenB.balanceOf(alice);
        uint256 bobEthReserveAfter = bob.balance;
        uint256 bobTokenAReserveAfter = tokenA.balanceOf(bob);
        uint256 bobTokenBReserveAfter = tokenB.balanceOf(bob);

        assertEq(exchangeAEthReserveAfter, exchangeAEthReserveBefore - ethForTransaction);
        assertEq(exchangeATokenReserveAfter, exchangeATokenReserveBefore + actualTokenASold);
        assertEq(exchangeBEthReserveAfter, exchangeBEthReserveBefore + ethForTransaction);
        assertEq(exchangeBTokenReserveAfter, exchangeBTokenReserveBefore - tokenBToBuy);
        assertEq(aliceEthReserveAfter, aliceEthReserveBefore);
        assertEq(aliceTokenAReserveAfter, aliceTokenAReserveBefore - actualTokenASold);
        assertEq(aliceTokenBReserveAfter, aliceTokenBReserveBefore);
        assertEq(bobEthReserveAfter, bobEthReserveBefore);
        assertEq(bobTokenAReserveAfter, bobTokenAReserveBefore);
        assertEq(bobTokenBReserveAfter, bobTokenBReserveBefore + tokenBToBuy);
    }
}
