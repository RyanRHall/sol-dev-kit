// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {PredictionMarket} from "@src/PredictionMarket.sol";

import {BaseFuzz} from "@test/fuzz/BaseFuzz.t.sol";
import {TestERC20} from "@test/mocks/TestERC20.sol";

contract PredictionMarketFuzz is BaseFuzz {
    PredictionMarket private MARKET;
    TestERC20 private TOKEN;

    address private immutable MARKET_OWNER;
    address private immutable ORACLE;

    uint256 private MARKET_ID;

    constructor() {
        MARKET_OWNER = makeAddr("Market Owner");
        ORACLE = makeAddr("Oracle");

        TOKEN = new TestERC20();

        hevm.startPrank(MARKET_OWNER);
        MARKET = new PredictionMarket(TOKEN);
        MARKET_ID = MARKET.createMarket(ORACLE);
        hevm.stopPrank();

        for (uint256 i; i < users.length; i++) {
            TOKEN.mint(users[i], 1000 ether);
            hevm.startPrank(users[i]);
            TOKEN.approve(address(MARKET), type(uint256).max);
            MARKET.setApprovalForAll(address(MARKET), true);
            hevm.stopPrank();
        }
    }

    function deposit(uint16 amount) public asUser {
        MARKET.deposit(MARKET_ID, amount);

        _check_invariants();
    }

    function resolve(bool isYes) public {
        if (MARKET.getMarket(MARKET_ID).winningID != 0) return;

        PredictionMarket.Market memory market = MARKET.getMarket(MARKET_ID);
        uint256 winningID = isYes ? market.yesID : market.noID;
        hevm.startPrank(ORACLE);
        MARKET.resolve(MARKET_ID, winningID);
        hevm.stopPrank();

        _check_invariants();
    }

    function redeem(uint16 amount) public asUser {
        MARKET.redeem(MARKET_ID, amount);

        _check_invariants();
    }

    function claim() public asUser {
        MARKET.claim(MARKET_ID);

        _check_invariants();
    }

    function transfer(uint256 receiverSeed, uint16 amount, bool isYes) public asUser {
        PredictionMarket.Market memory market = MARKET.getMarket(MARKET_ID);

        uint256 tokenID = isYes ? market.yesID : market.noID;
        address receiver = users[receiverSeed % users.length];

        MARKET.safeTransferFrom(getCurrentUser(), receiver, tokenID, amount, "");

        _check_invariants();
    }

    function supplyLiquidity(uint16 yesAmount, uint16 noAmount) public asUser {
        MARKET.supplyLiquidity(MARKET_ID, yesAmount, noAmount);

        _check_invariants();
    }

    function withdrawLiquidity(uint16 amount) public asUser {
        MARKET.withdrawLiquidity(MARKET_ID, amount);

        _check_invariants();
    }

    function swap(uint16 amountIn, bool isYes) public asUser {
        PredictionMarket.Market memory market = MARKET.getMarket(MARKET_ID);
        MARKET.swap(MARKET_ID, isYes ? market.yesID : market.noID, amountIn);

        _check_invariants();
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                         INVARIANTS                         */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    function _check_invariants() private view {
        _check_market_id_is_valid();
        _check_USDC_supply_is_consistent();
        _check_collateral_and_position_supplies_are_consistent();
    }

    function _check_market_id_is_valid() private view {
        PredictionMarket.Market memory market = MARKET.getMarket(MARKET_ID);
        assert(market.winningID == 0 || market.winningID == market.yesID || market.winningID == market.noID);
    }

    function _check_USDC_supply_is_consistent() private view {
        assert(
            TOKEN.balanceOf(users[0]) + TOKEN.balanceOf(users[1]) + TOKEN.balanceOf(users[2])
                    + TOKEN.balanceOf(address(MARKET)) == TOKEN.totalSupply()
        );
    }

    function _check_collateral_and_position_supplies_are_consistent() private view {
        PredictionMarket.Market memory market = MARKET.getMarket(MARKET_ID);

        uint256 yesSupply = MARKET.balanceOf(users[0], market.yesID) + MARKET.balanceOf(users[1], market.yesID)
            + MARKET.balanceOf(users[2], market.yesID) + MARKET.balanceOf(address(MARKET), market.yesID);
        uint256 noSupply = MARKET.balanceOf(users[0], market.noID) + MARKET.balanceOf(users[1], market.noID)
            + MARKET.balanceOf(users[2], market.noID) + MARKET.balanceOf(address(MARKET), market.noID);
        uint256 winningSupply = MARKET.balanceOf(users[0], market.winningID)
            + MARKET.balanceOf(users[1], market.winningID) + MARKET.balanceOf(users[2], market.winningID)
            + MARKET.balanceOf(address(MARKET), market.winningID);

        if (market.winningID == 0) {
            // before resolving, the supply of all tokens is 2X the collaterall
            assert((yesSupply + noSupply) * 1 ether == TOKEN.balanceOf(address(MARKET)) * 2);
        } else {
            // after resolving, the supply of the winning token is equal to the collateral
            assert(winningSupply * 1 ether == TOKEN.balanceOf(address(MARKET)));
        }
    }
}
