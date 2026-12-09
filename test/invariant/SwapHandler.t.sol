// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";

contract SwapHandler is Test {
    UniswapV1Exchange public exchange;
    ERC20Mock public token;
    address[] public users = new address[](1000);
    address public lp = makeAddr("lp");

    constructor(UniswapV1Exchange _exchange, ERC20Mock _token) {
        exchange = _exchange;
        token = _token;

        // Adding initial liquidity to the exchange
        uint256 initialEthReserve = type(uint72).max;
        uint256 initialTokenReserve = initialEthReserve * 2000;

        vm.deal(lp, initialEthReserve);
        token.mint(lp, initialTokenReserve);

        vm.startPrank(lp);
        token.approve(address(exchange), initialTokenReserve);
        exchange.addLiquidity{value: initialEthReserve}(initialEthReserve, initialTokenReserve, block.timestamp);
        vm.stopPrank();

        // Generating & funding users with Eth & Token
        for (uint256 i = 0; i < users.length; i++) {
            users[i] = makeAddr(string.concat("users", vm.toString(i)));
            // 4722.366482869645213695

            uint256 ethToFund = bound(uint256(keccak256(abi.encode("users", i, "eth"))), 1 ether, type(uint72).max);
            vm.deal(users[i], ethToFund);

            uint256 tokenToFund =
                bound(uint256(keccak256(abi.encode("users", i, "token"))), 2000 ether, ethToFund * 2000);
            token.mint(users[i], tokenToFund);

            vm.prank(users[i]);
            token.approve(users[i], tokenToFund);
        }
    }

    function ethToTokenInputSwap(uint256 _usersSeed, uint256 _ethToFund) public {
        uint256 user = _usersSeed % users.length;
        address userAddress = users[user];
        uint256 deadline = block.timestamp;

        uint256 userEthBalanceBefore = userAddress.balance;
        uint256 userTokenBalanceBefore = token.balanceOf(userAddress);
        uint256 ethReserveBefore = address(exchange).balance;
        uint256 tokenReserveBefore = token.balanceOf(address(exchange));
        uint256 lpSupplyBefore = exchange.totalSupply();

        if (userEthBalanceBefore == 0) {
            return;
        }

        uint256 ethToFund = bound(_ethToFund, 1, userEthBalanceBefore);
        uint256 ethSoldWithFee = ethToFund * 997;

        uint256 minToken = (ethSoldWithFee * tokenReserveBefore) / (ethReserveBefore * 1000 + ethSoldWithFee);
        if (ethToFund > ethReserveBefore) {
            return;
        }

        vm.prank(userAddress);
        exchange.ethToTokenInputSwap{value: ethToFund}(minToken, deadline);

        uint256 userEthBalanceAfter = userAddress.balance;
        uint256 userTokenBalanceAfter = token.balanceOf(userAddress);
        uint256 ethReserveAfter = address(exchange).balance;
        uint256 tokenReserveAfter = token.balanceOf(address(exchange));
        uint256 lpSupplyAfter = exchange.totalSupply();

        assertEq(userEthBalanceBefore - ethToFund, userEthBalanceAfter);
        assertEq(userTokenBalanceBefore + minToken, userTokenBalanceAfter);
        assertEq(ethReserveBefore + ethToFund, ethReserveAfter);
        assertEq(tokenReserveBefore - minToken, tokenReserveAfter);
        assertEq(lpSupplyBefore, lpSupplyAfter);
    }

    function ethToTokenInputTransfer(uint256 _usersSenderSeed, uint256 _usersRecipientSeed, uint256 _ethToFund) public {
        uint256 userSender = _usersSenderSeed % users.length;
        address userSenderAddress = users[userSender];
        uint256 userRecipient = _usersRecipientSeed % users.length;
        address userRecipientAddress = users[userRecipient];
        uint256 deadline = block.timestamp;

        if (userSenderAddress == userRecipientAddress) {
            return;
        }

        uint256 userSenderEthBalanceBefore = userSenderAddress.balance;
        uint256 userSenderTokenBalanceBefore = token.balanceOf(userSenderAddress);
        uint256 userRecipientEthBalanceBefore = userRecipientAddress.balance;
        uint256 userRecipientTokenBalanceBefore = token.balanceOf(userRecipientAddress);
        uint256 ethReserveBefore = address(exchange).balance;
        uint256 tokenReserveBefore = token.balanceOf(address(exchange));
        uint256 lpSupplyBefore = exchange.totalSupply();

        if (userSenderEthBalanceBefore == 0) {
            return;
        }

        uint256 ethToFund = bound(_ethToFund, 1, userSenderEthBalanceBefore);
        uint256 ethSoldWithFee = ethToFund * 997;

        uint256 minToken = (ethSoldWithFee * tokenReserveBefore) / (ethReserveBefore * 1000 + ethSoldWithFee);
        if (ethSoldWithFee > ethReserveBefore) {
            return;
        }

        vm.prank(userSenderAddress);
        exchange.ethToTokenInputTransfer{value: ethToFund}(minToken, deadline, userRecipientAddress);

        uint256 userSenderEthBalanceAfter = userSenderAddress.balance;
        uint256 userSenderTokenBalanceAfter = token.balanceOf(userSenderAddress);
        uint256 userRecipientEthBalanceAfter = userRecipientAddress.balance;
        uint256 userRecipientTokenBalanceAfter = token.balanceOf(userRecipientAddress);
        uint256 ethReserveAfter = address(exchange).balance;
        uint256 tokenReserveAfter = token.balanceOf(address(exchange));
        uint256 lpSupplyAfter = exchange.totalSupply();

        assertEq(userSenderEthBalanceBefore - ethToFund, userSenderEthBalanceAfter);
        assertEq(userSenderTokenBalanceBefore, userSenderTokenBalanceAfter);
        assertEq(userRecipientEthBalanceBefore, userRecipientEthBalanceAfter);
        assertEq(userRecipientTokenBalanceBefore + minToken, userRecipientTokenBalanceAfter);
        assertEq(ethReserveBefore + ethToFund, ethReserveAfter);
        assertEq(tokenReserveBefore - minToken, tokenReserveAfter);
        assertEq(lpSupplyBefore, lpSupplyAfter);
    }

    function ethToTokenOutputSwap(uint256 _usersSeed, uint256 _tokensBought, uint256 _ethToFund) public {
        uint256 user = _usersSeed % users.length;
        address userAddress = users[user];
        uint256 deadline = block.timestamp;

        uint256 userEthBalanceBefore = userAddress.balance;
        uint256 userTokenBalanceBefore = token.balanceOf(userAddress);
        uint256 ethReserveBefore = address(exchange).balance;
        uint256 tokenReserveBefore = token.balanceOf(address(exchange));
        uint256 lpSupplyBefore = exchange.totalSupply();

        if (userEthBalanceBefore == 0 || tokenReserveBefore <= 1) {
            return;
        }

        uint256 tokensBought = bound(_tokensBought, 1, tokenReserveBefore - 1);

        uint256 numerator = ethReserveBefore * tokensBought * 1000;
        uint256 denominator = (tokenReserveBefore - tokensBought) * 997;

        uint256 ethRequired = (numerator / denominator) + 1;

        if (ethRequired > userEthBalanceBefore) {
            return;
        }

        uint256 ethToFund = bound(_ethToFund, ethRequired, userEthBalanceBefore);
        if (ethToFund > ethReserveBefore) {
            return;
        }

        vm.prank(userAddress);
        exchange.ethToTokenOutputSwap{value: ethToFund}(tokensBought, deadline);

        uint256 userEthBalanceAfter = userAddress.balance;
        uint256 userTokenBalanceAfter = token.balanceOf(userAddress);
        uint256 ethReserveAfter = address(exchange).balance;
        uint256 tokenReserveAfter = token.balanceOf(address(exchange));
        uint256 lpSupplyAfter = exchange.totalSupply();
        uint256 actualEthSpent = ethReserveAfter - ethReserveBefore;

        assertEq(userEthBalanceBefore - actualEthSpent, userEthBalanceAfter);
        assertEq(userTokenBalanceBefore + tokensBought, userTokenBalanceAfter);
        assertEq(ethReserveBefore + actualEthSpent, ethReserveAfter);
        assertEq(tokenReserveBefore - tokensBought, tokenReserveAfter);
        assertEq(lpSupplyBefore, lpSupplyAfter);
    }

    function ethToTokenOutputTransfer(
        uint256 _usersSenderSeed,
        uint256 _usersRecipientSeed,
        uint256 _tokensBought,
        uint256 _ethToFund
    ) public {
        uint256 userSender = _usersSenderSeed % users.length;
        address userSenderAddress = users[userSender];

        uint256 userRecipient = _usersRecipientSeed % users.length;
        address userRecipientAddress = users[userRecipient];

        uint256 deadline = block.timestamp;

        if (userSenderAddress == userRecipientAddress) {
            return;
        }

        uint256 userSenderEthBalanceBefore = userSenderAddress.balance;
        uint256 userSenderTokenBalanceBefore = token.balanceOf(userSenderAddress);
        uint256 userRecipientEthBalanceBefore = userRecipientAddress.balance;
        uint256 userRecipientTokenBalanceBefore = token.balanceOf(userRecipientAddress);
        uint256 ethReserveBefore = address(exchange).balance;
        uint256 tokenReserveBefore = token.balanceOf(address(exchange));
        uint256 lpSupplyBefore = exchange.totalSupply();

        if (userSenderEthBalanceBefore == 0 || tokenReserveBefore <= 1) {
            return;
        }

        uint256 tokensBought = bound(_tokensBought, 1, tokenReserveBefore - 1);

        uint256 numerator = ethReserveBefore * tokensBought * 1000;
        uint256 denominator = (tokenReserveBefore - tokensBought) * 997;

        uint256 ethRequired = (numerator / denominator) + 1;

        if (ethRequired > userSenderEthBalanceBefore) {
            return;
        }

        uint256 ethToFund = bound(_ethToFund, ethRequired, userSenderEthBalanceBefore);
        if (ethToFund > ethReserveBefore) {
            return;
        }

        vm.prank(userSenderAddress);
        exchange.ethToTokenOutputTransfer{value: ethToFund}(tokensBought, deadline, userRecipientAddress);

        uint256 userSenderEthBalanceAfter = userSenderAddress.balance;
        uint256 userSenderTokenBalanceAfter = token.balanceOf(userSenderAddress);
        uint256 userRecipientEthBalanceAfter = userRecipientAddress.balance;
        uint256 userRecipientTokenBalanceAfter = token.balanceOf(userRecipientAddress);
        uint256 ethReserveAfter = address(exchange).balance;
        uint256 tokenReserveAfter = token.balanceOf(address(exchange));
        uint256 lpSupplyAfter = exchange.totalSupply();
        uint256 actualEthSpend = ethReserveAfter - ethReserveBefore;

        assertEq(userSenderEthBalanceBefore - actualEthSpend, userSenderEthBalanceAfter);
        assertEq(userSenderTokenBalanceBefore, userSenderTokenBalanceAfter);
        assertEq(userRecipientEthBalanceBefore, userRecipientEthBalanceAfter);
        assertEq(userRecipientTokenBalanceBefore + tokensBought, userRecipientTokenBalanceAfter);
        assertEq(ethReserveBefore + actualEthSpend, ethReserveAfter);
        assertEq(tokenReserveBefore - tokensBought, tokenReserveAfter);
        assertEq(lpSupplyBefore, lpSupplyAfter);
    }

    function tokenToEthInputSwap(uint256 _usersSeed, uint256 _maxTokenToSell) public {
        uint256 user = _usersSeed % users.length;
        address userAddress = users[user];
        uint256 deadline = block.timestamp;

        uint256 userEthBalanceBefore = userAddress.balance;
        uint256 userTokenBalanceBefore = token.balanceOf(userAddress);
        uint256 ethReserveBefore = address(exchange).balance;
        uint256 tokenReserveBefore = token.balanceOf(address(exchange));
        uint256 lpSupplyBefore = exchange.totalSupply();

        if (
            userEthBalanceBefore == 0 || userTokenBalanceBefore == 0 || ethReserveBefore == 0 || tokenReserveBefore == 0
        ) {
            return;
        }

        uint256 maxTokenToSell = bound(_maxTokenToSell, 1, userTokenBalanceBefore);

        uint256 tokensSoldWithFee = maxTokenToSell * 997;

        uint256 minEth = (tokensSoldWithFee * ethReserveBefore) / (tokenReserveBefore * 1000 + tokensSoldWithFee);
        if (minEth == 0) {
            return;
        }

        if (minEth > ethReserveBefore) {
            return;
        }

        vm.startPrank(userAddress);
        token.approve(address(exchange), maxTokenToSell);
        exchange.tokenToEthInputSwap(maxTokenToSell, minEth, deadline);
        vm.stopPrank();

        uint256 userEthBalanceAfter = userAddress.balance;
        uint256 userTokenBalanceAfter = token.balanceOf(userAddress);
        uint256 ethReserveAfter = address(exchange).balance;
        uint256 tokenReserveAfter = token.balanceOf(address(exchange));
        uint256 lpSupplyAfter = exchange.totalSupply();

        assertEq(userEthBalanceBefore + minEth, userEthBalanceAfter);
        assertEq(userTokenBalanceBefore - maxTokenToSell, userTokenBalanceAfter);
        assertEq(ethReserveBefore - minEth, ethReserveAfter);
        assertEq(tokenReserveBefore + maxTokenToSell, tokenReserveAfter);
        assertEq(lpSupplyBefore, lpSupplyAfter);
    }

    function tokenToEthInputTransfer(uint256 _usersSenderSeed, uint256 _usersRecipientSeed, uint256 _maxTokenToSell)
        public
    {
        uint256 userSender = _usersSenderSeed % users.length;
        address userSenderAddress = users[userSender];

        uint256 userRecipient = _usersRecipientSeed % users.length;
        address userRecipientAddress = users[userRecipient];

        uint256 deadline = block.timestamp;

        if (userSenderAddress == userRecipientAddress) {
            return;
        }

        uint256 userSenderEthBalanceBefore = userSenderAddress.balance;
        uint256 userSenderTokenBalanceBefore = token.balanceOf(userSenderAddress);
        uint256 userRecipientEthBalanceBefore = userRecipientAddress.balance;
        uint256 userRecipientTokenBalanceBefore = token.balanceOf(userRecipientAddress);
        uint256 ethReserveBefore = address(exchange).balance;
        uint256 tokenReserveBefore = token.balanceOf(address(exchange));
        uint256 lpSupplyBefore = exchange.totalSupply();

        if (userSenderTokenBalanceBefore == 0 || ethReserveBefore == 0 || tokenReserveBefore == 0) {
            return;
        }

        uint256 maxTokenToSell = bound(_maxTokenToSell, 1, userSenderTokenBalanceBefore);

        uint256 tokensSoldWithFee = maxTokenToSell * 997;

        uint256 minEth = (tokensSoldWithFee * ethReserveBefore) / (tokenReserveBefore * 1000 + tokensSoldWithFee);

        if (minEth == 0 || minEth > ethReserveBefore) {
            return;
        }

        vm.startPrank(userSenderAddress);
        token.approve(address(exchange), maxTokenToSell);
        exchange.tokenToEthInputTransfer(maxTokenToSell, minEth, deadline, userRecipientAddress);
        vm.stopPrank();

        uint256 userSenderEthBalanceAfter = userSenderAddress.balance;
        uint256 userSenderTokenBalanceAfter = token.balanceOf(userSenderAddress);
        uint256 userRecipientEthBalanceAfter = userRecipientAddress.balance;
        uint256 userRecipientTokenBalanceAfter = token.balanceOf(userRecipientAddress);
        uint256 ethReserveAfter = address(exchange).balance;
        uint256 tokenReserveAfter = token.balanceOf(address(exchange));
        uint256 lpSupplyAfter = exchange.totalSupply();

        assertEq(userSenderEthBalanceBefore, userSenderEthBalanceAfter);
        assertEq(userSenderTokenBalanceBefore - maxTokenToSell, userSenderTokenBalanceAfter);
        assertEq(userRecipientEthBalanceBefore + minEth, userRecipientEthBalanceAfter);
        assertEq(userRecipientTokenBalanceBefore, userRecipientTokenBalanceAfter);
        assertEq(ethReserveBefore - minEth, ethReserveAfter);
        assertEq(tokenReserveBefore + maxTokenToSell, tokenReserveAfter);
        assertEq(lpSupplyBefore, lpSupplyAfter);
    }

    function tokenToEthOutputSwap(uint256 _usersSeed, uint256 _maxTokenToSell) public {
        address userAddress = users[_usersSeed % users.length];

        uint256 userEthBalanceBefore = userAddress.balance;
        uint256 userTokenBalanceBefore = token.balanceOf(userAddress);

        uint256 ethReserveBefore = address(exchange).balance;
        uint256 tokenReserveBefore = token.balanceOf(address(exchange));

        uint256 lpSupplyBefore = exchange.totalSupply();

        if (
            userEthBalanceBefore == 0 || userTokenBalanceBefore == 0 || ethReserveBefore == 0 || tokenReserveBefore == 0
        ) {
            return;
        }

        _maxTokenToSell = bound(_maxTokenToSell, 1, userTokenBalanceBefore);

        uint256 tokensSoldWithFee = _maxTokenToSell * 997;

        uint256 minEthToBuy = (tokensSoldWithFee * ethReserveBefore) / (tokenReserveBefore * 1000 + tokensSoldWithFee);

        if (minEthToBuy == 0 || minEthToBuy > ethReserveBefore) {
            return;
        }

        vm.startPrank(userAddress);

        token.approve(address(exchange), _maxTokenToSell);

        exchange.tokenToEthOutputSwap(_maxTokenToSell, minEthToBuy, block.timestamp + 1);

        vm.stopPrank();

        uint256 userEthBalanceAfter = userAddress.balance;
        uint256 userTokenBalanceAfter = token.balanceOf(userAddress);

        uint256 ethReserveAfter = address(exchange).balance;
        uint256 tokenReserveAfter = token.balanceOf(address(exchange));

        uint256 lpSupplyAfter = exchange.totalSupply();

        uint256 actualEthBought = userEthBalanceAfter - userEthBalanceBefore;
        uint256 actualTokensSold = tokenReserveAfter - tokenReserveBefore;

        assertEq(userTokenBalanceBefore - actualTokensSold, userTokenBalanceAfter);

        assertEq(userEthBalanceBefore + actualEthBought, userEthBalanceAfter);

        assertEq(ethReserveBefore - actualEthBought, ethReserveAfter);

        assertEq(tokenReserveBefore + actualTokensSold, tokenReserveAfter);

        assertEq(lpSupplyBefore, lpSupplyAfter);
    }

    function tokenToEthOutputTransfer(uint256 _usersSenderSeed, uint256 _usersRecipientSeed, uint256 _maxTokenToSell)
        public
    {
        uint256 userSender = _usersSenderSeed % users.length;
        address userSenderAddress = users[userSender];

        uint256 userRecipient = _usersRecipientSeed % users.length;
        address userRecipientAddress = users[userRecipient];

        uint256 deadline = block.timestamp + 1;

        if (userSenderAddress == userRecipientAddress) {
            return;
        }

        uint256 userSenderEthBalanceBefore = userSenderAddress.balance;
        uint256 userSenderTokenBalanceBefore = token.balanceOf(userSenderAddress);

        uint256 userRecipientEthBalanceBefore = userRecipientAddress.balance;
        uint256 userRecipientTokenBalanceBefore = token.balanceOf(userRecipientAddress);

        uint256 ethReserveBefore = address(exchange).balance;
        uint256 tokenReserveBefore = token.balanceOf(address(exchange));

        uint256 lpSupplyBefore = exchange.totalSupply();

        if (userSenderTokenBalanceBefore == 0 || ethReserveBefore == 0 || tokenReserveBefore == 0) {
            return;
        }

        uint256 maxTokenToSell = bound(_maxTokenToSell, 1, userSenderTokenBalanceBefore);

        uint256 tokensSoldWithFee = maxTokenToSell * 997;

        uint256 minEthToBuy = (tokensSoldWithFee * ethReserveBefore) / (tokenReserveBefore * 1000 + tokensSoldWithFee);

        if (minEthToBuy == 0 || minEthToBuy > ethReserveBefore) {
            return;
        }

        vm.startPrank(userSenderAddress);

        token.approve(address(exchange), maxTokenToSell);

        exchange.tokenToEthOutputTransfer(maxTokenToSell, minEthToBuy, deadline, userRecipientAddress);

        vm.stopPrank();

        uint256 userSenderEthBalanceAfter = userSenderAddress.balance;
        uint256 userSenderTokenBalanceAfter = token.balanceOf(userSenderAddress);

        uint256 userRecipientEthBalanceAfter = userRecipientAddress.balance;
        uint256 userRecipientTokenBalanceAfter = token.balanceOf(userRecipientAddress);

        uint256 ethReserveAfter = address(exchange).balance;
        uint256 tokenReserveAfter = token.balanceOf(address(exchange));

        uint256 lpSupplyAfter = exchange.totalSupply();

        uint256 actualEthBought = userRecipientEthBalanceAfter - userRecipientEthBalanceBefore;

        uint256 actualTokensSold = tokenReserveAfter - tokenReserveBefore;

        assertEq(userSenderEthBalanceBefore, userSenderEthBalanceAfter);

        assertEq(userSenderTokenBalanceBefore - actualTokensSold, userSenderTokenBalanceAfter);

        assertEq(userRecipientEthBalanceBefore + actualEthBought, userRecipientEthBalanceAfter);

        assertEq(userRecipientTokenBalanceBefore, userRecipientTokenBalanceAfter);

        assertEq(ethReserveBefore - actualEthBought, ethReserveAfter);

        assertEq(tokenReserveBefore + actualTokensSold, tokenReserveAfter);

        assertEq(lpSupplyBefore, lpSupplyAfter);
    }
}
