// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {ERC20, IERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {console} from "forge-std/Test.sol";

contract UniswapV1Exchange is ReentrancyGuard {
    ////////////////////////////////////////
    //Errors                              //
    ////////////////////////////////////////
    error UniswapV1Exchange__TokenAddressIsZero();
    error UniswapV1Exchange__AmountIsNotZero();
    error UniswapV1Exchange__ReserveAmountIsZero(uint256 inputReserve, uint256 outputReserve);
    error UniswapV1Exchange__InsufficientTokensBought(uint256 tokensBought, uint256 minTokens);
    error UniswapV1Exchange__DeadlineIsPassed(uint256 _deadline, uint256 blockTimestamp);
    error UniswapV1Exchange__SenderAddressIsZero();
    error UniswapV1Exchange__RecipientAddressShouldNotZero(address _recipient);
    error UniswapV1Exchange__TokenTransferFailed(address recipient, uint256 tokensBought);
    error UniswapV1Exchange__EthSoldLimitExceed(uint256 maxEth, uint256 actualEthSold);
    error UniswapV1Exchange__EthTransferFailed(address sender, uint256 ethAmount);
    error UniswapV1Exchange__EthSoldAmountIsMoreThanEthReserve(uint256 ethSold, uint256 ethReserve);
    error UniswapV1Exchange__MaxEthIsMoreThanEthReserve(uint256 maxEth, uint256 ethReserve);

    ////////////////////////////////////////
    //Events                              //
    ////////////////////////////////////////
    event TokenPurchase(address indexed sender, address indexed recipient, uint256 ethSold, uint256 tokensBought);

    ////////////////////////////////////////
    //State Variables                     //
    ////////////////////////////////////////
    IERC20 private immutable i_token;

    uint256 private constant FEES = 997;
    uint256 private constant FEES_PRECISION = 1000;

    ////////////////////////////////////////
    //Modifiers                           //
    ////////////////////////////////////////
    modifier checkAmountIsNotZero(uint256 _amount) {
        if (_amount == 0) {
            revert UniswapV1Exchange__AmountIsNotZero();
        }
        _;
    }

    modifier checkReserveAmountIsNotZero(uint256 _inputReserve, uint256 _outputReserve) {
        if (_inputReserve == 0 || _outputReserve == 0) {
            revert UniswapV1Exchange__ReserveAmountIsZero(_inputReserve, _outputReserve);
        }
        _;
    }

    modifier checkDeadlineIsNotPassed(uint256 _deadline) {
        if (_deadline < block.timestamp) {
            revert UniswapV1Exchange__DeadlineIsPassed(_deadline, block.timestamp);
        }
        _;
    }

    modifier checkAddressIsNotZero(address _sender) {
        if (_sender == address(0)) {
            revert UniswapV1Exchange__SenderAddressIsZero();
        }
        _;
    }

    ////////////////////////////////////////
    //Functions                           //
    ////////////////////////////////////////
    constructor(address _token) {
        if (_token == address(0)) {
            revert UniswapV1Exchange__TokenAddressIsZero();
        }

        i_token = IERC20(_token);
    }

    ////////////////////////////////////////
    //Private & Internal Functions        //
    ////////////////////////////////////////
    function _ethToTokenInput(
        uint256 _ethSold,
        uint256 _minTokens,
        uint256 _deadline,
        address _sender,
        address _recipient
    )
        internal
        checkDeadlineIsNotPassed(_deadline)
        checkAddressIsNotZero(_sender)
        checkAddressIsNotZero(_recipient)
        returns (uint256)
    {
        uint256 ethReserve = address(this).balance - _ethSold;

        if (_ethSold >= ethReserve) {
            revert UniswapV1Exchange__EthSoldAmountIsMoreThanEthReserve(_ethSold, ethReserve);
        }

        uint256 tokensReserve = i_token.balanceOf(address(this));
        uint256 tokensBought = _getInputPrice(_ethSold, ethReserve, tokensReserve);

        if (tokensBought < _minTokens) {
            revert UniswapV1Exchange__InsufficientTokensBought(tokensBought, _minTokens);
        }

        // q - How to handle weird ERC20s?
        bool success = i_token.transfer(_recipient, tokensBought);
        if (!success) {
            revert UniswapV1Exchange__TokenTransferFailed(_recipient, tokensBought);
        }

        emit TokenPurchase(_sender, _recipient, _ethSold, tokensBought);

        return tokensBought;
    }

    function _ethToTokenOutput(
        uint256 _maxEth,
        uint256 _tokensBought,
        uint256 _deadline,
        address _sender,
        address _recipient
    )
        internal
        checkAmountIsNotZero(_maxEth)
        checkDeadlineIsNotPassed(_deadline)
        checkAddressIsNotZero(_sender)
        checkAddressIsNotZero(_recipient)
        returns (uint256)
    {
        uint256 ethReserve = address(this).balance - _maxEth; //InputReserve

        if (_maxEth >= ethReserve) {
            revert UniswapV1Exchange__MaxEthIsMoreThanEthReserve(_maxEth, ethReserve);
        }

        uint256 tokensReserve = i_token.balanceOf(address(this)); //OutputReserve

        uint256 actualEthSold = _getOutputPrice(_tokensBought, ethReserve, tokensReserve);

        if (actualEthSold > _maxEth) {
            revert UniswapV1Exchange__EthSoldLimitExceed(_maxEth, actualEthSold);
        }

        uint256 ethRefund = _maxEth - actualEthSold;

        if (ethRefund > 0) {
            (bool ethTransfer,) = _sender.call{value: ethRefund}("");

            if (!ethTransfer) {
                revert UniswapV1Exchange__EthTransferFailed(_sender, ethRefund);
            }
        }

        // q - How to handle `Weird ERC20`?
        bool tokenTransfer = i_token.transfer(_recipient, _tokensBought);
        if (!tokenTransfer) {
            revert UniswapV1Exchange__TokenTransferFailed(_recipient, _tokensBought);
        }

        emit TokenPurchase(_sender, _recipient, actualEthSold, _tokensBought);

        return actualEthSold;
    }

    ////////////////////////////////////////
    //External & Public Functions         //
    ////////////////////////////////////////
    function ethToTokenInputSwap(uint256 _minTokens, uint256 _deadline)
        external
        payable
        nonReentrant
        returns (uint256)
    {
        return _ethToTokenInput(msg.value, _minTokens, _deadline, msg.sender, msg.sender);
    }

    function ethToTokenInputTransfer(uint256 _minTokens, uint256 _deadline, address _transferTo)
        public
        payable
        nonReentrant
        returns (uint256)
    {
        return _ethToTokenInput(msg.value, _minTokens, _deadline, msg.sender, _transferTo);
    }

    function ethToTokenOutputSwap(uint256 _tokensBought, uint256 _deadline)
        external
        payable
        nonReentrant
        returns (uint256)
    {
        return _ethToTokenOutput(msg.value, _tokensBought, _deadline, msg.sender, msg.sender);
    }

    function ethToTokenOutputTransfer(uint256 _tokensBought, uint256 _deadline, address _recipient)
        public
        payable
        nonReentrant
        returns (uint256)
    {
        return _ethToTokenOutput(msg.value, _tokensBought, _deadline, msg.sender, _recipient);
    }

    //////////////////////////////////////////////
    //Private & Internal - View & Pure Functions//
    //////////////////////////////////////////////
    function _getInputPrice(uint256 _inputAmount, uint256 _inputReserve, uint256 _outputReserve)
        internal
        pure
        checkAmountIsNotZero(_inputAmount)
        checkReserveAmountIsNotZero(_inputReserve, _outputReserve)
        returns (uint256)
    {
        uint256 numerator =
            (_inputAmount * FEES) * _outputReserve;
        uint256 denominator = (_inputReserve * FEES_PRECISION) + (_inputAmount * FEES);
        return numerator / denominator;
    }

    function _getOutputPrice(uint256 _outputAmount, uint256 _inputReserve, uint256 _outputReserve)
        internal
        pure
        checkAmountIsNotZero(_outputAmount)
        checkReserveAmountIsNotZero(_inputReserve, _outputReserve)
        returns (uint256)
    {
        uint256 numerator =
            (_inputReserve * _outputAmount) * FEES_PRECISION;
        uint256 denominator = (_outputReserve - _outputAmount) * FEES;

        return ((numerator / denominator) + 1);
    }

    /////////////////////////////////////////////
    //External & Public - View & Pure Functions//
    /////////////////////////////////////////////
    function getEthToTokenInputPrice(uint256 _ethSold) external view returns (uint256) {
        uint256 ethReserve = address(this).balance; // InputReserve
        uint256 tokenReserve = i_token.balanceOf(address(this)); //OutputReserve

        return _getInputPrice(_ethSold, ethReserve, tokenReserve);
    }

    function getEthToTokenOutputPrice(uint256 _tokensBought) external view returns (uint256) {
        uint256 ethReserve = address(this).balance; //InputReserve
        uint256 tokenReserve = i_token.balanceOf(address(this)); //OutputReserve

        return _getOutputPrice(_tokensBought, ethReserve, tokenReserve);
    }

    function getTokenAddress() external view returns (address) {
        return address(i_token);
    }

    function getEthReserve() external view returns (uint256) {
        return address(this).balance;
    }

    function getTokenReserve() external view returns (uint256) {
        return i_token.balanceOf(address(this));
    }
}
