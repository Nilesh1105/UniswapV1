// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {ERC20, IERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {UniswapV1Factory} from "./UniswapV1Factory.sol";
import {console} from "forge-std/Test.sol";

contract UniswapV1Exchange is ERC20, ReentrancyGuard {
    ////////////////////////////////////////
    //Errors                              //
    ////////////////////////////////////////
    error UniswapV1Exchange__TokenAddressIsZero();
    error UniswapV1Exchange__AmountIsZero();
    error UniswapV1Exchange__ReserveAmountIsZero(uint256 inputReserve, uint256 outputReserve);
    error UniswapV1Exchange__InsufficientTokensBought(uint256 tokensBought, uint256 actualTokenAmount);
    error UniswapV1Exchange__DeadlineIsPassed(uint256 _deadline, uint256 blockTimestamp);
    error UniswapV1Exchange__SenderAddressIsZero();
    error UniswapV1Exchange__RecipientAddressShouldNotZero(address _recipient);
    error UniswapV1Exchange__EthSoldLimitExceed(uint256 maxEth, uint256 actualEthSold);
    error UniswapV1Exchange__EthTransferFailed(address _from, address _to, uint256 ethAmount);
    error UniswapV1Exchange__EthSoldAmountIsMoreThanEthReserve(uint256 ethSold, uint256 ethReserve);
    error UniswapV1Exchange__MaxEthIsMoreThanEthReserve(uint256 maxEth, uint256 ethReserve);
    error UniswapV1Exchange__LPTokenNameIsEmpty();
    error UniswapV1Exchange__LPTokenSymbolIsEmpty();
    error UniswapV1Exchange__EthValueMustBeMoreThanZero();
    error UniswapV1Exchange__TokensValueMustBeMoreThanZero();
    error UniswapV1Exchange__TokenTransferFailed(address _from, address _to, uint256 tokensToTransfer);
    error UniswapV1Exchange__RequiredTokensIsLessThanAllowedTokens(uint256 actualTokensToAdd, uint256 tokensToAdd);
    error UniswapV1Exchange__InsufficientEthAmount(uint256 ethAmount);
    error UniswapV1Exchange__MinLiquidityIsZero();
    error UniswapV1Exchange__InsufficientLiquidityTokensMinted(uint256 minLiquidity, uint256 lpTokenToMint);
    error UniswapV1Exchange__LpTokensAvailableToWithdrawIsLessThanRequestedLpTokens(
        uint256 totalLpTokensAvailableToWithdraw, uint256 lpTokensRequestedToWithdraw
    );
    error UniswapV1Exchange__EthAvailableToWithdrawIsLessThanRequiredEth(
        uint256 ethAvailableToWithdraw, uint256 minEth
    );
    error UniswapV1Exchange__TokenAvailableToWithdrawIsLessThanRequiredToken(
        uint256 tokenAvailableToWithdraw, uint256 minTokens
    );
    error UniswapV1Exchange__LpTokenSupplyIsZero();
    error UniswapV1Exchange__LpTokensToWithdrawIsZero();
    error UniswapV1Exchange__InsufficientEthBought(uint256 minEthToBuy, uint256 actualEthBought);
    error UniswapV1Exchange__InsufficientEthReserve(uint256 ethReserve, uint256 minEthToBuy);
    error UniswapV1Exchange__ActualTokensSoldIsMoreThanTokenToSellLimit(
        uint256 actualTokensSold, uint256 tokenToSellLimit
    );
    error UniswapV1Exchange__FactoryAddressIsZero();
    error UniswapV1Exchange__InvalidExchangeAddress();
    error UniswapV1Exchange__ActualEthBoughtIsMoreThanMaxEthSoldLimit(uint256 actualEthBought, uint256 maxEthLimit);

    ////////////////////////////////////////
    //Events                              //
    ////////////////////////////////////////
    event TokenPurchase(address indexed sender, address indexed recipient, uint256 ethSold, uint256 tokensBought);
    event LiquidityAdded(
        address indexed sender, address to, address tokenAddress, uint256 ethAmount, uint256 tokensAmount
    );
    event EthPurchase(address indexed buyer, address indexed recipient, uint256 tokenSold, uint256 ethBought);
    event TokenToTokenPurchase(
        address indexed _buyer,
        address indexed _recipient,
        address indexed _exchange,
        uint256 _tokenASold,
        uint256 ethAmount,
        uint256 _tokenBBought
    );

    ////////////////////////////////////////
    //State Variables                     //
    ////////////////////////////////////////
    IERC20 private immutable i_token;
    UniswapV1Factory private immutable i_factory;

    uint256 private constant FEES = 997;
    uint256 private constant FEES_PRECISION = 1000;

    ////////////////////////////////////////
    //Modifiers                           //
    ////////////////////////////////////////
    modifier checkAmountIsNotZero(uint256 _amount) {
        if (_amount == 0) {
            revert UniswapV1Exchange__AmountIsZero();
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

    modifier checkExchangeIsValid(address _exchangeAddr) {
        if (
            _exchangeAddr == address(0) || i_factory.getTokenAddress(_exchangeAddr) == address(0)
                || _exchangeAddr == address(this)
        ) {
            revert UniswapV1Exchange__InvalidExchangeAddress();
        }
        _;
    }

    ////////////////////////////////////////
    //Functions                           //
    ////////////////////////////////////////
    constructor(address _factory, address _token, string memory _lpTokenName, string memory _lpTokenSymbol)
        ERC20(_lpTokenName, _lpTokenSymbol)
    {
        if (_factory == address(0)) {
            revert UniswapV1Exchange__FactoryAddressIsZero();
        }

        if (_token == address(0)) {
            revert UniswapV1Exchange__TokenAddressIsZero();
        }

        if (bytes(_lpTokenName).length == 0) {
            revert UniswapV1Exchange__LPTokenNameIsEmpty();
        }

        if (bytes(_lpTokenSymbol).length == 0) {
            revert UniswapV1Exchange__LPTokenSymbolIsEmpty();
        }

        i_factory = UniswapV1Factory(_factory);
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
            revert UniswapV1Exchange__TokenTransferFailed(address(this), _recipient, tokensBought);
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
                revert UniswapV1Exchange__EthTransferFailed(address(this), _sender, ethRefund);
            }
        }

        // q - How to handle `Weird ERC20`?
        bool tokenTransfer = i_token.transfer(_recipient, _tokensBought);
        if (!tokenTransfer) {
            revert UniswapV1Exchange__TokenTransferFailed(address(this), _recipient, _tokensBought);
        }

        emit TokenPurchase(_sender, _recipient, actualEthSold, _tokensBought);

        return actualEthSold;
    }

    function _tokenToEthInput(
        uint256 _maxTokenToSell,
        uint256 _minEthToBuy,
        uint256 _deadline,
        address _buyer,
        address _recipient
    )
        internal
        checkAmountIsNotZero(_minEthToBuy)
        checkDeadlineIsNotPassed(_deadline)
        checkAddressIsNotZero(_buyer)
        checkAddressIsNotZero(_recipient)
        returns (uint256)
    {
        uint256 tokenReserve = i_token.balanceOf(address(this)); //InputReserve
        uint256 ethReserve = address(this).balance; //OutputReserve

        if (_minEthToBuy >= ethReserve) {
            revert UniswapV1Exchange__InsufficientEthReserve(ethReserve, _minEthToBuy);
        }

        uint256 actualEthBought = _getInputPrice(_maxTokenToSell, tokenReserve, ethReserve);

        if (actualEthBought < _minEthToBuy) {
            revert UniswapV1Exchange__InsufficientEthBought(_minEthToBuy, actualEthBought);
        }

        bool tokenTransfer = i_token.transferFrom(_buyer, address(this), _maxTokenToSell);
        if (!tokenTransfer) {
            revert UniswapV1Exchange__TokenTransferFailed(_buyer, address(this), _maxTokenToSell);
        }

        (bool ethTransfer,) = _recipient.call{value: actualEthBought}("");
        if (!ethTransfer) {
            revert UniswapV1Exchange__EthTransferFailed(address(this), _recipient, actualEthBought);
        }

        emit EthPurchase(_buyer, _recipient, _maxTokenToSell, actualEthBought);

        return actualEthBought;
    }

    function _tokenToEthOutput(
        uint256 _maxTokenToSell,
        uint256 _minEthToBuy,
        uint256 _deadline,
        address _buyer,
        address _recipient
    )
        internal
        checkAmountIsNotZero(_maxTokenToSell)
        checkDeadlineIsNotPassed(_deadline)
        checkAddressIsNotZero(_buyer)
        checkAddressIsNotZero(_recipient)
        returns (uint256)
    {
        uint256 tokenReserve = i_token.balanceOf(address(this)); //InputReserve
        uint256 ethReserve = address(this).balance; //TokenReserve

        if (ethReserve <= _minEthToBuy) {
            revert UniswapV1Exchange__InsufficientEthReserve(ethReserve, _minEthToBuy);
        }

        uint256 actualTokenSold = _getOutputPrice(_minEthToBuy, tokenReserve, ethReserve);

        if (_maxTokenToSell < actualTokenSold) {
            revert UniswapV1Exchange__ActualTokensSoldIsMoreThanTokenToSellLimit(actualTokenSold, _maxTokenToSell);
        }

        (bool tokenTransfer) = i_token.transferFrom(_buyer, address(this), actualTokenSold);
        if (!tokenTransfer) {
            revert UniswapV1Exchange__TokenTransferFailed(_buyer, address(this), actualTokenSold);
        }

        (bool ethTransfer,) = _recipient.call{value: _minEthToBuy}("");
        if (!ethTransfer) {
            revert UniswapV1Exchange__EthTransferFailed(address(this), _recipient, _minEthToBuy);
        }

        emit EthPurchase(_buyer, _recipient, actualTokenSold, _minEthToBuy);

        return actualTokenSold;
    }

    function _tokenToTokenInput(
        uint256 _tokenToSell,
        uint256 _minEthToBuy,
        uint256 _minTokenToBuy,
        uint256 _deadline,
        address _buyer,
        address _recipient,
        address _exchangeAddr
    )
        internal
        checkAmountIsNotZero(_tokenToSell)
        checkAmountIsNotZero(_minEthToBuy)
        checkAmountIsNotZero(_minTokenToBuy)
        checkDeadlineIsNotPassed(_deadline)
        checkAddressIsNotZero(_buyer)
        checkAddressIsNotZero(_recipient)
        checkExchangeIsValid(_exchangeAddr)
        returns (uint256)
    {
        uint256 tokenReserve = i_token.balanceOf(address(this)); //ExchangeA Input Reserve
        uint256 ethReserve = address(this).balance; //ExchangeA Output Reserve
        uint256 actualEthBought = _getInputPrice(_tokenToSell, tokenReserve, ethReserve);

        if (actualEthBought < _minEthToBuy) {
            revert UniswapV1Exchange__InsufficientEthBought(_minEthToBuy, actualEthBought);
        }

        bool tokenTransfer = i_token.transferFrom(_buyer, address(this), _tokenToSell);
        if (!tokenTransfer) {
            revert UniswapV1Exchange__TokenTransferFailed(_buyer, address(this), _tokenToSell);
        }

        uint256 actualTokenBought = UniswapV1Exchange(_exchangeAddr).ethToTokenInputTransfer{value: actualEthBought}(
            _minTokenToBuy, _deadline, _recipient
        );

        emit TokenToTokenPurchase(_buyer, _recipient, _exchangeAddr, _tokenToSell, actualEthBought, actualTokenBought);

        return actualTokenBought;
    }

    function _tokenToTokenOutput(
        uint256 _tokenBToBuy,
        // uint256 _maxEthForTransaction, //I don't think we really need this in parameters, if both token amounts match then why use this?
        uint256 _maxTokenAToSell,
        uint256 _deadline,
        address _buyer,
        address _recipient,
        address _exchangeAddr
    )
        internal
        checkAmountIsNotZero(_tokenBToBuy)
        // checkAmountIsNotZero(_maxEthForTransaction)
        checkAmountIsNotZero(_maxTokenAToSell)
        checkDeadlineIsNotPassed(_deadline)
        checkAddressIsNotZero(_buyer)
        checkAddressIsNotZero(_recipient)
        checkExchangeIsValid(_exchangeAddr)
        returns (uint256)
    {
        uint256 actualEthRequired = UniswapV1Exchange(_exchangeAddr).getEthToTokenOutputPrice(_tokenBToBuy);

        uint256 actualTokenASold = getTokenToEthOutputPrice(actualEthRequired);
        if (actualTokenASold > _maxTokenAToSell) {
            revert UniswapV1Exchange__ActualTokensSoldIsMoreThanTokenToSellLimit(actualTokenASold, _maxTokenAToSell);
        }

        bool tokenTransfer = i_token.transferFrom(_buyer, address(this), actualTokenASold);
        if (!tokenTransfer) {
            revert UniswapV1Exchange__TokenTransferFailed(_buyer, address(this), actualTokenASold);
        }

        UniswapV1Exchange(_exchangeAddr).ethToTokenOutputTransfer{value: actualEthRequired}(
            _tokenBToBuy, _deadline, _recipient
        );

        emit TokenToTokenPurchase(_buyer, _recipient, _exchangeAddr, actualTokenASold, actualEthRequired, _tokenBToBuy);

        return actualTokenASold;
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

    function tokenToEthInputSwap(uint256 _maxTokenToSell, uint256 _minEth, uint256 _deadline)
        external
        nonReentrant
        returns (uint256)
    {
        return _tokenToEthInput(_maxTokenToSell, _minEth, _deadline, msg.sender, msg.sender);
    }

    function tokenToEthInputTransfer(uint256 _maxTokenToSell, uint256 _minEth, uint256 _deadline, address _recipient)
        public
        nonReentrant
        returns (uint256)
    {
        return _tokenToEthInput(_maxTokenToSell, _minEth, _deadline, msg.sender, _recipient);
    }

    function tokenToEthOutputSwap(uint256 _maxTokenToSell, uint256 _minEthToBuy, uint256 _deadline)
        external
        nonReentrant
        returns (uint256)
    {
        return _tokenToEthOutput(_maxTokenToSell, _minEthToBuy, _deadline, msg.sender, msg.sender);
    }

    function tokenToEthOutputTransfer(
        uint256 _maxTokenToSell,
        uint256 _minEthToBuy,
        uint256 _deadline,
        address _recipient
    ) public nonReentrant returns (uint256) {
        return _tokenToEthOutput(_maxTokenToSell, _minEthToBuy, _deadline, msg.sender, _recipient);
    }

    function tokenToTokenInputSwap(
        uint256 _tokenToSell,
        uint256 _minEthToBuy,
        uint256 _minTokenToBuy,
        uint256 _deadline,
        address _tokenAddress
    ) external nonReentrant returns (uint256) {
        address exchangeAddress = i_factory.getExchangeAddress(_tokenAddress);
        return _tokenToTokenInput(
            _tokenToSell, _minEthToBuy, _minTokenToBuy, _deadline, msg.sender, msg.sender, exchangeAddress
        );
    }

    function tokenToTokenInputTransfer(
        uint256 _tokenToSell,
        uint256 _minEthToBuy,
        uint256 _minTokenToBuy,
        uint256 _deadline,
        address _recipient,
        address _tokenAddress
    ) external nonReentrant returns (uint256) {
        address exchangeAddress = i_factory.getExchangeAddress(_tokenAddress);
        return _tokenToTokenInput(
            _tokenToSell, _minEthToBuy, _minTokenToBuy, _deadline, msg.sender, _recipient, exchangeAddress
        );
    }

    function tokenToExchangeInputSwap(
        uint256 _tokenToSell,
        uint256 _minEthToBuy,
        uint256 _minTokenToBuy,
        uint256 _deadline,
        address _exchangeAddr
    ) external nonReentrant returns (uint256) {
        return _tokenToTokenInput(
            _tokenToSell, _minEthToBuy, _minTokenToBuy, _deadline, msg.sender, msg.sender, _exchangeAddr
        );
    }

    function tokenToExchangeInputTransfer(
        uint256 _tokenToSell,
        uint256 _minEthToBuy,
        uint256 _minTokenToBuy,
        uint256 _deadline,
        address _recipient,
        address _exchangeAddr
    ) external nonReentrant returns (uint256) {
        return _tokenToTokenInput(
            _tokenToSell, _minEthToBuy, _minTokenToBuy, _deadline, msg.sender, _recipient, _exchangeAddr
        );
    }

    function tokenToTokenOutputSwap(
        uint256 _tokenBToBuy,
        uint256 _maxTokenAToSell,
        uint256 _deadline,
        address _tokenAddr
    ) external nonReentrant returns (uint256) {
        address exchangeAddr = i_factory.getExchangeAddress(_tokenAddr);
        return _tokenToTokenOutput(_tokenBToBuy, _maxTokenAToSell, _deadline, msg.sender, msg.sender, exchangeAddr);
    }

    function tokenToTokenOutputTransfer(
        uint256 _tokenBToBuy,
        uint256 _maxTokenAToSell,
        uint256 _deadline,
        address _recipient,
        address _tokenAddr
    ) public nonReentrant returns (uint256) {
        address exchangeAddr = i_factory.getExchangeAddress(_tokenAddr);
        return _tokenToTokenOutput(_tokenBToBuy, _maxTokenAToSell, _deadline, msg.sender, _recipient, exchangeAddr);
    }

    function tokenToExchangeOutputSwap(
        uint256 _tokenBToBuy,
        uint256 _maxTokenAToSell,
        uint256 _deadline,
        address _exchangeAddr
    ) external nonReentrant returns (uint256) {
        return _tokenToTokenOutput(_tokenBToBuy, _maxTokenAToSell, _deadline, msg.sender, msg.sender, _exchangeAddr);
    }

    function tokenToExchangeOutputTransfer(
        uint256 _tokenBToBuy,
        uint256 _maxTokenAToSell,
        uint256 _deadline,
        address _recipient,
        address _exchangeAddr
    ) public nonReentrant returns (uint256) {
        return _tokenToTokenOutput(_tokenBToBuy, _maxTokenAToSell, _deadline, msg.sender, _recipient, _exchangeAddr);
    }

    function addLiquidity(uint256 _minLiquidity, uint256 _maxTokens, uint256 _deadline)
        external
        payable
        checkDeadlineIsNotPassed(_deadline)
        nonReentrant
        returns (uint256)
    {
        uint256 ethAmount = msg.value;

        if (ethAmount == 0) {
            revert UniswapV1Exchange__EthValueMustBeMoreThanZero();
        }

        if (_maxTokens == 0) {
            revert UniswapV1Exchange__TokensValueMustBeMoreThanZero();
        }

        uint256 supplyOfLpToken = IERC20(address(this)).totalSupply();

        if (supplyOfLpToken == 0) {
            if (ethAmount < 1e9) {
                revert UniswapV1Exchange__InsufficientEthAmount(ethAmount);
            }

            _mint(msg.sender, ethAmount);

            bool tokenTransfer = i_token.transferFrom(msg.sender, address(this), _maxTokens);
            if (!tokenTransfer) {
                revert UniswapV1Exchange__TokenTransferFailed(msg.sender, address(this), _maxTokens);
            }

            emit LiquidityAdded(msg.sender, address(this), address(i_token), ethAmount, _maxTokens);

            return ethAmount;
        } else {
            if (_minLiquidity == 0) {
                revert UniswapV1Exchange__MinLiquidityIsZero();
            }

            uint256 ethReserve = address(this).balance - ethAmount;
            uint256 tokenReserve = i_token.balanceOf(address(this));

            uint256 actualTokensToAdd = ((ethAmount * tokenReserve) / ethReserve) + 1;

            if (actualTokensToAdd > _maxTokens) {
                revert UniswapV1Exchange__RequiredTokensIsLessThanAllowedTokens(actualTokensToAdd, _maxTokens);
            }

            uint256 lpTokenToMint = (ethAmount * supplyOfLpToken) / ethReserve;

            if (lpTokenToMint < _minLiquidity) {
                revert UniswapV1Exchange__InsufficientLiquidityTokensMinted(_minLiquidity, lpTokenToMint);
            }
            _mint(msg.sender, lpTokenToMint);

            bool tokenTransfer = i_token.transferFrom(msg.sender, address(this), actualTokensToAdd);
            if (!tokenTransfer) {
                revert UniswapV1Exchange__TokenTransferFailed(msg.sender, address(this), actualTokensToAdd);
            }

            emit LiquidityAdded(msg.sender, address(this), address(i_token), ethAmount, actualTokensToAdd);

            return lpTokenToMint;
        }
    }

    function withdrawLiquidity(uint256 _lpTokensToWithdraw, uint256 _minEth, uint256 _minTokens, uint256 _deadline)
        external
        checkAmountIsNotZero(_minEth)
        checkAmountIsNotZero(_minTokens)
        checkDeadlineIsNotPassed(_deadline)
        nonReentrant
        returns (uint256, uint256)
    {
        uint256 totalAvailableLpTokensOfUser = IERC20(address(this)).balanceOf(msg.sender);

        if (_lpTokensToWithdraw == type(uint256).max) {
            _lpTokensToWithdraw = totalAvailableLpTokensOfUser;
        }

        if (_lpTokensToWithdraw == 0) {
            revert UniswapV1Exchange__LpTokensToWithdrawIsZero();
        }

        if (totalAvailableLpTokensOfUser < _lpTokensToWithdraw) {
            revert UniswapV1Exchange__LpTokensAvailableToWithdrawIsLessThanRequestedLpTokens(
                totalAvailableLpTokensOfUser, _lpTokensToWithdraw
            );
        }

        uint256 totalLpTokenSupply = totalSupply();

        if (totalLpTokenSupply == 0) {
            revert UniswapV1Exchange__LpTokenSupplyIsZero();
        }

        uint256 totalEth = address(this).balance; //EthReserve in exchange
        uint256 totalToken = i_token.balanceOf(address(this)); //TokenReserve in exchange

        uint256 ethAvailableToWithdraw = (_lpTokensToWithdraw * totalEth) / totalLpTokenSupply;
        uint256 tokenAvailableToWithdraw = (_lpTokensToWithdraw * totalToken) / totalLpTokenSupply;

        if (ethAvailableToWithdraw < _minEth) {
            revert UniswapV1Exchange__EthAvailableToWithdrawIsLessThanRequiredEth(ethAvailableToWithdraw, _minEth);
        }

        if (tokenAvailableToWithdraw < _minTokens) {
            revert UniswapV1Exchange__TokenAvailableToWithdrawIsLessThanRequiredToken(
                tokenAvailableToWithdraw, _minTokens
            );
        }

        _burn(msg.sender, _lpTokensToWithdraw);

        (bool ethTransfer,) = msg.sender.call{value: ethAvailableToWithdraw}("");
        if (!ethTransfer) {
            revert UniswapV1Exchange__EthTransferFailed(address(this), msg.sender, ethAvailableToWithdraw);
        }

        bool tokenTransfer = i_token.transfer(msg.sender, tokenAvailableToWithdraw);
        if (!tokenTransfer) {
            revert UniswapV1Exchange__TokenTransferFailed(address(this), msg.sender, tokenAvailableToWithdraw);
        }

        // q - Event?

        return (ethAvailableToWithdraw, tokenAvailableToWithdraw);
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

    function getTokenToEthInputPrice(uint256 _tokenToSell) external view returns (uint256) {
        uint256 tokenReserve = i_token.balanceOf(address(this));
        uint256 ethReserve = address(this).balance;

        return _getInputPrice(_tokenToSell, tokenReserve, ethReserve);
    }

    function getTokenToEthOutputPrice(uint256 _maxEthToSell) public view returns (uint256) {
        uint256 tokenReserve = i_token.balanceOf(address(this));
        uint256 ethReserve = address(this).balance;

        return _getOutputPrice(_maxEthToSell, tokenReserve, ethReserve);
    }

    function getFactoryAddress() external view returns (address) {
        return address(i_factory);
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
