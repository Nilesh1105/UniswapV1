// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {UniswapV1Factory} from "../../src/UniswapV1Factory.sol";

contract UniswapV1FactoryTest is Test {
    UniswapV1Factory public factory;
    ERC20Mock public token;

    function setUp() public {
        factory = new UniswapV1Factory();
        token = new ERC20Mock();
    }

    ////////////////////////////////////////
    //createExchange                      //
    ////////////////////////////////////////
    function test__createExchangeReturnsCorrectExchangeAddress() public {
        address newExchange = factory.createExchange(address(token), "UNI-TOKEN", "UNIT");

        assertEq(newExchange, factory.getExchangeAddress(address(token)));
    }

    function test__createExchangeCreatesDifferentExchangesForDifferentTokens() public {
        ERC20Mock secondToken = new ERC20Mock();

        address firstExchange = factory.createExchange(address(token), "UNI-TOKEN", "UNIT");
        address secondExchange = factory.createExchange(address(secondToken), "SECOND-TOKEN", "ST");

        assertTrue(firstExchange != secondExchange);
        assertEq(factory.getExchangeAddress(address(token)), firstExchange);
        assertEq(factory.getExchangeAddress(address(secondToken)), secondExchange);
    }

    function test__getExchangeCountIncrementsAfterEachCreation() public {
        ERC20Mock secondToken = new ERC20Mock();
        ERC20Mock thirdToken = new ERC20Mock();

        assertEq(factory.getExchangeCount(), 0);

        factory.createExchange(address(token), "UNI-TOKEN", "UNIT");
        assertEq(factory.getExchangeCount(), 1);

        factory.createExchange(address(secondToken), "SECOND-TOKEN", "ST");
        assertEq(factory.getExchangeCount(), 2);

        factory.createExchange(address(thirdToken), "THIRD-TOKEN", "TT");
        assertEq(factory.getExchangeCount(), 3);
    }

    function test__createExchangeRevertsIfTokenAddressIsZero() public {
        vm.expectRevert(UniswapV1Factory.UniswapV1Factory__AddressIsZero.selector);
        factory.createExchange(address(0), "UNI-TOKEN", "UNIT");
    }

    function test__createExchangeRevertsIfTokenNameIsEmpty() public {
        vm.expectRevert(UniswapV1Factory.UniswapV1Factory__LPTokenNameIsEmpty.selector);
        factory.createExchange(address(token), "", "UNIT");
    }

    function test__createExchangeRevertsIfTokenSymbolIsEmpty() public {
        vm.expectRevert(UniswapV1Factory.UniswapV1Factory__LPTokenSymbolIsEmpty.selector);
        factory.createExchange(address(token), "UNI-TOKEN", "");
    }

    function test__createExchangeRevertsIfTokenIsAlreadyCreated() public {
        factory.createExchange(address(token), "UNI-TOKEN", "UNIT");
        vm.expectRevert(UniswapV1Factory.UniswapV1Factory__ExchangeIsAlreadyCreated.selector);
        factory.createExchange(address(token), "UNI-TOKEN", "UNIT");
    }

    ////////////////////////////////////////
    //getExchangeAddress                  //
    ////////////////////////////////////////
    function test__getExchangeAddressReturnsExpectedAddress() public {
        address newExchange = factory.createExchange(address(token), "UNI-TOKEN", "UNIT");

        assertEq(newExchange, factory.getExchangeAddress(address(token)));
    }

    ////////////////////////////////////////
    //getTokenAddress                     //
    ////////////////////////////////////////
    function test__getTokenAddressReturnsExpectedAddress() public {
        address newExchange = factory.createExchange(address(token), "UNI-TOKEN", "UNIT");

        assertEq(address(token), factory.getTokenAddress(newExchange));
    }

    ////////////////////////////////////////
    //getExchangeCount                    //
    ////////////////////////////////////////
    function test__getExchangeCountReturnsExactNumber() public {
        factory.createExchange(address(token), "UNI-TOKEN", "UNIT");

        assertEq(factory.getExchangeCount(), 1);
    }

    ////////////////////////////////////////
    //getIdToToken                        //
    ////////////////////////////////////////
    function test__getIdToTokenReturnsExactAddress() public {
        factory.createExchange(address(token), "UNI-TOKEN", "UNIT");

        assertEq(factory.getIdToToken(0), address(token));
    }

    function test__getIdToTokenReturnsCorrectTokensForMultipleExchanges() public {
        ERC20Mock secondToken = new ERC20Mock();
        ERC20Mock thirdToken = new ERC20Mock();

        factory.createExchange(address(token), "UNI-TOKEN", "UNIT");
        factory.createExchange(address(secondToken), "SECOND-TOKEN", "ST");
        factory.createExchange(address(thirdToken), "THIRD-TOKEN", "TT");

        assertEq(factory.getIdToToken(0), address(token));
        assertEq(factory.getIdToToken(1), address(secondToken));
        assertEq(factory.getIdToToken(2), address(thirdToken));
    }
}
