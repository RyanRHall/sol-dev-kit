// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {PredictionMarket} from "@src/PredictionMarket.sol";

import {BaseFuzz} from "@test/fuzz/Base.fuzz.t.sol";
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

        vm.startPrank(MARKET_OWNER);
        MARKET = new PredictionMarket(TOKEN);
        MARKET_ID = MARKET.createMarket(ORACLE);
        vm.stopPrank();

        for (uint256 i; i < users.length; i++) {
            TOKEN.mint(users[i], 1000 ether);
            vm.startPrank(users[i]);
            TOKEN.approve(address(MARKET), type(uint256).max);
            MARKET.setApprovalForAll(address(MARKET), true);
            vm.stopPrank();
        }
    }

    function deposit(uint16 amount) public asUser {
        MARKET.deposit(MARKET_ID, amount);
    }

    function resolve(bool isYes) public {
        if (MARKET.getMarket(MARKET_ID).winningID != 0) return;

        PredictionMarket.Market memory market = MARKET.getMarket(MARKET_ID);
        uint256 winningID = isYes ? market.yesID : market.noID;
        vm.startPrank(ORACLE);
        MARKET.resolve(MARKET_ID, winningID);
        vm.stopPrank();
    }

    function redeem(uint16 amount) public asUser {
        MARKET.redeem(MARKET_ID, amount);
    }

    function claim() public asUser {
        MARKET.claim(MARKET_ID);
    }

    function transfer(uint256 receiverSeed, uint16 amount, bool isYes) public asUser {
        PredictionMarket.Market memory market = MARKET.getMarket(MARKET_ID);

        uint256 tokenID = isYes ? market.yesID : market.noID;
        address receiver = users[receiverSeed % users.length];

        MARKET.safeTransferFrom(getCurrentUser(), receiver, tokenID, amount, "");
    }

    function supplyLiquidity(uint16 yesAmount, uint16 noAmount) public asUser {
        MARKET.supplyLiquidity(MARKET_ID, yesAmount, noAmount);
    }

    function withdrawLiquidity(uint16 amount) public asUser {
        MARKET.withdrawLiquidity(MARKET_ID, amount);
    }

    function swap(uint16 amountIn, bool isYes) public asUser {
        PredictionMarket.Market memory market = MARKET.getMarket(MARKET_ID);
        MARKET.swap(MARKET_ID, isYes ? market.yesID : market.noID, amountIn);
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                         INVARIANTS                         */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    function check_market_id_is_valid() public view {
        PredictionMarket.Market memory market = MARKET.getMarket(MARKET_ID);
        assert(market.winningID == 0 || market.winningID == market.yesID || market.winningID == market.noID);
    }

    function check_USDC_supply_is_consistent() public view {
        assert(
            TOKEN.balanceOf(users[0]) + TOKEN.balanceOf(users[1]) + TOKEN.balanceOf(users[2])
                    + TOKEN.balanceOf(address(MARKET)) == TOKEN.totalSupply()
        );
    }

    function check_collateral_and_position_supplies_are_consistent() public view {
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
