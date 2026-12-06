// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";
import {UniswapV1Exchange} from "../../src/UniswapV1Exchange.sol";

contract UniswapV1FactoryHarness {
    ////////////////////////////////////////
    //Error                               //
    ////////////////////////////////////////
    error UniswapV1FactoryHarness__AddressIsZero();
    error UniswapV1FactoryHarness__ExchangeIsAlreadyCreated();
    error UniswapV1FactoryHarness__LPTokenNameIsEmpty();
    error UniswapV1FactoryHarness__LPTokenSymbolIsEmpty();

    ////////////////////////////////////////
    //State Variable                      //
    ////////////////////////////////////////
    uint256 private s_tokenCount;
    mapping(address _token => address _exchange) private s_tokenToExchange;
    mapping(address _exchange => address _token) private s_exchangeToToken;
    mapping(uint256 _id => address _token) private s_idToToken;

    ////////////////////////////////////////
    //Event                               //
    ////////////////////////////////////////
    event NewExchangeCreated(address indexed exchangeAddress, address indexed token, uint256 indexed exchangeId);

    ////////////////////////////////////////
    //External & Public Functions         //
    ////////////////////////////////////////
    function createExchange(address _token, string memory _exchangeLpTokenName, string memory _exchangeLpTokenSymbol)
        external
        returns (address)
    {
        if (_token == address(0)) {
            revert UniswapV1FactoryHarness__AddressIsZero();
        }

        if (bytes(_exchangeLpTokenName).length == 0) {
            revert UniswapV1FactoryHarness__LPTokenNameIsEmpty();
        }

        if (bytes(_exchangeLpTokenSymbol).length == 0) {
            revert UniswapV1FactoryHarness__LPTokenSymbolIsEmpty();
        }

        if (s_tokenToExchange[_token] != address(0)) {
            revert UniswapV1FactoryHarness__ExchangeIsAlreadyCreated();
        }

        UniswapV1ExchangeHarness exchange = new UniswapV1ExchangeHarness(address(this), _token);
        address exchangeAddress = address(exchange);
        s_tokenToExchange[_token] = exchangeAddress;
        s_exchangeToToken[exchangeAddress] = _token;
        s_idToToken[s_tokenCount] = _token;
        s_tokenCount++;

        emit NewExchangeCreated(exchangeAddress, _token, s_tokenCount);

        return address(exchange);
    }

    /////////////////////////////////////////////
    //External & Public - View & Pure Functions//
    /////////////////////////////////////////////
    function getExchangeAddress(address _token) external view returns (address) {
        return s_tokenToExchange[_token];
    }

    function getTokenAddress(address _exchange) external view returns (address) {
        return s_exchangeToToken[_exchange];
    }

    function getExchangeCount() external view returns (uint256) {
        return s_tokenCount;
    }

    function getIdToToken(uint256 _id) external view returns (address) {
        return s_idToToken[_id];
    }
}

contract UniswapV1ExchangeHarness is UniswapV1Exchange {
    constructor(address _factory, address _token) UniswapV1Exchange(_factory, _token, "LPToken", "LP") {}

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

    function tokenToTokenInputExposed(
        uint256 _tokenToSell,
        uint256 _minEthToBuy,
        uint256 _minTokenToBuy,
        uint256 _deadline,
        address _buyer,
        address _recipient,
        address _exchangeAddr
    ) external returns (uint256) {
        return _tokenToTokenInput(
            _tokenToSell, _minEthToBuy, _minTokenToBuy, _deadline, _buyer, _recipient, _exchangeAddr
        );
    }

    function tokenToTokenOutputExposed(
        uint256 _tokenBToBuy,
        uint256 _maxTokenAToSell,
        uint256 _deadline,
        address _buyer,
        address _recipient,
        address _exchangeAddr
    ) external returns (uint256) {
        return _tokenToTokenOutput(_tokenBToBuy, _maxTokenAToSell, _deadline, _buyer, _recipient, _exchangeAddr);
    }
}
