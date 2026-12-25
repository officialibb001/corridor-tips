// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, Actor} from "@goodbuild/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

interface PaymentObserver { function onFixturePayment() external; }

contract CallbackDollar is ERC20 {
    PaymentObserver private observer;
    uint256 public callbacks;

    constructor() ERC20("Test Dollar", "TEST") {}
    function mint(address to, uint256 amount) external { _mint(to, amount); }
    function observe(PaymentObserver next) external { observer = next; }

    function _update(address from, address to, uint256 amount) internal override {
        super._update(from, to, amount);
        PaymentObserver next = observer;
        if (address(next) != address(0)) {
            delete observer;
            ++callbacks;
            next.onFixturePayment();
        }
    }
}

import {CorridorTipsca4b} from "../CorridorTipsca4b.sol";

contract CorridorTipsca4bTest is Test, PaymentObserver {
    CallbackDollar private gd;
    CorridorTipsca4b private app;
    Actor private guest;
    Actor private another;
    bool private nestedBlocked;

    function setUp() public {
        gd = new CallbackDollar();
        app = new CorridorTipsca4b(gd, address(this));
        guest = newActor();
        another = newActor();
        gd.mint(address(this), 10000 ether);
        gd.mint(address(guest), 10000 ether);
        gd.approve(address(app), 10000 ether);
        
    }

    function testExploitUnauthorizedCall() public {
        app.leaveTip(10 ether, "Thanks");
        expectRevert(guest, address(app), abi.encodeCall(app.collectTips, ()), "only the publisher collects");
        assertEq(app.available(), 10 ether, "tip remains collectible");
    }

    function testExploitReentrancy() public {
        gd.observe(this);
        app.leaveTip(10 ether, "Thanks");
        assertEq(gd.callbacks(), 1, "ERC20 observer ran during payment");
        assertTrue(nestedBlocked, "the nested operation was blocked");
        assertEq(app.tipped(), 10 ether, "recorded exactly one tip");
    }

    function onFixturePayment() external {
        require(msg.sender == address(gd));
        try app.leaveTip(10 ether, "Second note") {} catch { nestedBlocked = true; }
    }

    function testOwnerIsTheWalletPassedIn() public {
        assertEq(app.publisher(), address(this), "the wallet passed in is the publisher");
        app.leaveTip(10 ether, "Thanks");
        uint256 before = gd.balanceOf(address(this));
        app.collectTips();
        assertEq(gd.balanceOf(address(this)), before + 10 ether, "the publisher collected the tips");
    }

    
}
