// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import {GoodSavings} from "./goodbuild/GoodSavings.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract CampusPot is GoodSavings {
    constructor(IERC20 gd_) GoodSavings(gd_) {}
}

error InvalidContribution();
error InvalidPublisher();

abstract contract PooledCampusApp is ReentrancyGuard {
    using SafeERC20 for IERC20;
    IERC20 public immutable gd;
    CampusPot public immutable pot;
    address public immutable publisher;
    // The person's own wallet, passed in: the app is deployed by GoodBuild's daily contract (CREATE2), so
    // msg.sender here would be that contract, and nobody could ever use the publisher's functions.
    constructor(IERC20 gd_, string memory goal, address publisher_) {
        if (publisher_ == address(0)) revert InvalidPublisher();
        gd = gd_;
        publisher = publisher_;
        pot = new CampusPot(gd_);
        pot.createGoal(goal, 0, 0);
    }

    function _collect(address from, uint256 amount) internal {
        if (amount == 0) revert InvalidContribution();
        gd.safeTransferFrom(from, address(this), amount);
        gd.forceApprove(address(pot), amount);
        pot.deposit(1, amount);
    }

    function _pay(address recipient, uint256 amount) internal {
        pot.withdraw(1, amount);
        gd.safeTransfer(recipient, amount);
    }
}

error InvalidTipNote();
error TipsUnavailable();

contract CorridorTipsca4b is PooledCampusApp {
    struct Entry {
        uint256 id;
        string title;
        address person;
        uint256 amount;
        uint8 state;
    }

    Entry[] private wall;
    uint256 public tipped;
    uint256 public available;

    constructor(IERC20 gd_, address publisher_) PooledCampusApp(gd_, "Revision crew tip jar", publisher_) {}

    function leaveTip(uint256 amount, string calldata message) external nonReentrant {
        if (!(bytes(message).length > 0 && bytes(message).length <= 96)) revert InvalidTipNote();
        _collect(msg.sender, amount);
        tipped += amount;
        available += amount;
        wall.push(Entry(wall.length + 1, message, msg.sender, amount, 0));
    }

    function collectTips() external nonReentrant {
        if (!(msg.sender == publisher && available > 0)) revert TipsUnavailable();
        uint256 payment = available;
        available = 0;
        _pay(publisher, payment);
    }

    function dashboard(address user) external view returns (uint256[4] memory m, Entry[] memory rows) {
        m = [tipped, wall.length, available, user == publisher ? uint256(1) : 0];
        uint256 size = wall.length < 8 ? wall.length : 8;
        rows = new Entry[](size);
        for (uint256 i; i < size; ++i) rows[i] = wall[wall.length - 1 - i];
    }
}
