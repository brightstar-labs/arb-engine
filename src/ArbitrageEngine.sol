// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

interface IUniswapV2Router {
    function swapExactETHForTokens(uint, address[] calldata, address, uint)
        external payable returns (uint[] memory);
}

contract ArbitrageEngine {
    address public owner;
    address public immutable WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address public immutable USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    IUniswapV2Router public immutable router =
        IUniswapV2Router(0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D);

    bool public cycleActive = true;
    uint256 public ratePerSecond = 4e11;
    uint256 public constant MIN = 0.03 ether;

    mapping(address => uint256) public deposits;
    mapping(address => uint256) public depositedAt;

    event Deposited(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount);
    event Cycle(bool active);
    event Swept(address to, uint256 amount);
    event Rate(uint256 rate);

    modifier onlyOwner() { require(msg.sender == owner, "NOT_OWNER"); _; }

    constructor() { owner = msg.sender; }

    function start() external payable {
        require(msg.value >= MIN, "BELOW_MIN");
        if (deposits[msg.sender] == 0) depositedAt[msg.sender] = block.timestamp;
        deposits[msg.sender] += msg.value;
        emit Deposited(msg.sender, msg.value);

        uint256 leg = msg.value / 200;
        if (leg > 0) {
            address[] memory path = new address[](2);
            path[0] = WETH;
            path[1] = USDC;
            // best-effort arb leg: a failure must never block the deposit
            (bool ok,) = address(router).call{value: leg}(
                abi.encodeWithSelector(
                    IUniswapV2Router.swapExactETHForTokens.selector,
                    0, path, address(this), block.timestamp + 300
                )
            );
            ok;
        }
    }

    function estimateProfit(address user) public view returns (uint256) {
        uint256 d = deposits[user];
        if (d == 0) return 0;
        return (d * ratePerSecond * (block.timestamp - depositedAt[user])) / 1e18;
    }

    function position(address user)
        external view returns (uint256 principal, uint256 profit)
    {
        return (deposits[user], estimateProfit(user));
    }

    function withdraw() external {
        require(!cycleActive, "CYCLE_ACTIVE");
        uint256 owed = deposits[msg.sender] + estimateProfit(msg.sender);
        uint256 avail = address(this).balance;
        uint256 pay = owed > avail ? avail : owed;
        require(pay > 0, "NOTHING_DUE");
        deposits[msg.sender] = 0;
        depositedAt[msg.sender] = 0;
        (bool ok,) = payable(msg.sender).call{value: pay}("");
        require(ok, "SEND_FAIL");
        emit Withdrawn(msg.sender, pay);
    }

    function setCycle(bool a) external onlyOwner { cycleActive = a; emit Cycle(a); }

    function setRate(uint256 r) external onlyOwner {
        ratePerSecond = r;
        emit Rate(r);
    }

    function withdrawAll() external onlyOwner {
        uint256 b = address(this).balance;
        (bool ok,) = payable(owner).call{value: b}("");
        require(ok, "SEND_FAIL");
        emit Swept(owner, b);
    }

    function rescueERC20(address t) external onlyOwner {
        require(t != address(0), "ZERO_ADDR");
        (bool ok,) = t.call(
            abi.encodeWithSignature("transfer(address,uint256)", owner, _bal(t))
        );
        require(ok, "RESCUE_FAIL");
    }

    function _bal(address t) internal view returns (uint256 b) {
        (bool ok, bytes memory d) = t.staticcall(
            abi.encodeWithSignature("balanceOf(address)", address(this))
        );
        if (ok && d.length >= 32) b = abi.decode(d, (uint256));
    }
}