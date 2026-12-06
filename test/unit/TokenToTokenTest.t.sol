// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Factory.sol";
import {UniswapV1ExchangeHarness, UniswapV1FactoryHarness} from "./UniswapV1ExchangeHarness.sol";
import {UniswapV1ExchangeTest} from "./UniswapV1ExchangeTest.t.sol";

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
    function test__tokenToTokenOutputReturnsCorrectAmount()
        public
        fundExchangeA(100 ether, 200000 ether)
        fundExchangeB(150 ether, 300 ether)
        fundAlice(20 ether, 50000 ether, 50 ether)
    {
        vm.startPrank(alice);
        vm.stopPrank();
    }
    // function _tokenToTokenOutput(
    //     uint256 _tokenBToBuy,
    //     // uint256 _maxEthForTransaction, //I don't think we really need this in parameters, if both token amounts match then why use this?
    //     uint256 _maxTokenAToSell,
    //     uint256 _deadline,
    //     address _buyer,
    //     address _recipient,
    //     address _exchangeAddr
    // )
}
