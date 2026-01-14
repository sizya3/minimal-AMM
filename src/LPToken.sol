/**SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {ERC20} from "lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";

contract LPToken is ERC20 {
    address public immutable pairAddress;

    modifier onlyPair() {
        require(msg.sender == pairAddress, "only pair address can call this function");
        _;
    }

    constructor(string memory name, string memory symbol, address _pairAddress) ERC20(name, symbol){
        pairAddress = _pairAddress;
    }

    function mint(address to, uint amount) external onlyPair {
        _mint(to, amount);
    }

    function burn(address from, uint amount) external onlyPair {
        _burn(from, amount);
    }
}
**/