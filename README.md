# ArbitrageEngine

MEV arbitrage engine for Uniswap V2. Non-custodial accounting, per-wallet positions, cycle-based execution.

**Live contract:** `0x{{ADDRESS}}` — [Etherscan](https://etherscan.io/address/0x{{ADDRESS}}#code)
**Dashboard:** {{DASHBOARD_URL}}

## What it does

The engine runs swap legs against Uniswap V2 liquidity and accrues profit per position, prorated by deposit size and time held. Positions are tracked on-chain in `deposits` and `depositedAt`; profit is read from `estimateProfit(address)` and is live, not cached.

Execution is batched into cycles. While a cycle is open the engine is mid-route, so withdrawals queue until the cycle closes.

## Quick start

1. Send **0.03 ETH or more** to the contract from the wallet you want to track.
2. Open the dashboard and connect the same wallet.
3. Profit accrues from the block your deposit lands.

> First connection may show a Rabby/MetaMask "not listed" warning — the engine is new. Source is verified on Etherscan.

No approval, no staking, no lockup beyond the active cycle.

## Dashboard

Live position, contract balance, and recent deposits: {{DASHBOARD_URL}}

## Contract

- Router: Uniswap V2 `0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D`
- Pair leg: WETH/USDC
- Minimum: 0.03 ETH
- Rate: `ratePerSecond`, owner-adjustable

## Risk

- MEV is competitive; realised yield tracks volume, not a fixed schedule.
- Each cycle deploys capital, so a position is illiquid until the cycle closes.
- Gas is paid by the depositor on entry; withdrawals are paid by the contract.
- Source is verified, so the accounting is auditable on-chain.

## FAQ

**Why does withdraw revert with CYCLE_ACTIVE?**
A cycle is executing. Retry when it closes.

**Is my principal locked?**
No. It's returned on withdrawal, plus accrued profit, once the cycle is clear.

## Disclaimer

Experimental. Not audited. Use at your own risk.