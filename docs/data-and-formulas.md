# Data & formulas

Everything comes from the public k1pool API, `https://ru.k1pool.com/api`.
All parsing and formulas live in `lib/model/`; the numbers below are verified
against live data by `tool/audit_api.py` and pinned by tests.

## Endpoints

| Endpoint | Used for | Model |
|---|---|---|
| `GET /pools` | pool list (`pool`, `name`), prices (`priceUSD`), fiat rates (`rates`) | `MarketData` |
| `GET /miner/{pool}/{wallet}` | one coin of a wallet: balances, workers, rewards, charts; `pool` block has price and units | `MinerStats`, `PoolInfo` |
| `GET /stats/{pool}` | pool & network numbers, `coinMulR` | `PoolStats` |
| `GET /blocks/{pool}` | luck, last found block, recent blocks | `PoolStats` |
| `GET /dashboard/{pool}` | pool hashrate history (5 days, 10-minute steps) | `PoolStats` |

Loading a wallet = `/pools` once, then `/miner/{pool}/{wallet}` for **every**
pool in parallel. A coin is shown if it has any activity: `workersTotal`,
`pendingBalance`, `immatureBalance`, `paidBalance` or `paymentsTotal` > 0.

## Units

The API mixes coins and raw integer units:

| Value | Unit in the API | Convert with |
|---|---|---|
| `pendingBalance`, `immatureBalance`, `paidBalance`, `coinsPerDay`, `payoutThreshold` | coins | — |
| `sumrewards[].reward`, `rewardsChart`, `rewards[].reward` | miner reward units | `÷ pool.coinMul` |
| `blocks[].reward` (from `/blocks`) | smallest coin unit (wei for ETC) | `÷ stats.coinMulR` |
| `hr`, `hr24`, `minerHash`, `y` | hashes per second | formatted as H/s … EH/s |
| timestamps | seconds (`rewardsChart` keys: milliseconds) | — |

`coinMul` and `coinMulR` differ per coin — e.g. ETC `1e9` / `1e18`,
KAS `1e8` / `1e8`, RVN and ERG `1` / `1e8…1e9`. Mixing them up shows ETC block
rewards a billion times too large.

## What the screens show

| On screen | Formula | Code |
|---|---|---|
| Coin balance, portfolio total | `pendingBalance` (sum over coins) × price | `MinerStats.balance`, `CoinStats.balanceUsd`, `Portfolio.balanceUsd` |
| Immature, Total paid | `immatureBalance`, `paidBalance` × price | `CoinStats.immatureUsd`, `paidUsd` |
| Est. per day | `coinsPerDay` × price (the pool's estimate) | `MinerStats.coinsPerDay`, `CoinStats.estimatedDailyUsd` |
| Next payout | progress `pendingBalance ÷ payoutThreshold` (0…1); time = `(threshold − pending) ÷ rate`, rate = `coinsPerDay`, or actual 24 h rewards when the estimate is 0 | `MinerStats.payoutProgress`, `timeToPayout` |
| Earnings 1 h … 30 d | `sumrewards[name].reward ÷ coinMul` | `MinerStats.rewards[RewardPeriod]` |
| Last 24 hours / 30 days (portfolio) | sum of the above × price over coins | `Portfolio.rewardUsd` |
| Daily earnings chart | `rewardsChart[day] ÷ coinMul` | `MinerStats.dailyRewards` |
| 30d trend (portfolio) | daily earnings × current price summed per day; **completed days only** | `Portfolio.dailyRewardsUsd`, `completedDays()` |
| Recent rewards | `rewards[] ÷ coinMul`, `currentLuck` % | `MinerStats.recentRewards` |
| Workers | `workers` map: `hr`, `hr24`, `offline`, `lastBeat`; offline first | `MinerStats.workers` |
| Hashrate current / average / 24 h | `curHashrateStr`, `avgHashrateStr`, `dayHashrateStr` as given | `MinerStats` |
| Price and 24 h change | `pool.coinPriceUsd`, `pool.coinPercentChange` | `PoolInfo` |
| Pool block rewards | `blocks[].reward ÷ coinMulR` | `PoolStats.recentBlocks` |
| Pool luck | `luck × 100` % (effort); green when `lucky` | `PoolLuck.effortPercent` |
| Network difficulty | `networkDiff`, compact (K, M, G, T, P, E) | `formatCompact` |
| Fiat | USD amount × `rates[currency]` | `Money.format` |

### Periods

- *Today* and *Yesterday* are **UTC** calendar days; `rewardsChart` keys are
  UTC midnights too.
- *1 h, 12 h, 24 h, 7 days, 30 days* are **rolling windows** ending now, not
  calendar days — so *7 days* ≠ the sum of the last seven chart bars.
- Fiat values of past days use **today's** price: the API has no price history.

## API quirks

| Quirk | Handling |
|---|---|
| `workers` is `[]` when there are none and an object otherwise | `_workersFromJson` accepts both |
| numbers sometimes arrive as strings (`"9.13"`) | `parseDouble` / `parseInt` everywhere |
| `sumrewards[].invervalfrom` — typo in the API | used as is |
| `payments` is always empty; `paymentsTotal` is not | payout history is not shown |
| `immatureBalance` can be slightly negative | shown as is, not added to the balance |
| `/api/k1tool/{wallet}/{code}` accepts only numeric codes | secret-code sign-in was removed |

## Checking the numbers

```bash
python3 tool/audit_api.py Kr... Kr...  # specific wallets
```

For each value the script applies the app's formula and compares it with an
independent source in the same API (another field, a sum of individual records,
the chart). Exit code 1 on mismatch. Tolerances are wide only where the API's
own fields legitimately disagree; unit mistakes (×1e9) are always caught.
