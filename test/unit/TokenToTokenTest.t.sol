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
}
