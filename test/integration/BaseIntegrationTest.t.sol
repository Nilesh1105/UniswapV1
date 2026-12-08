// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";

contract BaseIntegrationTest is Test {
    ERC20Mock public tokenA;
    ERC20Mock public tokenB;
    UniswapV1Factory public factory;
    UniswapV1Exchange public exchangeA;
    UniswapV1Exchange public exchangeB;
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");
    address public user = makeAddr("user");

    function setUp() public {
        tokenA = new ERC20Mock();
        tokenB = new ERC20Mock();
        factory = new UniswapV1Factory();
        exchangeA = UniswapV1Exchange(factory.createExchange(address(tokenA), "UNI-LP-TOKEN-A", "LPA"));
        exchangeB = UniswapV1Exchange(factory.createExchange(address(tokenB), "UNI-LP-TOKEN-B", "LPB"));
    }

    modifier fundAlice(uint256 _fundEther, uint256 _fundToken) {
        vm.deal(alice, _fundEther);
        tokenA.mint(alice, _fundToken);
        _;
    }

    modifier fundBob(uint256 _fundEther, uint256 _fundToken) {
        vm.deal(bob, _fundEther);
        tokenA.mint(bob, _fundToken);
        _;
    }

    modifier fundAliceBothTokens(uint256 _fundEther, uint256 _fundTokenA, uint256 _fundTokenB) {
        vm.deal(alice, _fundEther);
        tokenA.mint(alice, _fundTokenA);
        tokenB.mint(alice, _fundTokenB);
        _;
    }

    modifier fundBobBothTokens(uint256 _fundEther, uint256 _fundTokenA, uint256 _fundTokenB) {
        vm.deal(bob, _fundEther);
        tokenA.mint(bob, _fundTokenA);
        tokenB.mint(bob, _fundTokenB);
        _;
    }

    modifier fundUserBothTokens(uint256 _fundEther, uint256 _fundTokenA, uint256 _fundTokenB) {
        vm.deal(user, _fundEther);
        tokenA.mint(user, _fundTokenA);
        tokenB.mint(user, _fundTokenB);
        _;
    }
}
