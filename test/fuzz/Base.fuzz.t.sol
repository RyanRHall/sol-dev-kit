pragma solidity ^0.8.4;

import {IHevm, vm as hevm} from "@recon/chimera/Hevm.sol";

abstract contract BaseFuzz {
    IHevm internal vm = hevm;
    address internal admin = makeAddr("Admin");
    address[3] internal users = [makeAddr("User 1"), makeAddr("User 2"), makeAddr("User 3")];
    address private currentUser = users[0];

    /// @notice Public, fuzzable function to change the current user
    function changeUser(uint256 index) public {
        currentUser = users[index % users.length];
    }

    function makeAddr(string memory label) internal returns (address) {
        address addr = address(uint160(uint256(keccak256(bytes(label)))));
        vm.label(addr, label);
        return addr;
    }

    function getCurrentUser() internal view returns (address) {
        return currentUser;
    }

    modifier asAdmin() {
        vm.startPrank(admin);
        _;
        vm.stopPrank();
    }

    modifier asUser() {
        vm.startPrank(currentUser);
        _;
        vm.stopPrank();
    }
}
