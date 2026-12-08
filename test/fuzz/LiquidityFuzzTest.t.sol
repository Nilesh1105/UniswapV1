// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {UniswapV1ExchangeTest} from "../unit/UniswapV1ExchangeTest.t.sol";

contract LiquidityFuzzTest is UniswapV1ExchangeTest {
    //************************************************First Liquidity Provider************************************************//

    function testFuzz__firstLiquidityProviderAddsLiquiditySuccessfully(
        uint256 _aliceEthBalance,
        uint256 _aliceTokenBalance,
        uint256 _ethToTransfer,
        uint256 _tokenToTransfer
    ) public {
        _aliceEthBalance = bound(_aliceEthBalance, 1e9, type(uint112).max);
        _aliceTokenBalance = bound(_aliceTokenBalance, 1, type(uint112).max);

        uint256 ethTransfer = bound(_ethToTransfer, 1e9, _aliceEthBalance);
        uint256 tokenTransfer = bound(_tokenToTransfer, 1, _aliceTokenBalance);

        vm.deal(alice, _aliceEthBalance);
        token.mint(alice, _aliceTokenBalance);

        uint256 aliceEthBefore = alice.balance;
        uint256 aliceTokenBefore = token.balanceOf(alice);

        vm.startPrank(alice);
        token.approve(address(exchange), tokenTransfer);

        uint256 returnedLpTokens = exchange.addLiquidity{value: ethTransfer}(0, tokenTransfer, block.timestamp);
        vm.stopPrank();

        assertEq(alice.balance, aliceEthBefore - ethTransfer);
        assertEq(token.balanceOf(alice), aliceTokenBefore - tokenTransfer);

        assertEq(address(exchange).balance, ethTransfer);
        assertEq(token.balanceOf(address(exchange)), tokenTransfer);

        assertEq(exchange.balanceOf(alice), ethTransfer);
        assertEq(exchange.totalSupply(), ethTransfer);
        assertEq(returnedLpTokens, ethTransfer);
    }

    //************************************************Subsequent Liquidity Provider************************************************//

    function testFuzz__subsequentLiquidityProviderAddsLiquiditySuccessfully(
        uint256 _aliceEthLiquidity,
        uint256 _aliceTokenLiquidity,
        uint256 _bobEthBalance,
        uint256 _bobTokenBalance,
        uint256 _bobEthToTransfer
    ) public {
        _aliceEthLiquidity = bound(_aliceEthLiquidity, 1e9, type(uint112).max);
        _aliceTokenLiquidity = bound(_aliceTokenLiquidity, 1, type(uint112).max - 1);

        uint256 bobEthTransfer = bound(_bobEthToTransfer, 1, _aliceEthLiquidity);

        _bobEthBalance = bound(_bobEthBalance, bobEthTransfer, type(uint112).max);
        _bobTokenBalance = bound(_bobTokenBalance, 1, type(uint112).max);

        // Alice adds the first liquidity.
        vm.deal(alice, _aliceEthLiquidity);
        token.mint(alice, _aliceTokenLiquidity);

        vm.startPrank(alice);
        token.approve(address(exchange), _aliceTokenLiquidity);
        exchange.addLiquidity{value: _aliceEthLiquidity}(0, _aliceTokenLiquidity, block.timestamp);
        vm.stopPrank();

        uint256 ethReserveBefore = address(exchange).balance;
        uint256 tokenReserveBefore = token.balanceOf(address(exchange));
        uint256 totalSupplyBefore = exchange.totalSupply();

        // Calculate the tokens required from Bob.
        uint256 requiredTokens = ((bobEthTransfer * tokenReserveBefore) / ethReserveBefore) + 1;

        _bobTokenBalance = bound(_bobTokenBalance, requiredTokens, type(uint112).max);

        vm.deal(bob, _bobEthBalance);
        token.mint(bob, _bobTokenBalance);

        uint256 bobEthBefore = bob.balance;
        uint256 bobTokenBefore = token.balanceOf(bob);

        vm.startPrank(bob);
        token.approve(address(exchange), requiredTokens);

        uint256 returnedLpTokens = exchange.addLiquidity{value: bobEthTransfer}(1, requiredTokens, block.timestamp);
        vm.stopPrank();

        uint256 expectedLpTokens = (totalSupplyBefore * bobEthTransfer) / ethReserveBefore;

        assertEq(bob.balance, bobEthBefore - bobEthTransfer);
        assertEq(token.balanceOf(bob), bobTokenBefore - requiredTokens);

        assertEq(address(exchange).balance, ethReserveBefore + bobEthTransfer);
        assertEq(token.balanceOf(address(exchange)), tokenReserveBefore + requiredTokens);

        assertEq(returnedLpTokens, expectedLpTokens);
        assertEq(exchange.balanceOf(bob), expectedLpTokens);
        assertEq(exchange.totalSupply(), totalSupplyBefore + expectedLpTokens);
    }

    //************************************************Withdraw Liquidity************************************************//

    function testFuzz__liquidityProviderWithdrawsPartialLiquidity(uint256 _liquidity, uint256 _lpTokensToWithdraw)
        public
    {
        // Equal ETH and token liquidity makes the expected withdrawal amounts exact.
        _liquidity = bound(_liquidity, 1e9, type(uint112).max);

        uint256 lpTokensToWithdraw = bound(_lpTokensToWithdraw, 1, _liquidity);

        vm.deal(alice, _liquidity);
        token.mint(alice, _liquidity);

        vm.startPrank(alice);
        token.approve(address(exchange), _liquidity);

        exchange.addLiquidity{value: _liquidity}(0, _liquidity, block.timestamp);

        uint256 aliceEthBefore = alice.balance;
        uint256 aliceTokenBefore = token.balanceOf(alice);

        exchange.withdrawLiquidity(lpTokensToWithdraw, 1, 1, block.timestamp);
        vm.stopPrank();

        assertEq(alice.balance, aliceEthBefore + lpTokensToWithdraw);
        assertEq(token.balanceOf(alice), aliceTokenBefore + lpTokensToWithdraw);

        assertEq(address(exchange).balance, _liquidity - lpTokensToWithdraw);
        assertEq(token.balanceOf(address(exchange)), _liquidity - lpTokensToWithdraw);

        assertEq(exchange.balanceOf(alice), _liquidity - lpTokensToWithdraw);
        assertEq(exchange.totalSupply(), _liquidity - lpTokensToWithdraw);
    }

    function testFuzz__liquidityProviderWithdrawsAllLiquidity(uint256 _liquidity) public {
        _liquidity = bound(_liquidity, 1e9, type(uint112).max);

        vm.deal(alice, _liquidity);
        token.mint(alice, _liquidity);

        vm.startPrank(alice);
        token.approve(address(exchange), _liquidity);

        exchange.addLiquidity{value: _liquidity}(0, _liquidity, block.timestamp);

        uint256 aliceEthBefore = alice.balance;
        uint256 aliceTokenBefore = token.balanceOf(alice);

        exchange.withdrawLiquidity(type(uint256).max, 1, 1, block.timestamp);
        vm.stopPrank();

        assertEq(alice.balance, aliceEthBefore + _liquidity);
        assertEq(token.balanceOf(alice), aliceTokenBefore + _liquidity);

        assertEq(exchange.balanceOf(alice), 0);
        assertEq(exchange.totalSupply(), 0);

        assertEq(address(exchange).balance, 0);
        assertEq(token.balanceOf(address(exchange)), 0);
    }

    //************************************************Multiple Liquidity Providers************************************************//

    function testFuzz__multipleLiquidityProvidersAddAndWithdrawLiquidity(
        uint256 _aliceLiquidity,
        uint256 _bobEthLiquidity
    ) public {
        _aliceLiquidity = bound(_aliceLiquidity, 1e9, type(uint112).max / 2);

        _bobEthLiquidity = bound(_bobEthLiquidity, 1, _aliceLiquidity);

        // Alice adds the first liquidity.
        vm.deal(alice, _aliceLiquidity);
        token.mint(alice, _aliceLiquidity);

        vm.startPrank(alice);
        token.approve(address(exchange), _aliceLiquidity);
        uint256 aliceLpTokens = exchange.addLiquidity{value: _aliceLiquidity}(0, _aliceLiquidity, block.timestamp);
        vm.stopPrank();

        // Bob adds liquidity at the existing pool ratio.
        uint256 bobRequiredTokens = ((_bobEthLiquidity * _aliceLiquidity) / _aliceLiquidity) + 1;

        vm.deal(bob, _bobEthLiquidity);
        token.mint(bob, bobRequiredTokens);

        vm.startPrank(bob);
        token.approve(address(exchange), bobRequiredTokens);

        uint256 bobLpTokens = exchange.addLiquidity{value: _bobEthLiquidity}(1, bobRequiredTokens, block.timestamp);
        vm.stopPrank();

        assertEq(aliceLpTokens, _aliceLiquidity);
        assertEq(bobLpTokens, _bobEthLiquidity);

        assertEq(exchange.totalSupply(), aliceLpTokens + bobLpTokens);

        // Alice withdraws all her LP tokens.
        uint256 aliceExpectedEth = (aliceLpTokens * address(exchange).balance) / exchange.totalSupply();

        uint256 aliceExpectedTokens = (aliceLpTokens * token.balanceOf(address(exchange))) / exchange.totalSupply();

        vm.prank(alice);
        exchange.withdrawLiquidity(aliceLpTokens, aliceExpectedEth, aliceExpectedTokens, block.timestamp);

        assertEq(exchange.balanceOf(alice), 0);

        // Bob withdraws his remaining LP tokens.
        uint256 bobExpectedEth = (bobLpTokens * address(exchange).balance) / exchange.totalSupply();

        uint256 bobExpectedTokens = (bobLpTokens * token.balanceOf(address(exchange))) / exchange.totalSupply();

        vm.prank(bob);
        exchange.withdrawLiquidity(bobLpTokens, bobExpectedEth, bobExpectedTokens, block.timestamp);

        assertEq(exchange.balanceOf(bob), 0);
        assertEq(exchange.totalSupply(), 0);

        assertEq(address(exchange).balance, 0);
        assertEq(token.balanceOf(address(exchange)), 0);
    }
}
