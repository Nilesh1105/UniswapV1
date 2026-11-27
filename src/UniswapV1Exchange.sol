// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {ERC20, IERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract UniswapV1Exchange {
    ////////////////////////////////////////
    //Errors                              //
    ////////////////////////////////////////
    error UniswapV1Exchange__TokenAddressIsZero();
    error UniswapV1Exchange__AmountIsNotZero();
    error UniswapV1Exchange__ReserveAmountIsZero(uint256 inputReserve, uint256 outputReserve);
    error UniswapV1Exchange__InsufficientTokensBought(uint256 tokensBought, uint256 minTokens);
    error UniswapV1Exchange__DeadlineIsPassed(uint256 _deadline, uint256 blockTimestamp);
    error UniswapV1Exchange__SenderAddressShouldNotZero(address _sender);
    error UniswapV1Exchange__RecipientAddressShouldNotZero(address _recipient);
    error UniswapV1Exchange__TokenTransferFailed(uint256 tokensBought);

    ////////////////////////////////////////
    //Events                              //
    ////////////////////////////////////////
    event TokenPurchase(address indexed sender, address indexed recipient, uint256 ethSold, uint256 tokensBought);

    ////////////////////////////////////////
    //State Variables                     //
    ////////////////////////////////////////
    IERC20 private immutable i_token;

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

    modifier checkSenderAddress(address _sender) {
        if (_sender == address(0)) {
            revert UniswapV1Exchange__SenderAddressShouldNotZero(_sender);
        }
        _;
    }

    modifier checkRecipientAddress(address _recipient) {
        if (_recipient == address(0)) {
            revert UniswapV1Exchange__RecipientAddressShouldNotZero(_recipient);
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

    //*************************************Input Functions*************************************//
    function _getInputPrice(uint256 _inputAmount, uint256 _inputReserve, uint256 _outputReserve)
        private
        pure
        checkAmountIsNotZero(_inputAmount)
        checkReserveAmountIsNotZero(_inputReserve, _outputReserve)
        returns (uint256)
    {
        uint256 numerator =
            (_inputAmount * 997) * _outputReserve;
        uint256 denominator = (_inputReserve * 1000) + (_inputAmount * 997);
        return numerator / denominator;
    }

    function _ethToTokenInput(
        uint256 _ethSold,
        uint256 _minTokens,
        uint256 _deadline,
        address _sender,
        address _recipient
    )
        private
        checkDeadlineIsNotPassed(_deadline)
        checkSenderAddress(_sender)
        checkRecipientAddress(_recipient)
        returns (uint256)
    {
        uint256 ethReserve = address(this).balance - _ethSold;
        uint256 tokensReserve = i_token.balanceOf(address(this));
        uint256 tokensBought = _getInputPrice(_ethSold, ethReserve, tokensReserve);

        if (tokensBought < _minTokens) {
            revert UniswapV1Exchange__InsufficientTokensBought(tokensBought, _minTokens);
        }

        // q - How to handle weird ERC20s?
        bool success = i_token.transfer(_recipient, tokensBought);
        if (!success) {
            revert UniswapV1Exchange__TokenTransferFailed(tokensBought);
        }

        emit TokenPurchase(_sender, _recipient, _ethSold, tokensBought);

        return tokensBought;
    }

    function ethToTokenInputSwap(uint256 _minTokens, uint256 _deadline) external payable returns (uint256) {
        return _ethToTokenInput(msg.value, _minTokens, _deadline, msg.sender, msg.sender);
    }

    function ethToTokenInputTransfer(uint256 _minTokens, uint256 _deadline, address _transferTo)
        external
        payable
        returns (uint256)
    {
        return _ethToTokenInput(msg.value, _minTokens, _deadline, msg.sender, _transferTo);
    }
}
