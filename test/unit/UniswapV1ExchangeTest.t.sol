// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";
import {UniswapV1ExchangeHarness} from "./UniswapV1ExchangeHarness.sol";

contract UniswapV1ExchangeTest is Test {
    UniswapV1ExchangeHarness public exchange;
    ERC20Mock public token;
    RejectEth public rejectEth;
    uint256 public ethReserve = 10 ether;
    uint256 public tokenReserve = 100 ether;
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    function setUp() public {
        token = new ERC20Mock();
        exchange = new UniswapV1ExchangeHarness(address(token));
        vm.deal(address(exchange), ethReserve);
        token.mint(address(exchange), tokenReserve);
    }

    ////////////////////////////////////////
    //Constructor Test                    //
    ////////////////////////////////////////
    function test__correctTokenAddressSet() public view {
        assertEq(address(token), exchange.getTokenAddress());
    }

    function test__constructorRevertsIfTokenAddressIsZero() public {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__TokenAddressIsZero.selector);
        new UniswapV1ExchangeHarness(address(0));
    }

    ////////////////////////////////////////
    //_getInputPrice                      //
    ////////////////////////////////////////
    function test__getInputPriceRevertsIfInputAmountIsZero() public {
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsNotZero.selector);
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
        vm.expectRevert(UniswapV1Exchange.UniswapV1Exchange__AmountIsNotZero.selector);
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
