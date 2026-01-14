pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/Pair.sol";
import "./mocks/MockERC20.sol";

contract PairTest is Test {
    Pair pair;
    MockERC20 token0;
    MockERC20 token1;

    address alice = address(0xA11CE);
    address bob   = address(0xB0B);

    function setUp() public {
        // 1️⃣ Deploy tokens FIRST
        token0 = new MockERC20("Token0", "T0");
        token1 = new MockERC20("Token1", "T1");

        // 2️⃣ Deploy pair with real token addresses
        pair = new Pair(address(token0), address(token1));

        // 3️⃣ Mint tokens to users
        token0.mint(alice, 10_000 ether);
        token1.mint(alice, 10_000 ether);
        token0.mint(bob,   10_000 ether);
        token1.mint(bob,   10_000 ether);
    }

    function testInitialLiquidityMint() public {
        vm.startPrank(alice);

        token0.transfer(address(pair), 1000 ether);
        token1.transfer(address(pair), 1000 ether);

        uint liquidity = pair.mint(alice);

        assertGt(liquidity, 0);
        assertEq(pair.balanceOf(alice), liquidity);

        (uint112 r0, uint112 r1,) = pair.getReserves();
        assertEq(r0, 1000 ether);
        assertEq(r1, 1000 ether);

        vm.stopPrank();
    }

    function testSecondLPProportionalMint() public {
        vm.startPrank(alice);

        token0.transfer(address(pair), 1000 ether);
        token1.transfer(address(pair), 1000 ether);
        uint firstLP = pair.mint(alice);

        token0.transfer(address(pair), 500 ether);
        token1.transfer(address(pair), 500 ether);
        uint secondLP = pair.mint(alice);

        assertEq(secondLP, firstLP / 2);

        vm.stopPrank();
    }

    function testBurnLiquidity() public {
        vm.startPrank(alice);

        token0.transfer(address(pair), 1000 ether);
        token1.transfer(address(pair), 1000 ether);
        pair.mint(alice);

        uint lpBalance = pair.balanceOf(alice);
        pair.transfer(address(pair), lpBalance);

        (uint amount0, uint amount1) = pair.burn(alice);

        assertApproxEqAbs(amount0, 1000 ether, 1);
        assertApproxEqAbs(amount1, 1000 ether, 1);

        vm.stopPrank();
    }

    function testSwapMaintainsInvariant() public {
        vm.startPrank(alice);

        token0.transfer(address(pair), 1000 ether);
        token1.transfer(address(pair), 1000 ether);
        pair.mint(alice);

        vm.stopPrank();

        vm.startPrank(bob);

        token0.transfer(address(pair), 100 ether);
        pair.swap(0, 90 ether, bob);

        (uint112 r0, uint112 r1,) = pair.getReserves();
        assertGt(uint(r0) * uint(r1), 1_000_000 ether**2);

        vm.stopPrank();
    }

    function testSwapRevertsOnTooMuchOutput() public {
        vm.startPrank(alice);

        token0.transfer(address(pair), 1000 ether);
        token1.transfer(address(pair), 1000 ether);
        pair.mint(alice);

        vm.stopPrank();

        vm.expectRevert();
        pair.swap(2000 ether, 0, alice);
    }

    function invariant_reservesMatchBalances() public view {
        (uint112 r0, uint112 r1,) = pair.getReserves();
 
        assertEq(r0, token0.balanceOf(address(pair)));
        assertEq(r1, token1.balanceOf(address(pair)));
    }
}

