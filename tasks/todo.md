# Fix Explorer Showing Stale Chain After Node Resync

## Problem
resolventtech node resynced to the canonical chain (height 1,836,826, hash
`c38277257bcd…`, verified identical to explorer.badcoin.dev). But the explorer
website still shows the old/stale chain.

## Root Cause
The explorer's sync worker (`badcoin-explorer/src/sync.js`) has NO reorg
detection:
- Tracks a single `lastBlockHeight`, only moves forward (sync.js:41).
- `indexBlock()` skips any height already in Mongo (sync.js:74-75), so it never
  overwrites blocks whose hash changed.

While the node was on the corrupted/isolated fork, the worker indexed that
fork's blocks into Mongo (up to height 1,782,053). After the node resynced to
the canonical chain, Mongo still holds the old fork's blocks from the divergence
point forward, and the worker only appends new heights on top — so the explorer
serves a stale/wrong history. It cannot self-heal.

## Fix Plan

- [x] Add reorg detection to `badcoin-explorer/src/sync.js` (walk back to common
      ancestor, delete orphaned blocks+txs, resume forward) — permanent fix
      (committed 0f560be, pushed to origin/main)
- [x] Deploy updated sync.js to resolventtech server (git pull)
- [x] Resolve RPC connection: node had NO badcoin.conf (cookie auth, RPC on
      10889 not 9332). Fixed so explorer connects; restarted node.
- [x] One-time clean rebuild of the explorer Mongo DB on the server
      (wiped derived collections) — IN PROGRESS, re-indexing from block 0,
      ~1.8M blocks, 2-4 hrs. Confirmed: "Syncing blocks 0..99", "Indexed block 0/100".
- [ ] (Kevin) Verify explorer tip matches node + explorer.badcoin.dev when
      rebuild completes

## Notes
- Explorer DB is fully derived from the node → safe to wipe/rebuild (not a real
  database in the irreplaceable sense; node blockchain data is untouched).
- Address balances / rich list / total supply were polluted by the old fork's
  coinbase rewards → only a clean rebuild restores correct aggregates. This is
  why we rebuild rather than surgically delete from the fork height.

## Review

### Code change (done, local)
**File: `badcoin-explorer/src/sync.js`**
- Added `handleReorg(syncStatus, chainHeight)`, called at the top of
  `syncBlocks()` before the forward loop.
- It walks down from the stored tip comparing each height's stored hash to the
  node's `getblockhash`. At the first match (common ancestor) it stops; it then
  deletes all blocks above that height and their transactions, resets
  `lastBlockHeight` to the ancestor, and the normal forward loop re-indexes the
  correct chain.
- Handles edge cases: missing/gap heights (skips down), node-behind (starts at
  min(tip, chainHeight)), and the no-reorg fast path (returns immediately when
  the tip already matches, so normal operation pays only one extra RPC call per
  cycle).
- `node --check` passes.

### Why this is the root-cause fix
The worker previously only moved `lastBlockHeight` forward and skipped any
already-indexed height (`indexBlock` early-returns if the height exists), so a
node chain switch left stale fork blocks permanently in Mongo. Reorg detection
removes that blind spot.

### Remaining (Kevin runs on server — production)
1. Deploy new `src/sync.js`, `pm2 stop badcoin-explorer-sync`.
2. Clean rebuild:
   ```
   mongosh badcoin_explorer --eval '
     db.blocks.deleteMany({});
     db.transactions.deleteMany({});
     db.addresses.deleteMany({});
     db.syncstatuses.deleteMany({});
     db.networkstatuses.deleteMany({});
   '
   pm2 start badcoin-explorer-sync && pm2 logs badcoin-explorer-sync
   ```
   Full re-index ~2-4 hrs for ~1.8M blocks. Safe: explorer DB is derived from
   the node; node blockchain data untouched.
3. Verify: `curl -s http://localhost:3001/api/status` tip == node ==
   explorer.badcoin.dev.

### Node status (resolved this session)
resolventtech node fully resynced and canonical: height 1,836,826, hash
`c38277257bcd8d092fce5475eb76927abbe0775b742b893b22fed90acc6b4383`, verified
byte-for-byte against explorer.badcoin.dev. The only remaining problem was the
explorer's stale DB, addressed above.
