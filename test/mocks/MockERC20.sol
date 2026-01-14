// test/mocks/MockERC20.sol
pragma solidity ^0.8.20;

import "lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";

contract MockERC20 is ERC20 {
    constructor ( string memory name, string memory symbol)
        ERC20(name, symbol)
    {}

    function mint(address to, uint amount) external {
        _mint(to, amount);
    }
}
