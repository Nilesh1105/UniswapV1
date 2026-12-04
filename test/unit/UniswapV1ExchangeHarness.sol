// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";

contract UniswapV1ExchangeHarness is UniswapV1Exchange {
    constructor(address _token) UniswapV1Exchange(_token, "LPToken", "LP") {}

    function getInputPriceExposed(uint256 _inputAmount, uint256 _inputReserve, uint256 _outputReserve)
        public
        pure
        returns (uint256)
    {
        return _getInputPrice(_inputAmount, _inputReserve, _outputReserve);
    }

    function getOutputPriceExposed(uint256 _outputAmount, uint256 _inputReserve, uint256 _outputReserve)
        public
        pure
        returns (uint256)
    {
        return _getOutputPrice(_outputAmount, _inputReserve, _outputReserve);
    }

    function ethToTokenInputExposed(
        uint256 _ethSold,
        uint256 _minTokens,
        uint256 _deadline,
        address _sender,
        address _recipient
    ) external returns (uint256) {
        return _ethToTokenInput(_ethSold, _minTokens, _deadline, _sender, _recipient);
    }

    function ethToTokenOutputExposed(
        uint256 _maxEth,
        uint256 _tokensBought,
        uint256 _deadline,
        address _sender,
        address _recipient
    ) external payable returns (uint256) {
        return _ethToTokenOutput(_maxEth, _tokensBought, _deadline, _sender, _recipient);
    }

    function tokenToEthInputExposed(
        uint256 _maxTokenToSell,
        uint256 _minEthToBuy,
        uint256 _deadline,
        address _buyer,
        address _recipient
    ) external returns (uint256) {
        return _tokenToEthInput(_maxTokenToSell, _minEthToBuy, _deadline, _buyer, _recipient);
    }

    function tokenToEthOutputExposed(
        uint256 _maxTokenToSell,
        uint256 _minEthToBuy,
        uint256 _deadline,
        address _buyer,
        address _recipient
    ) external returns (uint256) {
        return _tokenToEthOutput(_maxTokenToSell, _minEthToBuy, _deadline, _buyer, _recipient);
    }
}
