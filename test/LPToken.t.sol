/**pragma solidity ^0.8.20;

import "lib/forge-std/src/Test.sol";
import "../src/LPToken.sol";

contract LPTokenTest is Test {
    LPToken lp;
    address pair = address(0x123);
    address alice = address(0xA11CE);

    function setUp() public {
        lp = new LPToken("LP", "LP", pair);
    }

    function testOnlyPairCanMint() public {
        vm.prank(pair);
        lp.mint(alice, 100);

        assertEq(lp.balanceOf(alice), 100);
    }

    function testMintRevertsIfNotPair() public {
        vm.expectRevert("only pair address can call this function");
        lp.mint(alice, 100);
    }

    function testOnlyPairCanBurn() public {
        vm.startPrank(pair);
        lp.mint(alice, 100);
        lp.burn(alice, 40);
        vm.stopPrank();

        assertEq(lp.balanceOf(alice), 60);
    }
}
**/
