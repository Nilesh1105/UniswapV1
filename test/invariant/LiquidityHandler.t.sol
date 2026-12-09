// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";

contract LiquidityHandler is Test {
    ERC20Mock public tokenA;
    UniswapV1Exchange public exchangeA;
    address[] public lps = new address[](10);

    constructor(ERC20Mock _tokenA, UniswapV1Exchange _exchangeA) {
        tokenA = _tokenA;
        exchangeA = _exchangeA;

        for (uint256 i = 0; i < lps.length; i++) {
            lps[i] = makeAddr(string.concat("lps", vm.toString(i)));

            // Funding ETH to lp
            uint256 randomNumForEth = uint256(keccak256(abi.encode(i, "Eth")));
            uint256 ethAmountToFund = bound(randomNumForEth, 10 ether, type(uint112).max);
            vm.deal(lps[i], ethAmountToFund);

            // Funding Token to lp
            uint256 randomNumForToken = uint256(keccak256(abi.encode(i, "TokenA")));
            uint256 tokenAmountToFund = bound(randomNumForToken, 20000 ether, type(uint112).max);
            tokenA.mint(lps[i], tokenAmountToFund);

            vm.prank(lps[i]);
            tokenA.approve(address(exchangeA), tokenAmountToFund);
        }

        vm.prank(lps[0]);
        console.log("lps[0].balance", lps[0].balance);
        exchangeA.addLiquidity{value: 1 ether}(1 ether, 2000 ether, block.timestamp);
    }

    function addLiquidity(uint256 _lpSeed, uint256 _ethToFund) public {
        uint256 lp = _lpSeed % lps.length;
        address lpAddress = lps[lp];

        uint256 ethAmountToAddLiquidity = bound(_ethToFund, 1e9, type(uint80).max);

        uint256 totalLPTASupply = exchangeA.totalSupply();
        uint256 totalEthReserve = address(exchangeA).balance;
        uint256 totalTokenAReserve = tokenA.balanceOf(address(exchangeA));

        uint256 lpBalanceBefore = exchangeA.balanceOf(lpAddress);
        uint256 lpSupplyBefore = exchangeA.totalSupply();

        if (totalEthReserve == 0 || totalTokenAReserve == 0 || totalLPTASupply == 0) {
            return;
        }

        uint256 minLiquidity = (ethAmountToAddLiquidity * totalLPTASupply) / totalEthReserve;

        uint256 maxTokens = ((ethAmountToAddLiquidity * totalTokenAReserve) / totalEthReserve) + 1;

        vm.prank(lpAddress);
        exchangeA.addLiquidity{value: ethAmountToAddLiquidity}(minLiquidity, maxTokens, block.timestamp);

        uint256 lpBalanceAfter = exchangeA.balanceOf(lpAddress);
        uint256 lpSupplyAfter = exchangeA.totalSupply();

        assertEq(lpBalanceAfter - lpBalanceBefore, lpSupplyAfter - lpSupplyBefore);
    }

    function withdrawLiquidity(uint256 _lpSeed, uint256 _lpTokenToWithdraw) public {
        uint256 lp = _lpSeed % lps.length;
        address lpAddress = lps[lp];
        uint256 deadline = block.timestamp;

        uint256 lpAddressLPBalance = exchangeA.balanceOf(lpAddress);
        if (lpAddressLPBalance == 0) {
            return;
        }

        uint256 lpBalanceBefore = exchangeA.balanceOf(lpAddress);
        uint256 lpSupplyBefore = exchangeA.totalSupply();

        uint256 lpTokenToWithdraw = bound(_lpTokenToWithdraw, 1, lpAddressLPBalance);
        uint256 totalLPTASupply = exchangeA.totalSupply();
        uint256 totalEthReserve = address(exchangeA).balance;
        uint256 totalTokenAReserve = tokenA.balanceOf(address(exchangeA));
        uint256 minEth = (lpTokenToWithdraw * totalEthReserve) / totalLPTASupply;
        uint256 minTokenA = (lpTokenToWithdraw * totalTokenAReserve) / totalLPTASupply;

        vm.prank(lpAddress);
        exchangeA.withdrawLiquidity(lpTokenToWithdraw, minEth, minTokenA, deadline);
        // withdrawLiquidity(uint256 _lpTokensToWithdraw, uint256 _minEth, uint256 _minTokens, uint256 _deadline)

        uint256 lpBalanceAfter = exchangeA.balanceOf(lpAddress);
        uint256 lpSupplyAfter = exchangeA.totalSupply();

        assertEq(lpBalanceBefore - lpBalanceAfter, lpSupplyBefore - lpSupplyAfter);
    }
}
