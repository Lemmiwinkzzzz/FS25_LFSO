# LFSO 0.3.0.0 verification

The automated checks use Lua with a simulated game interface. No in-game acceptance result is available.

| Feature | Automated coverage | In-game evidence required |
| --- | --- | --- |
| Credit | 120 starting cases, scheduled payments and deferred credit | Check initial property timing, score agreement and server time at month-end. |
| Lending | 265 valid schedules across four loan types. Five annual one-year cases rejected. Purchase payout blocked. | Verify money display, loan replacement, ownership and quote time. |
| Refinancing | Rating high, expiration, changed price, insufficient fee, two managers, duplicate acceptance and reload | Verify actual cash posting, collateral changes, stale offers, response time and month-end cost. |
| Default | Monthly retries, final payment, full warning month, escrow payoff, sale order, incomplete inventory, missing IDs, failed removal, surplus and shortfall | Measure server and client cost. Verify that only eligible property leaves the farm. |
| Multiplayer | Simulated host, remote manager, repeat request, permission loss and dedicated restart | Verify late joins, farm changes, actual event sizes, permissions and simultaneous actions. |
| Save | Round trip, corrupt record, restart and first-use conversion | Check save duration, XML handling, restarts and interrupted saves. |
| Menu | Simulated first position, page order, navigation, remote updates, rebind, denial, late reply, cleanup and dedicated startup. No extra requests during 120 draws. | Confirm first position, icon, tab switching, mouse and controller focus, pause behavior, frame time and traffic. |
| Panel | Navigation, quote and acceptance through simulated input | Check layout, translations, resolution, key conflicts and frame time. |

## Ledger benchmark

Nine alternating runs of the same 100 farms over 60 months gave median CPU times of 11.83 ms for 0.2.1.0 and 10.94 ms for 0.3.0.0. These times cover the local Lua ledger only. They exclude game events, inventory, rendering and network traffic. Repeat with the target hardware and game saves.

## Release checks

Use the [core test procedure](core.md) for each change. Record the build, game version, hardware, map, farm and client counts and session duration. Use the same save without LFSO as the baseline. Set measurement limits before the run. Record average and peak results separately.

- Check idle sessions for zero periodic LFSO network messages and zero per-frame asset scans.
- Measure client frame time, server update time, CPU use, peak memory and memory growth.
- Measure bytes per connection and per transaction. Repeat with more assets and agreements.
- Compare save and load time, month-end processing and repeated joins. Confirm that handler counts return to baseline.

All live checks are pending. Do not mark a feature ready for release without multiplayer and performance results.
