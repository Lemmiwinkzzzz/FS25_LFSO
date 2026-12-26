# LFSO finance

See the [design record](../../../docs/DESIGN_DECISIONS.md) for gameplay rules. The ledger uses integer cents. The menu and field panel show whole currency units. A maximum loan rounds down. Other amounts round to the nearest unit. The exact payoff remains available even when the displayed balance is rounded.

## Loans and credit

- Use initial farm assets and liabilities for the first score. Set the starting loan rate from the initial rating. Do not pay the starting principal twice.
- Calculate credit at month-end. Keep pending events in the farm save. Keep each credit type for the life of the farm.
- Use the same loan durations, rating thresholds and collateral calculation on the client and server. A one-year loan permits monthly and quarterly payments.
- Sort available equipment by resale value and then ID. Selection does not change the order. Only the player changes the relative positions. Verify ownership and values before funding.
- The purchase schedules are available to the ledger tests. The server rejects purchase requests from the loan screen until purchase verification is available.
- A new highest rating unlocks one refinancing opportunity per qualifying loan. A rating drop cancels unused opportunities. Verify the term, payoff, fee, cash and collateral again on acceptance. Retain the loan ID and deduct the fee once.

## Equipment offers

M13 uses a fixed plan, the configured price and the farm rating. Only the finance discount permits a 48-month equipment term. M14 tracks the original financed amount, discount and cumulative principal paid early. Compute the change in the cumulative fee when posting each voluntary payment. Add the remaining fee to the cost of refinancing. Scheduled collection and arrears do not incur the fee. The market preview has no permission to issue a loan or debit cash.

## Payments and recovery

The forecast and the ledger use the same calculation for the next installment. This includes a smaller final payment after an extra payment. Collect complete installments in date order. Retry each month. Keep the original due date after a partial payment. After the third monthly retry, freeze unpaid default debt. Allow the full next month for payment before recovery.

Use the confirmed equipment resale value. Do not credit cargo. Stop after clearing the debt. Release unused collateral and return excess proceeds. Keep a shortfall at zero interest. A failed removal stops the sequence for that month. A confirmed missing ID yields zero proceeds. Exclude carriers with unsupported animal or object storage from new collateral.

The game adapter uses vehicle deletion for driver exit, AI shutdown and detachment. Test these operations with connected clients, passengers, attached tools, filled equipment and farm changes before release. The simulated vehicle checks do not verify engine cleanup.

## Credit report and loan screens

CR02 and U25 use a saved copy of the last score inputs. The server sends the report on request. The client calculates point labels from those inputs. A new view clears the cached report. Version 3 stores pending events separately from the posted history. With a server year, period and latitude, the statement uses calendar months. The calendar conversion assumes period 1 starts in March in the north and September in the south. Verify the calendar in FS25. Without an initial calendar, show relative dates and a finance year. On conversion, map the retained entries to calendar months and put earlier changes in Carryover. Each new year retains only the prior closing history value. An explicit adjustment records the effect of a history limit.

U07 and U09 allow an amount before collateral. The controller keypad can save an uncovered loan amount as a draft. It blocks a payment above the available cash or payoff. The server checks every payment again. U10 uses the same list for new loans and refinancing. The item sequence changes only on a move. A farm update retains the draft, focus and manual order for eligible equipment by its permanent ID. Newly eligible rows go at the end. A farm change or loss of access clears the view.

A cash change invalidates the reviewed balance. Before funding, refinancing or payment, compare the current farm cash with the server record. Require a new review after a change. Do not resubmit a transaction automatically.

U20 and U24 put Back in focus when the confirmation opens. U26 displays the cargo warning first. A pending repossession requires a full payoff. U08 puts default information first in the overview message bar.
