pragma solidity ^0.8.4;

interface IHevm {
    function prank(address) external;
    function startPrank(address) external;
    function stopPrank() external;
    function label(address, string calldata) external;
}

contract BaseFuzz {
    IHevm internal hevm = IHevm(address(0x7109709ECfa91a80626fF3989D68f67F5b1DD12D));
    address internal admin = makeAddr("Admin");
    address[3] internal users = [makeAddr("User 1"), makeAddr("User 2"), makeAddr("User 3")];
    address private currentUser = users[0];

    /// @notice Public, fuzzable function to change the current user
    function changeUser(uint256 index) public {
        currentUser = users[index % users.length];
    }

    function makeAddr(string memory label) internal returns (address) {
        address addr = address(uint160(uint256(keccak256(bytes(label)))));
        hevm.label(addr, label);
        return addr;
    }

    function getCurrentUser() internal view returns (address) {
        return currentUser;
    }

    modifier asAdmin() {
        hevm.startPrank(admin);
        _;
        hevm.stopPrank();
    }

    modifier asUser() {
        hevm.startPrank(currentUser);
        _;
        hevm.stopPrank();
    }
}
