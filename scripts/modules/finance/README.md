# LFSO finance

See the [design record](../../../docs/DESIGN_DECISIONS.md) for gameplay rules. Use integer cents in the ledger. Check currency display and collection in the game before release.

## Loans and credit

- Use initial farm assets and liabilities for the first score. Set the starting loan rate from the initial rating. Do not pay the starting principal twice.
- Calculate credit at month-end. Keep pending events in the farm save. Keep each credit type for the life of the farm.
- Use the same loan durations, rating thresholds and collateral calculation on the client and server. A one-year loan permits monthly and quarterly payments.
- Sort available equipment by resale value and then ID. Selection does not change the order. Only the player changes the relative positions. Verify ownership and values before funding.
- The purchase schedules are available to the ledger tests. The server rejects purchase requests from the loan screen until purchase verification is available.
- A new highest rating unlocks one refinancing opportunity per qualifying loan. A rating drop cancels unused opportunities. Verify the term, payoff, fee, cash and collateral again on acceptance. Retain the loan ID and deduct the fee once.

## Payments and recovery

Collect complete installments in date order. Retry each month. Keep the original due date after a partial payment. After the third monthly retry, freeze unpaid default debt. Allow the full next month for payment before recovery.

Use the confirmed equipment resale value. Do not credit cargo. Stop after clearing the debt. Release unused collateral and return excess proceeds. Keep a shortfall at zero interest. A failed removal stops the sequence for that month. A confirmed missing ID yields zero proceeds. Exclude carriers with unsupported animal or object storage from new collateral.

The game adapter uses vehicle deletion for driver exit, AI shutdown and detachment. Test these operations with connected clients, passengers, attached tools, filled equipment and farm changes before release. The simulated vehicle checks do not verify engine cleanup.
