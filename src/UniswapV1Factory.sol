// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {UniswapV1Exchange} from "./UniswapV1Exchange.sol";

contract UniswapV1Factory {
    ////////////////////////////////////////
    //Error                               //
    ////////////////////////////////////////
    error UniswapV1Factory__AddressIsZero();
    error UniswapV1Factory__ExchangeIsAlreadyCreated();
    error UniswapV1Factory__LPTokenNameIsEmpty();
    error UniswapV1Factory__LPTokenSymbolIsEmpty();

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
            revert UniswapV1Factory__AddressIsZero();
        }

        if (bytes(_exchangeLpTokenName).length == 0) {
            revert UniswapV1Factory__LPTokenNameIsEmpty();
        }

        if (bytes(_exchangeLpTokenSymbol).length == 0) {
            revert UniswapV1Factory__LPTokenSymbolIsEmpty();
        }

        if (s_tokenToExchange[_token] != address(0)) {
            revert UniswapV1Factory__ExchangeIsAlreadyCreated();
        }

        UniswapV1Exchange exchange =
            new UniswapV1Exchange(address(this), _token, _exchangeLpTokenName, _exchangeLpTokenSymbol);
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
