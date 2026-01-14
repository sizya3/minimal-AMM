//SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {IERC20} from "lib/openzeppelin-contracts/contracts/interfaces/IERC20.sol";
import {Math} from "lib/openzeppelin-contracts/contracts/utils/math/Math.sol";
import {ERC20} from "lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";

contract Pair is ERC20 {
    address public token0;
    address public token1;

    uint112 private reserve0;
    uint112 private reserve1;
    uint32  private blockTimestampLast;

    uint private constant MINIMUM_LIQUIDITY = 1000;
    uint private unlocked = 1;

    modifier lock() {
        require(unlocked == 1, "LOCKED");
        unlocked = 0;
        _;
        unlocked = 1;
    }

    event LPMinted(address indexed sender, uint amount0, uint amount1);
    event TokenBurned(address indexed sender, uint amount0, uint amount1);
    event Sync(uint112 reserve0, uint112 reserve1);
    event Swap(
        address indexed sender,
        uint amount0In,
        uint amount1In,
        uint amount0Out,
        uint amount1Out,
        address indexed to
    );

    constructor(address _tokenA, address _tokenB)
        ERC20("LP Token", "LPT")
    {
        require(_tokenA != _tokenB, "IDENTICAL_ADDRESSES");

        (token0, token1) = _tokenA < _tokenB
            ? (_tokenA, _tokenB)
            : (_tokenB, _tokenA);
    }

    function mint(address to) external lock returns (uint liquidity) {
        (uint112 _reserve0, uint112 _reserve1, ) = getReserves();
        uint balance0 = IERC20(token0).balanceOf(address(this));
        uint balance1 = IERC20(token1).balanceOf(address(this));

        uint amount0 = balance0 - _reserve0;
        uint amount1 = balance1 - _reserve1;
        require(amount0 > 0 && amount1 > 0, "INSUFFICIENT_LIQUIDITY");

        if (totalSupply() == 0) {
            liquidity = Math.sqrt(amount0 * amount1) - MINIMUM_LIQUIDITY;
            _mint(address(this), MINIMUM_LIQUIDITY); // lock min liquidity in pair contract
        } else {
            liquidity = Math.min(
                (amount0 * totalSupply()) / _reserve0,
                (    amount1 * totalSupply()) / _reserve1
            );
        }
        require(liquidity > 0, "INSUFFICIENT_LIQUIDITY_MINTED");

        _mint(to, liquidity); // mint LP tokens to the user

        _update(balance0, balance1);
        emit LPMinted(msg.sender, amount0, amount1);
 }


    function getReserves() public view returns (uint112 _reserve0, uint112 _reserve1, uint32 _blockTimestampLast) {
        return (reserve0, reserve1, blockTimestampLast);
    }

    function _update(uint balance0, uint balance1) internal {
    // Prevent reserve overflow (uint112 max)
        require(balance0 <= type(uint112).max, "OVERFLOW");
        require(balance1 <= type(uint112).max, "OVERFLOW");

    // Update reserves
        reserve0 = uint112(balance0); //cast to uint112 is safe due to the check above
        reserve1 = uint112(balance1);

    // Update timestamp (wraps every ~136 years)
        blockTimestampLast = uint32(block.timestamp % 2**32);

        emit Sync(reserve0, reserve1);
    }

    function burn(address to) external lock returns (uint amount0, uint amount1) {
        require(to != address(0), "ERC20: transfer to zero address");

        uint liquidity = balanceOf(msg.sender); // burn caller's LP tokens
        require(liquidity > 0, "INSUFFICIENT_LIQUIDITY_BURNED");

        (uint112 _reserve0, uint112 _reserve1, ) = getReserves();
        uint balance0 = IERC20(token0).balanceOf(address(this));
        uint balance1 = IERC20(token1).balanceOf(address(this));

        amount0 = (liquidity * balance0) / totalSupply();
        amount1 = (liquidity * balance1) / totalSupply();

        _burn(msg.sender, liquidity);
        IERC20(token0).transfer(to, amount0);
        IERC20(token1).transfer(to, amount1);

        balance0 = IERC20(token0).balanceOf(address(this));
        balance1 = IERC20(token1).balanceOf(address(this));
        _update(balance0, balance1);

        emit TokenBurned(msg.sender, amount0, amount1);
   }

    function swap(uint amount0Out, uint amount1Out, address to) external lock {
        require(to != address(0), "ERC20: transfer to zero address");
        require(amount0Out > 0 || amount1Out > 0, "INSUFFICIENT_AMOUNT");

        (uint112 _reserve0, uint112 _reserve1, ) = getReserves();
        require(amount0Out < _reserve0 && amount1Out < _reserve1, "INSUFFICIENT_LIQUIDITY");
        
        {//scope to avoid stack too deep errors
            address _token0 = token0;
            address _token1 = token1;

            if (amount0Out > 0) IERC20(_token0).transfer(to, amount0Out);
            if (amount1Out > 0) IERC20(_token1).transfer(to, amount1Out);

            uint balance0 = IERC20(_token0).balanceOf(address(this));
            uint balance1 = IERC20(_token1).balanceOf(address(this));

            uint amount0In = balance0 > (_reserve0 - amount0Out) ? balance0 - (_reserve0 - amount0Out) : 0;
            uint amount1In = balance1 > (_reserve1 - amount1Out) ? balance1 - (_reserve1 - amount1Out) : 0;
            require(amount0In > 0 || amount1In > 0, "Insufficient input amount");

            uint reserve0Adjusted = (balance0 * 1000 - amount0In * 3);
            uint reserve1Adjusted = (balance1 * 1000 - amount1In * 3);
            require(reserve0Adjusted * reserve1Adjusted >= _reserve0 * _reserve1 * 1000**2 , "Invariant violated");

            _update(balance0, balance1);

            emit Swap(msg.sender, amount0In, amount1In, amount0Out, amount1Out, to);
        } 
   }
}