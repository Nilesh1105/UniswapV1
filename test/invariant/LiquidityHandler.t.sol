// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";

contract LiquidityHandler is Test {
    ERC20Mock public token;
    UniswapV1Exchange public exchange;
    address[] public lps = new address[](10);

    constructor(UniswapV1Exchange _exchange, ERC20Mock _token) {
        token = _token;
        exchange = _exchange;

        for (uint256 i = 0; i < lps.length; i++) {
            lps[i] = makeAddr(string.concat("lps", vm.toString(i)));

            // Fund ETH
            uint256 ethAmountToFund =
                bound(uint256(keccak256(abi.encode(i, block.timestamp, "ETH"))), 10 ether, type(uint112).max);
            vm.deal(lps[i], ethAmountToFund);

            // Fund TokenA
            uint256 tokenAAmountToFund =
                bound(uint256(keccak256(abi.encode(i, block.timestamp, "LPTA"))), 20000 ether, type(uint112).max);
            token.mint(lps[i], tokenAAmountToFund);

            vm.prank(lps[i]);
            token.approve(address(exchange), tokenAAmountToFund);
        }

        vm.startPrank(lps[0]);
        _exchange.addLiquidity{value: 1 ether}(0, 2000 ether, block.timestamp);
        vm.stopPrank();
    }

    function addLiquidity(uint256 _lp, uint256 _ethToFund) public {
        _lp = _lp % lps.length;
        address lp = lps[_lp];
        uint256 deadline = block.timestamp;

        if (exchange.totalSupply() == 0) {
            _ethToFund = 1 ether;
            uint256 tokenToFund = 2000 ether;
            vm.prank(lp);
            exchange.addLiquidity{value: _ethToFund}(0, tokenToFund, deadline);
        } else {
            _ethToFund = bound(_ethToFund, 1 ether, type(uint80).max);
            uint256 ethReserve = address(exchange).balance;
            uint256 tokenAReserve = token.balanceOf(address(exchange));
            uint256 tokenToFund = ((_ethToFund * tokenAReserve) / ethReserve) + 1;
            vm.prank(lp);
            exchange.addLiquidity{value: _ethToFund}(1, tokenToFund, deadline);
        }
    }
}
