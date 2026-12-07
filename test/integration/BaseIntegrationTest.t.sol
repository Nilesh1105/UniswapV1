// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";

contract BaseIntegrationTest is Test {
    ERC20Mock public tokenA;
    UniswapV1Factory public factory;
    UniswapV1Exchange public exchangeA;
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    function setUp() public {
        tokenA = new ERC20Mock();
        factory = new UniswapV1Factory();
        exchangeA = UniswapV1Exchange(factory.createExchange(address(tokenA), "UNI-LP-TOKEN-A", "LPA"));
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
}
