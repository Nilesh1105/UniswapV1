// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {UniswapV1ExchangeHarness} from "./UniswapV1ExchangeHarness.sol";

contract UniswapV1ExchangeTest is Test {
    UniswapV1Factory public factory;
    UniswapV1ExchangeHarness public exchange;
    ERC20Mock public token;
    RejectEth public rejectEth;
    uint256 public ethReserve = 10 ether;
    uint256 public tokenReserve = 100 ether;
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    function setUp() public {
        token = new ERC20Mock();
        factory = new UniswapV1Factory();
        exchange = new UniswapV1ExchangeHarness(address(factory), address(token));
    }

    modifier fundAuto(uint256 _ethReserve, uint256 _tokenReserve) {
        if (_ethReserve == 0 && _tokenReserve == 0) {
            vm.deal(address(exchange), ethReserve);
            token.mint(address(exchange), tokenReserve);
        } else if (_ethReserve != 0 && _tokenReserve != 0) {
            vm.deal(address(exchange), _ethReserve);
            token.mint(address(exchange), _tokenReserve);
            // } else if (_ethReserve = 0 && _tokenReserve != 0) {
            //     vm.deal(address(exchange), ethReserve);
            //     token.mint(address(exchange), _tokenReserve);
            // } else if (_ethReserve != 0 && _tokenReserve = 0) {
            //     vm.deal(address(exchange), _ethReserve);
            //     token.mint(address(exchange), tokenReserve);
        }
        _;
    }

    modifier fundAlice(uint256 _fundEth, uint256 _fundToken) {
        vm.deal(alice, _fundEth);
        token.mint(alice, _fundToken);
        _;
    }

    modifier fundBob(uint256 _fundEth, uint256 _fundToken) {
        vm.deal(bob, _fundEth);
        token.mint(bob, _fundToken);
        _;
    }

    // Adding liquidity to alice
    function addFirstLiquidity(
        uint256 _ethAmount,
        uint256 _tokenAmount,
        uint256 _ethFundToAlice,
        uint256 _tokenFundToAlice
    ) public fundAlice(_ethFundToAlice, _tokenFundToAlice) returns (uint256) {
        vm.startPrank(alice);
        token.approve(address(exchange), _tokenAmount);
        uint256 aliceLpTokenAfter = exchange.addLiquidity{value: _ethAmount}(0, _tokenAmount, block.timestamp);
        vm.stopPrank();

        return aliceLpTokenAfter;
    }

    // Adding liquidity to bob
    function addSecondLiquidity(
        uint256 _ethAmount,
        uint256 _maxTokenAmount,
        uint256 _ethFundToBob,
        uint256 _tokenFundToBob
    ) public fundBob(_ethFundToBob, _tokenFundToBob) returns (uint256) {
        vm.startPrank(bob);
        token.approve(address(exchange), _maxTokenAmount);
        uint256 bobLpTokenAfter = exchange.addLiquidity{value: _ethAmount}(5 ether, _maxTokenAmount, block.timestamp);
        vm.stopPrank();

        return bobLpTokenAfter;
    }

    ////////////////////////////////////////
    //Constructor Test                    //
    ////////////////////////////////////////
    function test__correctTokenAddressSet() public view {
        assertEq(address(token), exchange.getTokenAddress());
    }

    function test__correctNameSetOfTheLPToken() public view {
        assertEq(exchange.name(), "LPToken");
    }

    function test__correctNameSetOfTheLPSymbol() public view {
        assertEq(exchange.symbol(), "LP");
    }

    function test__constructorRevertsIfTokenAddressIsZero() public {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__TokenAddressIsZero.selector);
        new UniswapV1ExchangeHarness(address(1), address(0));
    }

    function test__constructorRevertsIfLPTokenNameIsEmpty() public {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__LPTokenNameIsEmpty.selector);
        new UniswapV1Exchange(address(2), address(1), "", "LP");
    }

    function test__constructorRevertsIfLPTokenSymbolIsEmpty() public {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__LPTokenSymbolIsEmpty.selector);
        new UniswapV1Exchange(address(2), address(1), "LPToken", "");
    }

    ////////////////////////////////////////
    //_getInputPrice                      //
    ////////////////////////////////////////
    function test__getInputPriceRevertsIfInputAmountIsZero() public {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);
        exchange.getInputPriceExposed(0, ethReserve, tokenReserve);
    }

    function test__getInputPriceRevertsIfInputReserveAmountIsZero() public {
        // vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__ReserveAmountIsZero(0, tokenReserve));
        vm.expectRevert(
            abi.encodeWithSelector(UniswapV1Exchange.UniswapV1Exchange__ReserveAmountIsZero.selector, 0, tokenReserve)
        );
        exchange.getInputPriceExposed(1, 0, tokenReserve);
    }

    function test__getInputPriceRevertsIfOutputReserveAmountIsZero() public {
        vm.expectRevert(
            abi.encodeWithSelector(UniswapV1Exchange.UniswapV1Exchange__ReserveAmountIsZero.selector, ethReserve, 0)
        );
        exchange.getInputPriceExposed(1, ethReserve, 0);
    }

    function test__getInputPriceReturnsExpectedAmount() public view {
        uint256 inputAmount = 1 ether;
        uint256 inputReserve = ethReserve;
        uint256 outputReserve = tokenReserve;

        uint256 numerator = inputAmount * 997 * outputReserve;
        uint256 denominator = (inputReserve * 1000) + (inputAmount * 997);
        uint256 expectedAmount = numerator / denominator;

        uint256 actualAmount = exchange.getInputPriceExposed(1 ether, ethReserve, tokenReserve);

        assertEq(expectedAmount, actualAmount);
    }

    ////////////////////////////////////////
    //_getOutputPrice                     //
    ////////////////////////////////////////
    function test__getOutputPriceRevertsIfOutputAmountIsZero() public {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsZero.selector);
        exchange.getOutputPriceExposed(0, ethReserve, tokenReserve);
    }

    function test__getOutputPriceRevertsIfInputReserveIsZero() public {
        vm.expectRevert(
            abi.encodeWithSelector(UniswapV1Exchange.UniswapV1Exchange__ReserveAmountIsZero.selector, 0, tokenReserve)
        );
        exchange.getOutputPriceExposed(1, 0, tokenReserve);
    }

    function test__getOutputPriceRevertsIfOutputReserveIsZero() public {
        vm.expectRevert(
            abi.encodeWithSelector(UniswapV1Exchange.UniswapV1Exchange__ReserveAmountIsZero.selector, ethReserve, 0)
        );
        exchange.getOutputPriceExposed(1, ethReserve, 0);
    }

    function test__getOutputPriceReturnsExpectedAmount() public view {
        uint256 outputAmount = 10 ether;

        uint256 numerator = (ethReserve * outputAmount) * 1000;
        uint256 denominator = (tokenReserve - outputAmount) * 997;

        uint256 expectedInputAmount = (numerator / denominator) + 1;

        assertEq(expectedInputAmount, exchange.getOutputPriceExposed(outputAmount, ethReserve, tokenReserve));
    }
}

contract RejectEth {
    error RejectEth__ETHRejected();

    receive() external payable {
        revert RejectEth__ETHRejected();
    }
}
