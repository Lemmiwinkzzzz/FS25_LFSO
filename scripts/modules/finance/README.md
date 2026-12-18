# LFSO Economy and Finance

> **[Current LFSO design decisions](../../../docs/DESIGN_DECISIONS.md)** — Use the finance rules in the master record. K01 excludes land seizure. O07 lists proposed functions that still need approval. The scope below is historical.

This module must operate with only the LFSO core active alongside it.

## Planned functions

- Finance equipment, buildings, land, repairs and paint work.
- Lease equipment and land. Manage renewals, returns and purchases.
- Manage cash loans, collateral, trade-ins, down payments and cash back.
- Calculate interest on debt and positive bank balances. Adjust land prices for game difficulty.
- Track credit, payment history, outstanding balances and missed payments.
- Support early repayment, repossession and land seizure.

## Verification

Compare each offer with the agreement that the server records. Check the amount, term, interest and payment schedule. Count each debt once.

Test simultaneous requests from the same farm and from separate farms. Verify that each accepted transaction changes the correct farm balance once. Check balances after a reconnect and a savegame reload.

Measure processing time and network traffic at the end of a payment period. Repeat with more active agreements. Record the results in the [test record](../../../qa/verification.md).
