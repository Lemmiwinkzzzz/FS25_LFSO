# LFSO design decisions

**Lemmi's Farm Systems Overhaul · Farming Simulator 25 · PC**

This is the master record for LFSO. Read it before planning, changing or testing a feature. If an older proposal differs, use the approved decisions here. The [project overview](../README.md) describes the repository build. The [verification record](../qa/verification.md) covers test results.

**Loan terms** — Use the [approved schedules](#loan-terms) for new loans. For refinancing, apply [R06](#refinancing) to the original loan type. Implementation and in-game checks remain pending.

[Project](#project) · [Core](#core) · [First use](#first-use) · [Loans](#loan-terms) · [Credit](#credit) · [Collateral](#collateral) · [Payments](#payments-and-default) · [Refinancing](#refinancing) · [Interface](#interface) · [Equipment market](#equipment-market) · [Checks](#verification) · [Open items](#open-items) · [History](#decision-history)

## How to maintain this record

| Status | Meaning |
| --- | --- |
| Approved | The design decision applies. Implementation and test results require separate evidence. |
| Provisional | A working value, example or technical proposal. Confirm it before treating it as a final rule. |
| Open | A value, scope or behavior still needs a decision or verification. |
| Superseded | A later decision replaced the earlier choice. Use the replacement. |

1. Find the affected decision ID. Check related rules, open items and the last change in Git history.
2. For a decision, present three choices labeled A, B and C. Check FS25 feasibility before recommending a choice. Identify assumptions.
3. On approval, update this file in the same change. Record the rule in words, its scope and any exceptions. A letter alone is insufficient.
4. Keep IDs stable. Add a new ID for a new rule. When a rule changes, update its current text and record the previous rule and its replacement in [Decision history](#decision-history).
5. Update affected examples, open items, test cases and links. Refer to the IDs in implementation and verification records. Use Git history for the author, date and exact change.
6. Keep this file in the repository. Exclude it from `FS25_LFSO.zip`. Approval of a design does not authorize implementation.

## Project

**Approved**

| ID | Decision |
| --- | --- |
| P01 | Use the name **Lemmi's Farm Systems Overhaul** and the abbreviation **LFSO**. Supply one game download. |
| P02 | Use a core and separate internal modules. All included modules run together whenever LFSO is enabled. No individual module switches. |
| P03 | Start with the core and **Economy and Finance**. Combine **Equipment Maintenance and the Used Market** in one module. Equipment condition and resale belong together. |
| P04 | Replace the corresponding standard game systems. Prevent duplicate balances, charges and events. Retain the new-game starting loan choice as specified in S02. |
| P05 | Keep the design simple. Add realism when it supports a useful player decision. Require separate approval for new scope. |
| P06 | Create original logic, interfaces, text and artwork. Obtain explicit approval before any reuse. Keep LFSO independent. Limit public project and author references to LFSO and Lemmiwinkzzzz. Do not add a repository agent instruction file. |
| P07 | Provide for settings in the design. The approved player settings list is empty. Each addition needs explicit approval. Agreement terms are choices for a transaction. |
| P08 | Full multiplayer support and acceptable performance are mandatory for every feature and change. Apply [Verification](#verification) throughout development. |
| P09 | Review and update the [README](../README.md) for every public release. Describe the full scope of LFSO and identify the systems in the release. Keep the in-game description in sync. Follow the [release checks](../qa/verification.md#release-checks). |

## Core

**Approved** — C01. The core connects modules. Each module owns its gameplay rules, records and controls. The core supplies no independent gameplay. Keep farm data separate.

**Technical design** — C02–C06 describe the planned implementation of P08. Verify the actual behavior in FS25.

| ID | Requirement |
| --- | --- |
| C02 | Use stable module and farm IDs. Check record versions and required services before startup. Connect modules in a fixed order. Stop in reverse order. Release handlers and session data. Prevent partial startup and partial writes. |
| C03 | The server controls money, agreements, credit, ownership and pledges. Resolve each request to the correct farm. Check permissions, session and current data before applying it. Farm managers authorize financial transactions. Apply an accepted transaction once. |
| C04 | Synchronize permitted data before enabling controls. Reject duplicate or stale requests. Refresh affected views after changes, reconnects and missed updates. Clear restricted data on farm changes or loss of permission. A dedicated server runs without a display. |
| C05 | Save versioned records, pending credit events and the last processed month. Preserve the last valid data if a read or write fails. Never treat corrupt data as a new farm. Protect against duplicate resets and duplicate month-end processing. |
| C06 | Use events. Avoid per-frame asset scans, idle network polling and data requests during drawing. Limit work to affected farms and records. Release resources when a view or session closes. |

## First use

**Approved**

| ID | Situation | Required result |
| --- | --- | --- |
| S01 | First use in an existing save | Start with a clean finance record. Clear prior standard loan debt. Treat existing leased equipment as owned. Preserve farm cash and property. Do not import old loan or lease agreements. |
| S02 | New farm with a starting loan | Use the selected starting debt as one LFSO cash loan. Preserve the starting cash. Do not credit the loan amount twice. Stop standard loan charges. |
| S03 | New farm without a starting loan | Create no debt. Give no credit mix points for a loan that does not exist. |
| S04 | Initial credit | Wait for the starting farm, cash, property, equipment and debt to finish loading. Calculate the initial score once using all five factors in CR03. Use the actual starting debt and total farm assets for the debt-to-asset ratio. Count a starting loan in the cash credit category. Its successful payments build credit. |
| S05 | Reload or reconnect | Restore the saved state. Do not repeat initialization, grant cash again or recreate an agreement. |
| S06 | Starting loan terms (option C) | Count the starting principal, the cash credit type and one recent agreement in S04. Use the initial rating to select the fixed annual rate from CR09. Calculate monthly payments over 5 years (60 months). The first payment is due the next month. No collateral is required at the start. Later credit changes do not change this rate. Apply R07 if the player refinances. |

## Loan terms

**Approved**

| ID | Common rule |
| --- | --- |
| L01 | Separate cash borrowing from purchase financing. Do not ask for a loan purpose or purchase budget on the cash loan screen. |
| L02 | Use a fixed annual interest rate for each agreement. Credit affects the rate offered on a new agreement. An existing rate stays fixed until the agreement ends. |
| L03 | The loan type determines its available terms. The player selects a permitted term and a payment frequency for the agreement. |
| L04 | Standard loans and special rate offers have no early repayment fee. Apply M14 only to financed price discounts. Distinguish a payment, a full payoff and a refinancing fee. |
| L05 | Give the player an estimate and a separate review before acceptance. Show the cash effect, cost, payment dates, frequency, payment amount and collateral. Recheck the offer on the server before committing it. |

**Approved — L06.** Use the following standard terms for new loans and refinancing. Store durations in months. A starting loan keeps its initial terms until it is refinanced.

| Loan type | Scope | Years | Months |
| --- | --- | --- | --- |
| Cash | Cash borrowing and starting loan refinancing | 1, 2, 3, 5 | 12, 24, 36, 60 |
| Equipment | Vehicles and equipment | 2, 3, 5, 7 | 24, 36, 60, 84 |
| Land | Farmland purchase | 5, 7, 10, 15, 20 | 60, 84, 120, 180, 240 |
| Building | Building purchase | 3, 5, 7, 10, 15 | 36, 60, 84, 120, 180 |

**Technical proposal** — Keep one agreement for its full term. Accept up to three decimal digits in the month field of a quote request. Use one term table for the menu and server. Validate the type and duration on the server at quotation and acceptance. A three-digit field can represent 999. The longest permitted term is 240 months, for land only. Keep the payment interval and message size limits unchanged.

**Approved — L07.** For new loans and refinancing, offer monthly and quarterly payments for all terms in L06. Offer annual payments only for terms of 2 years or more. Each agreement must have at least two scheduled payments when the player accepts it. This rule does not restrict early repayment under L04. For refinancing, use the new term allowed by R06. Starting loans keep monthly payments under S06 until refinancing.

**L08 — Payment dates and amounts.** The first payment falls one payment interval after acceptance. Use equal scheduled payments. Adjust the final payment to clear the remaining principal and interest. Apply this rule to replacement agreements. Preserve S06 for the starting loan.

**L09 — Initial scope.** Implement the core, cash loans, credit, collateral, payments, default and refinancing first. Keep the approved equipment, land and building terms. Require a verified purchase before treating a payment as purchase financing. Do not issue unrestricted purchase funds based on a player-entered purpose or price. The purchase price less the amount financed is the cash contribution. Set no additional percentage minimum. Keep the optional products in O07 outside this build.

## Credit

**Approved**

| ID | Decision |
| --- | --- |
| CR01 | Use a farm score from 300 to 850. Display the score out of 850, a color and a text rating. Use the score calculated under S04 to assign the starting rating. Do not force a starting rating or apply a separate starting score limit. |
| CR02 | After S04, record credit events during the month. Process payments, apply events and update the score once at month-end. Preserve pending events across saves. Use the last completed score between updates. |
| CR03 | Use five factors. Payment history, debt-to-asset ratio, credit history length, credit mix and recent agreements all contribute. |
| CR04 | Initialize the farm with 3 years of credit history already earned. Count all months on the same scale from 0 to 10 years. Give full credit for length at 10 years. |
| CR05 | Count cash, equipment, land and building agreements as separate types. A vehicle belongs to equipment. Count each type once for the life of the farm. The farm keeps its points after repayment. One of each type gives the maximum mix. Repeated agreements of the same type do not increase diversity. |
| CR06 | Use a lenient decline for recent borrowing. One agreement receives 100% for this factor. Additional agreements initially reduce the factor to 90%, then 80%. R08 covers refinancing. |
| CR07 | Show how the score affects new rates and the collateral limit. Show other relevant effects as features are added. Keep each explanation close to the affected value. |

### Credit calculation

**Approved — CR08.** Retain the five factor weights and calculation methods below. Use the farm's initialized values under S04 and the latest completed score under CR02.

| Factor | Weight | Method |
| --- | --- | --- |
| Payment history | 40% | Start at 50. Add one point per month covered by a timely payment. Add 2 for normal completion. Subtract 10 per missed due date and 20 more at default. Limit the factor to 0–100. |
| Debt-to-asset ratio | 30% | Divide total debt by total asset value. Use the debt-to-asset ratio curve below. Count each asset and each debt once. |
| History length | 15% | Divide credited months by 120. Limit the result to 100%. |
| Credit mix | 5% | Add 25 percentage points per distinct type. Keep each type after repayment. |
| Recent agreements | 10% | Count agreements opened in the last 12 months. Zero or one gives 100%. Deduct 10 points each for agreements 2–6, then 5 each, down to zero. |

For debt-to-asset ratios of 0.00, 0.10, 0.20, 0.30, 0.40, 0.50, 0.60, 0.70, 0.80, 0.90 and 1.00 or more, the factor values are 100, 100, 95, 85, 75, 60, 45, 30, 15, 5 and 0. Interpolate between points. Use zero for debt with no positive assets.

Multiply each factor on a 0–100 scale by its weight. Add the results. Multiply the sum by 5.5, add 300 and round to the nearest integer.

### Lending rules

**Approved — CR09.** Use the same rating for the annual interest rate and the collateral limit on new loans and refinancing. Apply the limit to the combined resale value of eligible selected equipment under K03. Each increase in rating adds five percentage points to the limit. Keep the agreed rate on existing loans under L02. Use the same rates for starting loans under S06. The collateral limit applies to a starting loan only when the player refinances.

| Score | Rating | Annual interest rate | Collateral limit |
| --- | --- | --- | --- |
| 300–579 | Poor | 8% | 75% |
| 580–669 | Fair | 7% | 80% |
| 670–739 | Good | 6% | 85% |
| 740–799 | Very good | 5% | 90% |
| 800–850 | Exceptional | 4% | 95% |

For the working asset calculation, include cash, owned farmland, buildings and saleable owned equipment. Exclude leased property, goods in storage and livestock.

For $100,000 of eligible equipment, a score of 678 gives a 6% rate and $85,000 in collateral. A score of 740 gives a 5% rate and $90,000 in collateral.

## Collateral

**Approved**

| ID | Decision |
| --- | --- |
| K01 | For the first implementation, only eligible owned vehicles and equipment can secure a loan or be repossessed. Exclude land, buildings, livestock and stored goods. A land or building loan still uses eligible equipment as collateral. |
| K02 | Include buildings in the value of owned farmland for farm valuation. Count a building once. Never repossess a building separately. Parcel boundaries and equipment security are separate issues. |
| K03 | Add the resale values of selected items. Apply the collateral limit in CR09. Keep full resale value, adjusted collateral value and loan principal distinct. |
| K04 | Show the item count and **Max Available Loan** on the cash loan form. On Select collateral, show **Collateral value** and **Loan amount** under U10. With no selection, show the capacity label and a dash in amber on each screen. Disable **Review loan**. Show the sale value and percentage in the collateral summary. Round the displayed collateral value to the nearest whole unit. Round the maximum cash loan down. Apply the exact limit to the loan. |
| K05 | Show the excess collateral warning only if the player can remove at least one selected item and the remaining adjusted collateral value still equals or exceeds the loan amount. Apply K03 to the remaining items. Show the difference between the full selection’s adjusted value and the loan amount. Keep all items selected and allow acceptance. Use one general statement. Omit item-specific advice. |

**K06 — Collateral checks.** — Check ownership, identity, eligibility, resale value and other pledges at acceptance. An item may secure only one agreement at a time. Block its sale or trade while pledged. Release it on payoff. Use full resale value for farm assets. Use the credit percentage only for collateral. Depreciation does not change an accepted loan.

**Example** — Eight items have a combined resale value of $297,252. At a score of 678, apply 85%. With whole-dollar display, the collateral value is $252,664. For a $50,000 loan, show “The collateral value exceeds the loan by $202,664.”

## Payments and default

**Approved** — D01. Process scheduled payments at month-end on the selected payment dates. Insufficient funds can lead to missed payments, overdue debt and default. Allow catch-up, extra payments and full payoff. Limit repossession to K01. Keep an unpaid balance after recovery at zero interest.

**Approved — D02.** For each loan, collect complete installments in order of due date, oldest first. Apply this rule to scheduled collection and monthly retries. If the available cash cannot clear the next installment, stop automatic collection for that loan. Leave the remaining cash available to the farm. Keep manual payments available under D07.

**Example.** The farm has $1,500. One installment of $1,000 is overdue and another $1,000 is due today. Collect the overdue $1,000. The farm keeps $500. The new $1,000 installment becomes overdue.

**Approved — D04.** Use the original due date of the oldest unpaid installment to set the default deadline. The loan enters default at the end of the third month after that due date if any part of that installment remains unpaid after the final collection attempt. Apply this rule to monthly, quarterly and annual payments.

When a payment clears an installment, use the original due date of the next oldest unpaid installment. A partial payment leaves that installment’s deadline unchanged. Clear the deadline when no installments are overdue. Under CR08, count missed payments only on scheduled due dates. Apply the default penalty once.

**Example.** The farm misses the January and February payments. The initial deadline is the end of April. In March, the farm pays the January installment in full. February is now the oldest unpaid installment. Its deadline is the end of May.

**Approved — D07.** At each month-end after a missed payment, the server attempts to collect the unpaid overdue amount automatically. Include the month-end when the next payment is due. Make the final attempt before the D04 default check. Allow manual payments throughout this period. Check the remaining overdue amount after any manual payment. Collect each amount only once. A retry does not change the payment schedule or cause an extra credit penalty. After collection, apply D04 to the oldest installment still overdue.

**Example.** If the farm misses an annual payment at the end of January, retry at the end of February, March and April while the amount remains overdue. If the April attempt clears the overdue amount, the loan stays current. Otherwise, the loan enters default at the end of April.

**Approved — D08. Collateral sale order.** Use only the numbered order that the player confirms. For a new loan, start with no selection and list equipment by resale value, lowest first. The player selects the collateral. If the player leaves the rows in place, the selected items keep their initial price order. Read selected rows from top to bottom. Skip unselected rows. The time of selection does not affect the sequence. Apply K03 only to borrowing.

Allow the player to change the sale order during loan creation on U10, including before the first loan review. Use the same control for refinancing. Allow an authorized player to change the order from Loan details (U22) until default. Changing the order alone must preserve the collateral and loan terms.

At default, the server locks the last confirmed order. At the D09 deadline, the server sells the selected items in that order without waiting for a player. Changes in resale value or debt must never change the saved order. Apply each sale's confirmed proceeds before selling another item. Stop when the debt is paid or no collateral remains. Return surplus proceeds to the farm. Release the remaining collateral when the debt is paid. Apply D01 to any shortfall.

**Approved — D09. Escrow and repossession notice.** When a default triggers a collateral sale, place the affected collateral in escrow. Alert the farm to the pending repossession. Identify the loan, equipment and deadline. Give the farm the full following game month to prepare the equipment. Keep the default date and the credit penalty under D04. Do not sell the equipment at the time of the notice.

At the end of the following game month, the server enforces repossession under D08 if the loan remains unpaid under D10. A driver, an active worker, an attachment or a load does not postpone the deadline or change the sale order. No player confirmation is required. Apply K01. Keep equipment outside the loan's collateral separate. Apply sale proceeds only once.

**Example.** A January installment remains unpaid after the final collection attempt at the end of April. The loan enters default and the farm receives the notice at the end of April. The farm has May to prepare the equipment. Repossession takes place at the end of May.

**Approved — D10. Payments during escrow (option B).** Accept only full payment of the outstanding loan balance during D09 escrow. Reject partial payments. If the server accepts full payment before repossession, close the loan, cancel the pending sale and release all collateral. Keep the default on the payment history and retain its credit penalty. Do not apply the penalty again. A preview, cancellation or failed payment leaves the deadline and collateral unchanged.

The server must check the loan status, balance, farm funds and permissions at confirmation. If payment and repossession requests coincide, process only one outcome. Never debit the farm for payoff and sell the same collateral for the same debt.

**Approved — D11. Cargo at repossession (option A).** The farm has the full following game month under D09 to unload its equipment. When the server repossesses an item, the farm loses any cargo still on that item without compensation. Exclude cargo value from estimated and actual sale proceeds. Do not pay the farm or reduce the debt for cargo. Preserve cargo on equipment that the farm keeps, including collateral released under D08 or D10.

**Payment and recovery defaults**

Calculate interest on the unpaid principal. Keep unbilled interest until the next due date or payoff. Charge no separate late fee. Show overdue debt separately from the next scheduled amount.

| ID | Event | Result |
| --- | --- | --- |
| D03 | Payment received | Apply funds to the oldest installment first. Within each installment pay billed interest before principal. Apply any extra payment to principal. Avoid interest on overdue interest. Reduce the remaining term after an extra payment. Include accrued interest in a full payoff. |
| D05 | Default | Stop scheduled collection and freeze interest. Apply D08 and D09. Never take equipment outside the loan’s collateral. |
| D06 | Settlement | Allow manual payment of any shortfall. Block new borrowing while default debt remains. |

**D12 — Failed recovery.** Give no credit for an unsuccessful sale. If the server confirms that a unique equipment ID is absent from the complete fleet, remove that ID from the recovery list with zero proceeds. Continue in the saved order. If the server cannot confirm removal or identity, retain the item and the balance. Stop the sequence and retry at the next month-end. Keep the original deadline. Do not repeat a sale, credit, default penalty or interest charge. A technical failure does not grant another warning month. D09 still applies to equipment in use.

## Refinancing

**Approved** — Apply the eligibility rules independently to each loan. The player chooses when to use an opportunity. R10 specifies the transaction checks that follow from these rules.

| ID | Decision |
| --- | --- |
| R01 | Record the highest credit rating reached during the life of each loan. Start with the rating at origination. For a starting loan, use the initial farm rating from S04. |
| R02 | At month-end, a rating above the loan's previous highest rating unlocks one opportunity. Update the highest rating. A score change within a rating unlocks nothing. Never accumulate unused opportunities. |
| R03 | A rating decrease revokes unused opportunities. Keep each highest rating. Returning to it does not restore eligibility. A higher rating is required. Carry this rule through the replacement agreement. |
| R04 | The selected loan must be current. Overdue payments on another loan alone do not prevent refinancing. Existing default restrictions still apply. Do not consume eligibility on a preview, cancellation or failed transaction. |
| R05 | Use the outstanding balance including accrued interest once as the replacement principal. Charge **$1,000 plus 2% of the outstanding balance** in cash at acceptance. Do not add the fee to the loan. Insufficient cash prevents acceptance. |
| R06 | Retain the loan type. Allow a different term and payment frequency. Offer only the standard terms for that type up to and including **remaining months + 24 months**. If none fit, disable refinancing. Do not round the limit up or create a custom term. |
| R07 | Reassess all collateral under current lending rules. Allow additions, removals and substitutions. Starting loans must meet the same collateral requirements. Use the current credit rating for the replacement rate and collateral limit. Release items removed from the pledge only when the transaction succeeds. |
| R08 | Count the replacement as one new credit agreement. Retain payment history. Award no completion bonus for the loan it replaces. Apply credit effects at month-end. Warn that the score may decrease. |
| R09 | Check offers on a qualifying rating increase. Notify the player of potential savings in Finance. Compare remaining scheduled costs with the new payments and cash fee. Let the player decide whether the change is worthwhile. Do not automatically refinance or require continuous checks. |
| R10 | On acceptance, consume the selected loan's opportunity only. Settle the old debt, replace the agreement, transfer pledges and deduct the fee once. The farm receives no second cash payout. Keep the previous state if validation fails. |

### Refinancing checks

| Case | Expected result |
| --- | --- |
| Five existing loans reach a new rating high | Each has one opportunity. After two successful transactions, three remain. |
| Another new high follows | Each of the five can have one opportunity. No loan has two. |
| Rating falls and later recovers to the previous high | No unused opportunity survives. Recovery alone unlocks nothing. |
| Six months remain | The maximum is 30 months. Cash allows 1 or 2 years. Equipment allows 2 years. Building and land loans have no eligible term. |
| Land loan with 35 or 36 months left | At 35 months, the maximum is 59 months. No term fits. At 36 months, the 60-month term becomes available. |
| Balance is $50,000 including accrued interest | The new principal is $50,000. The cash fee is $2,000. |
| Two managers accept the same offer | Only one replacement, one fee and one new credit event can occur. Recheck the current farm records before acceptance. |

## Interface

**Approved** — Present original visual proposals for approval before implementation. Use inline PNG previews in the landscape game layout. Keep the interface at the game aspect ratio when viewed on a phone.

### Shared behavior

| ID | Decision |
| --- | --- |
| U01 | Put LFSO first in the in-game menu. Preserve the relative order of the other pages. Use consistent navigation, terminology, typography, capitalization, alignment, color and control symbols. Use **Collateral** in all player-facing loan labels and messages. |
| U02 | Use native FS25 scaling and resolution adaptation. Keep related figures together. Align numeric values. Give status a text label and a recognizable symbol or color. Maintain visible focus and consistent confirmation actions. |
| U03 | Support the full interface with a controller, keyboard and mouse. Display the relevant input symbols. Use recognizable left-stick and D-pad shapes, including directional cues. LFSO draws all navigation hints and actions in one row at the bottom right of every screen. Use the FS25 menu label size, font weight and control symbol dimensions for the current resolution and UI scale. Keep the LFSO symbols. Use uppercase action labels and thin dividers. Center the labels and symbols in the game footer. Use equal gaps. Reduce gaps before reducing sizes if the row cannot fit. Remove the backgrounds and outlines around individual actions in this row. Keep the mouse targets. Underline the confirmation action that has focus. Keep the Message Bar separate. Hide the native action row only while the LFSO tab is open. Restore the previous state on exit. |
| U04 | Keep the **Message Bar** above the controls on finance pages and inside confirmation dialogs. Use a short summary of the page or selected field with the information symbol. Put urgent messages before summaries. Keep summaries accessible and count every page. A single page needs no selector. With several pages, show the position and total. Move focus to the selector with the left stick. Use D-pad left or right to cycle. A focus change can update the summary or select an existing page. Only an action or a data change can change the count. Keep the controls and other fields stationary. Center the symbol, title, text and counter vertically. Use a common height and two lines. Cycle longer text in pairs of lines. Do not advance between pages automatically. Keep the separate keypad information row under U07. |
| U05 | **Option A.** Show money in whole currency units in all finance views. Round amounts to the nearest unit. Round a maximum available loan down. Keep cents in calculations, server checks, saved balances and payments. Keep the U25 point and ratio formats. |
| U06 | Separate editing, review and acceptance. Return to the previous view on cancellation. Closing a screen must not accept an offer. Keep controller focus safe when an action becomes unavailable. |

**U05 example.** The combined resale value is $14,650.67. The display shows $14,651. At 80% the limit is $11,720.53. The maximum whole loan is $11,720. Calculate from the combined exact values before rounding. The displayed rows can differ from the displayed total by a unit. Use **Use payoff amount** to pay the exact balance. A manually entered amount remains the amount typed.

### Control reference

| Controller | Keyboard | Function |
| --- | --- | --- |
| Left stick in four directions | Tab / Shift+Tab between fields, Up / Down between vertically aligned fields | Move focus to the adjacent field in the direction of the stick. Keyboard Tab follows field order. |
| D-pad left or right | Left / Right | Change the value or message in the highlighted field |
| D-pad up or down | Up / Down in a list | Navigate or scroll within the highlighted list or history |
| A | Enter | Activate an action, open details or open the keypad for a highlighted numeric field |
| Y | Ctrl+Enter | Primary action |
| X | Space | Secondary action |
| B | Esc | Cancel a dialog or return one level. Return from Loans or Credit report to Overview. Close the menu from Overview. |
| LT / RT | Q / E | Move one LFSO tab per press. In Select collateral or Collateral sale order, move the highlighted item one row. Release the trigger before the next move. |

**Directional focus, revised option A.** Apply this rule across LFSO. Move the left stick up, down, left or right to highlight the nearest available field in that direction on the screen. For example, right moves to the field immediately to the right. If there is no such field, keep focus in place. Skip hidden, disabled and read-only controls. Do not wrap focus to another row or follow the tab order with the stick.

**Field changes.** Highlighting a field selects it immediately. Use the D-pad inside that field without pressing A. Treat a selector and its arrows as one field. Each change takes effect immediately in the current form and remains set when focus moves away. Update the control hint to match the highlighted field. Moving focus must never change a value or submit a transaction. Use U06 for review and acceptance.

**Lists and messages.** Treat each scrollable list as one field. Use D-pad up and down to move through its entries and scroll at the visible edge. Keep focus in the list at the first and last entries. Use the stick to leave the list. Preserve the selected entry and scroll position when reading messages. Apply the same rule to loan history and payment history. With the keyboard, Tab and Shift+Tab can leave a list. Keep mouse controls available.

**U07 — Shared keypad.** Use the same keypad for controller entry in numeric fields. Keyboard users type directly. Apply the same validation rules to both methods. **Accept** updates the field only. **Cancel** restores the previous value. Keep one fixed information row below the amount. Change its label and value for the active field. Omit the horizontal help bar. Keep all controls in place when validity changes. Do not display the amount over the limit.

- **Cash loan (U09).** Show **Max Available Loan**. With no collateral selected, show the label and dash in amber under K04. If the requested amount exceeds the adjusted collateral value, show the label and maximum in red. In both cases, allow **Accept** to save an otherwise valid draft. Keep **Review loan** disabled until the selection covers the amount. Preserve the selection and sale order.
- **Payment (U23).** Show **Full payoff amount**. If the payment exceeds that amount, show the label and value in red. Disable **Accept** if the payment exceeds the full payoff amount or available cash. Apply D10 and U26 during escrow.

**Keypad controls.** Use the U03 row in this order. D-pad Move · A Enter digit · X Backspace · Y Accept · B Cancel.

### Screen decisions

| ID | Screen | Approved behavior |
| --- | --- | --- |
| U08 | Finance overview | Show available cash, cash after payments, total loan balance, payments due and borrowing capacity. When a loan is in default, show **Loan in default** first in the U04 Message Bar on each visit and when a new default occurs. Identify the loan and the action required. For a pending repossession, include the full payoff amount and deadline. Allow the player to cycle through the other messages. Do not add a separate default banner or tab indicator. For overdue payments without a default, use a red overdue bar. In the same position, show a green current status only when there is no overdue payment or default. Display the score without a border. Keep the gauge read-only. Omit the arrow, focus and click target. Open Credit report with its tab or a trigger. Include its rating, color and maximum of 850. Explain relevant credit effects in context. |
| U09 | Cash loan | Allow either entry order. The player can enter a loan amount first or select collateral first. Keep the amount when the selection changes. Keep the selection and sale order when the amount changes. Enable **Review loan** only when the amount is valid and the adjusted collateral value covers it. Apply L05 at acceptance. Put editable settings on the left and the current estimate on the right. Use a selector for the term. Omit the table of competing loan offers and separate term buttons. Connect the credit score to the interest rate. Use K04 for the bottom summary. |
| U10 | Select collateral | Open the same screen from New cash loan (U09) and Refinance loan (U16). Use the same layout, labels, selection controls and navigation. Apply R07 when refinancing. Show eligible equipment, selection state and resale values. Use the brand followed by the equipment name in the existing name column. Apply this rule to all equipment lists. If the brand is unavailable, show the model alone. Show the item count, combined resale value, credit effect, percentage and resulting value. Explain the limit. Show the numbered sale order under D08. Omit the mode selector. Keep the layout stable as the count changes. |
| U11 | Review cash loan, layout D | Show available cash + loan amount = cash after loan. Align three sections below it. Group payment dates, frequency and payment amount together. Group rate, total interest, early repayment fee and total repayment together. Summarize collateral as in K04. Show credit effects next to the relevant values. |
| U12 | Review messages | Keep one Message Bar. Use K05 for excess collateral. Show default risk and collateral restrictions when applicable. Put the message control, Accept loan and Back in the control row. |
| U13 | Loans, layout A | Order loans from oldest to newest. Show up to five before scrolling. Keep the headings fixed. Use the D-pad to highlight a loan within the list. Press A to open its details. Show the loan type and ID, frequency, next due date, annual rate, next payment and balance. Omit the generic reminder that rates are fixed. |
| U14 | Loan details and refinancing | Show the selected loan and its refinancing options. Allow changes to the sale order under D08 before default, including when refinancing is unavailable. Apply R01–R10. Explain why an action is unavailable. Show the cash fee, replacement terms and credit consequence before acceptance. Use U16–U18 for refinancing settings. Use the U20 confirmation dialog for the final review. Use U22 for the Loan details layout and eligibility states. |

**U15 — Credit notice.** On confirmation, explain that refinancing preserves payment history and can reduce the score at month-end. Omit the reminder that it counts as a new agreement. Do not predict a specific point loss. Show this message first in the U20 confirmation dialog.

**U19 — Durations.** Show elapsed and remaining time as whole years followed by remaining months. Omit zero years for durations below a year. Omit zero months for exact years. Use 0 months for zero elapsed or remaining time. Display 50 months as 4 years 2 months. Keep loan terms, credit age, time saved and relative dates consistent. Leave calendar dates and payment counts unchanged.

**U19 — Loan summary bars.** On U09, U16, U22 and U23, use four columns. Size each column to fit its content. Align each label and value to the left with the same padding from the column edge. Reserve enough space to keep the dividers in place when the term or payment frequency changes. On U16, use smaller text for the signed payment change and leave a gap to the right of the new payment amount before the change.

### Refinancing settings

**U16 — Refinance loan, layout C.** Identify the selected loan by type and ID. Show the current payment, new payment, **Net Loan Cost** and **Cash after refinancing** across the top. Deduct the R05 cash fee once when calculating the cash balance. Keep both payment amounts white. Show the signed change beside the new payment.

- On the left, show how the credit score affects the new rate. Allow changes to the term and payment frequency. Show **Collateral value** below the selected item count. Apply the current credit percentage to the combined resale value under K03 and R07.
- On the right, compare both balances, annual rates, times to payoff, payment counts, remaining interest, cash fees and total costs from today.
- Use U04 for messages. Keep **Review refinancing**, **Select collateral** and **Back** in the control row. Review does not commit the transaction.

**U17 — Payment change.** Label each payment with its own frequency. A change in term alone keeps both frequency labels. Subtract the current payment from the new payment. If the frequencies differ, first divide each payment by the number of months it covers. Show the difference per month and explain both monthly amounts in the Message Bar. Keep the actual amounts due in the headings.

**U18 — Net Loan Cost.** Use the same label in the top bar and the Message Bar. Show the change in total cost from today. Add the R05 cash fee once to the new scheduled payments. Subtract the remaining scheduled payments on the current loan. Explain the difference in the Message Bar.

| Display | Green | Orange | White |
| --- | --- | --- | --- |
| Payment change | − Lower payment | + Higher payment | Zero change |
| Net Loan Cost | − Lower total cost | + Higher total cost | No change |

**Comparison checks.** These examples use the same equipment loan and include a $2,000 cash fee. The current payment is $4,728 per quarter. The remaining cost is $56,736. Apply U05 to displayed amounts.

| New term | New payment | Payment change | New cost with fee | Net Loan Cost |
| --- | --- | --- | --- | --- |
| 5 years | $2,912 per quarter | −$1,816 per quarter | $60,246 | +$3,510 |
| 2 years | $6,679 per quarter | +$1,951 per quarter | $55,434 | −$1,302 |
| 2 years | $2,216 per month | +$640 per month | $55,185 | −$1,551 |

**U20 — Refinancing confirmation.** Keep the finalized U16 screen open. **Review refinancing** opens a small confirmation dialog over it. This dialog is the review step in L05 and U06. Show the U15 credit notice before acceptance. Require a separate action to accept. Back closes the dialog and preserves the selected terms and collateral. Opening or closing the dialog must not charge a fee, change collateral or consume the refinancing opportunity. On acceptance, apply R10 once. The cash loan review in U11 is unchanged.

**U21 — Confirmation layout B.** Put the U15 credit notice first. Use two columns below it. On the left, show the current payment, new payment and signed change. Apply U17 when the frequencies differ. On the right, show available cash, the cash fee and cash after refinancing. Below both columns, show **Net Loan Cost (includes fee)** as defined in U18. Use **Collateral** as the last row label. Match the label and value sizes of the row above. Show the number of items added first and the number removed second. Omit item names. Keep **Accept refinancing** and **Back** in the control row. Give **Back** initial focus.

**Collateral, option C.** Compare the current collateral with the final selection. Count each new item once under **Added** and each released item once under **Removed**. Replacing one item with another gives **1 Added, 1 Removed**. Adding one item and removing two gives **1 Added, 2 Removed**. Ignore items that remain selected and changes in list order.

**U08 — Available equipment, layout 2A with revised panel order.** Open this screen from View equipment. Put the image and name under one left-aligned Equipment heading. Align resale values at the right. Omit the sale order and selection columns. Keep five visible rows. Show Credit score above Borrowing capacity on the right. Include the next rating, the required score and the effect on the collateral limit. At the highest rating, show the current limit without a further target.

**U08, U10, U22 and U26 — Equipment values.** Put **Adjusted Value** immediately to the right of **Resale Value**. Use this order on Available equipment, Select collateral for new loans and refinancing, Collateral sale order and Repossession. Multiply the exact resale value of each item by the collateral limit for the farm's current credit score. Apply U05 to show the result. Use the combined resale value to calculate the loan limit. Use resale value for sale proceeds and the repossession sequence. Keep the warning about cargo first.

**U10 — Collateral summary.** Use the same right panel for a new loan and refinancing. Put the credit score and collateral limit directly under the heading. Follow with Items selected, Total resale value, Calculation, Collateral value and Loan amount. Show the combined resale value and percentage in Calculation. Show the result once in Collateral value. Omit the loan amount from the page header.

**U10 — Mouse drag, option A.** On Select collateral and Collateral sale order, lift the full row when the player presses the drag handle. Move the row vertically with the pointer. Mark the insertion gap with a horizontal line. Leave other rows stationary. Apply the move to the local draft on release and keep focus on the equipment. Cancel on Back, an outside release or a server refresh. A drag must not change the selected items, loan amounts or saved order. Use the existing review or save action to submit the order.

**U10 — Collateral sale order.** Keep the equipment list on the left and the collateral summary on the right. Put **Sale order** in the first column. Use ascending resale value as the default list order. Preserve the saved order when refinancing. Selecting or deselecting equipment must leave every row in its current position. Keep the same item highlighted and preserve the scroll position. Do not group selected items or sort the list again. Number selected items in sale order starting at 1. Leave the number blank for unselected equipment. Omit the first-item label and row arrows. Show drag handles only on selected equipment in mouse and keyboard mode.

Use the D-pad to navigate the list. On a controller, only LT and RT can move rows. LT moves the highlighted item up one row. RT moves it down one row. Use Q and E for the corresponding keyboard actions. Keep the highlight on the same equipment as it moves. Renumber the rows and scroll as necessary to keep that item visible. Repeated presses stop at the first or last row. Reordering does not change the collateral selection or its value. Save the numbered sequence even when the player leaves the original row order unchanged.

**U10 and U26 — Equipment images (approved, option B).** Use a dark inset with a thin border between the selection mark and equipment name. Use mint for selected collateral and red for equipment marked for repossession. Show the equipment image for the current vehicle configuration. Center the image and keep its proportions. Show a dash if the image is unavailable. Keep the equipment name, value, row size and controls in place. Use the same image style for available equipment, selection, sale order and repossession. Use the extra space on Available equipment for a larger image. Load images only for the five visible rows. The image has no separate control.

**U10 — Refinancing selection (approved, option B).** When the player first opens Select collateral for a refinancing offer, select all eligible collateral from the current loan. Preserve the relative sale order of the eligible items. If the current loan has no eligible collateral, start with no selection. Do not add other equipment automatically.

Retain the player's edits when the player returns to the same offer. Apply R07 to check coverage at the current rating and resale values. Apply K05 if the selection contains excess collateral. Keep the existing loan, collateral and sale order unchanged until refinancing succeeds under R10. Canceling the offer discards its edits.

### Loan details

**U22 — Layout 3C with repayment summary B.** Open the selected agreement from Loans. Identify the type and loan ID. Use U19 for the loan balance, payment with its frequency, next due date and available cash. Show cash after refinancing on U16.

- **Refinancing, left.** When available, show how credit affects the rate, the permitted terms and payment frequencies, and the R05 fee calculation. Use the current rating for the offer.
- **Unavailable.** Keep the panel in place. Show an amber lock and the word Unavailable. Disable Refinance loan. Replace unavailable terms and fees with dashes. Use U04 to explain the actual reason. If the loan needs a higher rating, show the current score, required rating and score, and points needed under R01–R03. Do not promise an offer if another restriction applies. Use the thresholds in CR09.
- **Current loan, right.** Show payment status, time to payoff, payments remaining, final payment date, annual rate, early repayment fee, **Remaining interest** and **Total remaining repayment**. Keep the breakdown in the panel. For example, a loan balance of $50,000 plus $6,736 in remaining interest gives $56,736 in total remaining payments. Count each charge once. Keep the internal payment calculations. Omit the separate amortization screen.
- **Collateral.** Use a separate full-width row below the two panels. Show the item count on the left. Show **Change collateral sale order** on the right for an active loan with more than one item. The action remains available when the player cannot refinance. Explain the sale order on the screen where the player changes it. Give default and overdue warnings priority.
- **Savings.** Show the effect of an early payment during repayment. Use Net Loan Cost under U18 for refinancing.
- **Controls.** Use Y for Refinance loan, X for Make a payment and B for Back. Use the D-pad to change messages when the Message Bar has focus. Keep the other actions available when only refinancing is unavailable.

### Repossession

**U26 — Repossession.** On Loan details (U22), replace the refinancing panel and action with access to a dedicated **Repossession** screen when the selected loan is in default and has a pending collateral sale. This takes precedence over the usual unavailable refinancing panel. Open the screen for that loan only. An overdue loan without a pending sale does not qualify. Remove access when full payment cancels the sale or recovery ends. Keep R04 in effect.

Show the loan, the D09 deadline and the affected collateral. Explain the full payment requirement and the credit consequence under D10. Use a separate confirmation for full payment. Apply D10 to every payment route during escrow. Opening or leaving the screen must have no financial effect. Apply U03, U04 and U06.

**Layout C with collateral list B.** Use the Select collateral layout (U10). Title the left panel **Collateral**. Keep the sale order, equipment and resale value columns. Lock the list after default. Align the equipment names on the left and the resale values on the right. For each marked item, keep the red stripe and red sale order number. Put each red closed padlock to the left of the equipment name in the U10 checkbox column. Leave that space empty on unmarked rows. Match the column positions, header and row heights to U10. Keep the scrollbar outside the row highlight. Use a single **Marked for repossession** legend with a red padlock below the list. Show the marked count and total count for the full list. Omit status text on individual rows. Keep other collateral visually distinct. Do not show selection, drag, reorder or sale controls. Apply U03 to scroll the list.

Use two separate panels on the right. Show the repossession date, estimated sale proceeds and estimated cash returned in the upper panel. Show available cash, the full payoff amount and cash after payoff in the lower panel. **Pay in full** opens U24 directly from U26. Use Y, Ctrl+Enter or the on-screen action. Use the full balance without an amount entry step. Apply D10 only after confirmation. Return to U26 on cancellation if the sale is still pending.

On each new visit, show **Risk of cargo loss** first in the existing bottom Message Bar (U04). Use “Ensure all marked equipment is unattached and all cargo is unloaded to avoid unintended losses.” Keep the warning in the message sequence. Keep the deadline and full payment requirement in their panels. Use the second message to explain the credit consequence. Apply D11 to cargo left on repossessed equipment.

### Repayment

**U23 — Make a payment, revised layout C.** Open from U22. Show the loan type and ID. Apply U03–U07 and U19. Keep the layout stable for extra payments and full payoff.

- **Summary.** Show Loan balance, Loan balance after payment, Available cash and Cash after payment in that order. Use green for Cash after payment.
- **Payment details, left.** Show payment status, payment amount, full payoff amount, early repayment fee and total payment today.
- **Loan comparison, right.** Use the same dark header band as U16. Compare **Current loan** and **After payment** for payments remaining, final payment date and remaining interest. Show time saved and interest saved below. Use green for interest saved.
- **Messages.** Explain the next scheduled payment for an extra payment. For a full payoff on a secured loan, show “Full payment closes the loan and releases all collateral.” Apply this message only when the loan has collateral.
- **Controls.** Use the left stick to move between the amount and the Message Bar. Use the D-pad to change messages when the bar has focus. A opens the keypad for the highlighted amount. Y opens **Review payment**. X fills the payoff amount or restores the previous amount. B goes back. Only a separate confirmation can authorize a payment. See U24.

**Example check.** For the equipment loan in U18, assume no overdue or accrued interest. A $10,000 payment leaves $40,000 in principal and $108,466 in cash. The payment count falls from 12 to 10. The final payment moves from October to April of Year 6. Interest falls from $6,736 to $4,270. Full payoff today leaves $68,466 in cash. Apply D03 if interest is due.

### Payment confirmation

**U24 — Confirm payment, layout B.** Open this dialog over U23 for **Review payment** or over U26 for **Pay in full**. Keep the loan type and ID in the heading. Use the same two columns and action order as U21.

- **Message.** For an extra payment, show the next scheduled amount and due date. For full payoff, explain that the loan closes. Explain the release of collateral only when applicable.
- **Loan details, left.** Show the loan balance, loan balance after payment and time saved.
- **Cash today, right.** Show available cash, total payment today and cash after payment. Use green for cash after payment.
- **Below both columns.** Show interest saved in green. Use the same text sizes for the last two rows. Show **Collateral** with **Unchanged** for an extra payment or **Released** for full payoff of a secured loan.
- **Controls.** Give **Back** initial focus. Y selects **Confirm payment**. B returns to the original screen. Preserve the amount on U23. Opening or canceling the dialog must leave the loan, cash and collateral unchanged. Recheck the payment on the server and apply it once.

**Example check.** With the U23 example, the $10,000 payment saves 6 months and $2,466 in interest. The next quarterly payment of $4,728 is still due in January of Year 4. A $50,000 full payoff saves 3 years and $6,736 in interest and releases the collateral.

### Credit details

**U25 — Interactive layout B.** Use the overview credit gauge and the current terms for new loans. Show the next rating, its threshold and the points needed to reach it. Keep the five credit factors visible on the left. Use **Debt-to-asset ratio** for the second factor. Show the selected factor on the right. Treat all five factors as one list. Use D-pad up or down to select a factor. Show the details immediately. Stop at the first and last rows. Use the left stick to move between sections. Move right into a scrollable history if available. Use D-pad up and down to scroll. Move the stick to the Message Bar to change messages with D-pad left and right. Keep the selected factor visible. Use B to return.

**U25 — Messages.** Use two messages on a completed report. The first explains when the score changes. The second explains that credit mix points remain after payoff. Select the second message for Credit mix and the first for all other factors. Keep a manual choice when the player moves between sections. Show point deductions in the table only. Omit the separate refinancing reminder. Before the first report, show the issue date in the empty panel.

**Points contributed.** Show the points that each factor adds to the overall credit score. Multiply its weight by its fraction of the maximum and by the 550 points available above the base of 300. Use the unrounded factor values. Add the contributions to 300 and round only the final score. Use the last completed calculation under CR02. Changing the selection must not recalculate the score.

**Credit point precision.** Show credit point changes, contributions, limits and totals with exactly two decimal places, including trailing zeros. Show the overall credit score and rating thresholds as whole numbers. Round each value independently for display. Calculate the annual net change from the unrounded events. Keep full precision for the score calculation, saved values and multiplayer data. Do not add or remove points to make the displayed rows match a total. Keep the decimal debt-to-asset ratio and percentage weights. Keep the payment summary with the history table. Omit the rounding notice.

**Payment history, layout C.** Show the game year in the heading. Show a chronological list of events for the current game year only. Label the first row **Carryover** every year. In the first year, use the initial payment history contribution as the closing balance of a simulated prior year. Under the current calibration, show **110.00** for Carryover and **0.00** for Net change this year before the first event. In subsequent years, use the previous year's closing payment history contribution after all gains, losses and limits. Include the carryover once. Do not count it as a new payment or show the prior year's events. Use the columns **Month**, **Loan**, **Event** and **Points**. Show gains in green with a plus sign and losses in orange with a minus sign. Close the list with **Net change this year**. Exclude the opening balance from the net change. Keep **Points contributed** visible below the list. Before display rounding, the opening balance plus the net change must equal the current contribution. Apply CR02 at month-end. The displayed credit score must remain at its last completed value until then.

**Payment history example.** The year starts with 134.20 points. Three on-time quarterly payments add 19.80 points. One missed payment costs 22.00 points. One loan payoff adds 4.40 points. The net increase is 2.20 points, so the payment history contribution is 136.40 of 220.00. Show a carryover of **134.20** and changes of +6.60, −22.00, +6.60, +4.40 and +6.60. Show **+2.20** for the net change and **136.40 of 220.00** for the contribution.

**Credit history length, layout B.** Use one continuous progress bar from 0 to 10 years. Include the 36 months from CR04 in the farm's earned history. Show the full duration and its contribution. Omit any separate starting balance, start marker or split between prior and subsequent years. Advance the history at month-end. Label the scale **Points accrued** and mark the current contribution on the bar.

**Points accrued markers.** Show one tick per year. Label 0, 5 and 10 years with their corresponding credit points. Under CR08, show **0.00**, **41.25** and **82.50**. Place the current value above the bar at the position for the credited months. Show the full duration beside the panel heading. Show points per year, time to maximum, points still available and points contributed. Under the 15% weight, 68 months contribute 46.75 of 82.50 points. The remaining 52 months can add 35.75 points.

**Debt-to-asset ratio.** Display total debt divided by total asset value as a decimal ratio, for example **0.40**. Keep the factor weight as a percentage. Use the unrounded ratio in the score calculation.

**Credit mix, layout B.** Show one row per loan type. Use the columns **Loan type**, **Credit** and **Points earned**. Show **Earned** or **Not earned** with the status symbol. Show the actual points for each type. Show zero for an unused type. Keep **Loan types used** and **Points contributed** below the rows. Use the second U25 message for Credit mix. Use the last completed farm calculation under CR02.

**Credit mix example.** With the 5% weight, the maximum is 27.5 points. Each distinct type earns 6.875 points. Three types contribute 20.625 points. Show **6.88** points for each earned type, **0.00** for each unused type and **20.63 of 27.50** for this example. The displayed rows sum to 20.64. Use the unrounded values for the total.

**Recent agreements.** Show the number of agreements opened in the last 12 months and a table of agreement counts and total credit points lost. Show the full table without scrolling. Put counts 0–1 through 8 on the left and 9 through 16+ on the right. Highlight the current count and label it **Your farm**. Keep **Points contributed** below the table. Under CR08, the first agreement costs no points. Each agreement from 2 through 6 costs 5.50 points. Each agreement from 7 through 16 costs 2.75 points. The maximum loss is 55.00 points. Round each cumulative loss after calculation. For 3 agreements, highlight **11.00** points lost and show **44.00 of 55.00** points contributed. Use the same calculation as CR06.

**Example check.** Show the weight and credit points in the list. Show the contribution and its maximum in the detail panel. Under CR08, the five contributions are 136.40, 123.75, 46.75, 27.50 and 44.00. The sum is 378.40. With the base of 300 the displayed score is 678. Total debt of $315,396 divided by $788,490 in assets gives 0.40. Show **123.75 of 165.00** for this factor.

### Approval references

Use the screen names and rules above when identifying a design. Option letters apply only within their original selection.

| Selection | Current reference |
| --- | --- |
| Overview A with the overdue bar from B. Current status B without a score border. | U08 |
| Use one Select collateral screen for cash loans and refinancing. | U10, R07 |
| Preselect all eligible collateral from the current loan for refinancing (option B). Preserve manual sale order. | U10, R07, D08 |
| Separate cash and purchase flows. Replace the comparison table with one estimate. | L01, U09 |
| Directional focus A. The left stick moves between fields. The D-pad works inside the highlighted field. Changes persist when focus moves. | U03, U04, U06, Control reference |
| Controller symbols B and shared keypad A with the revised control rows. | U03, U07 |
| Cash loan review D with the single Message Bar. | U04, U11, U12 |
| Loans A with five visible loans, oldest first. | U13 |
| Available equipment 2A with Credit score above Borrowing capacity. | U08, U10 |
| Loan details 3C with a separate Collateral row and repayment summary B. | U14, U22 |
| Revised repayment C with the shared comparison band and collateral wording. | U23 |
| Payment confirmation B for extra payments and full payoff. | U24 |
| Interactive credit details B with a contribution to the overall score for each factor. | CR01–CR09, U25 |
| Credit history length B with yearly ticks, point labels at 0, 5 and 10 years and a marker for the current contribution. | CR04, U25 |
| Credit mix B with lifetime status and points earned for each loan type. | CR05, U25 |
| Show credit points to two decimal places and the overall credit score as a whole number. Keep full precision for calculations. | CR02, U25 |
| Payment history C with Carryover in every year, including the simulated prior year at initialization. Show current-year events, net change and points contributed. | U25 |
| Revised Debt-to-asset ratio and Recent agreements panels. Use a decimal ratio and the complete points lost table with the farm’s row highlighted. | U25 |
| Refinancing settings C with signed payment changes and Net Loan Cost. | U16–U18 |
| Compact refinancing confirmation with layout B. Show payments and cash side by side. Use collateral option C with Added before Removed. | U14, U15, U20, U21 |

## Equipment market

**Approved design** — P03 and P08 apply to all stages. The first stage covers the store and the listings. Purchase processing, leasing and the operating condition model follow separately.

| ID | Decision |
| --- | --- |
| M01 | Open the LFSO market on the existing used equipment tab. Keep access to the other shop pages. Show Used equipment and New equipment offers. Follow U03 and U04 for the controls and Message Bar. |
| M02 | Include all eligible equipment categories. Exclude hand tools and consumables. Allow 0 to 20 used listings. Apply the weights and duplicate limits in M12. Show the listing count on each category. Dim empty categories and retain their positions. Give each listing its own expiration. |
| M03 | Open Used equipment with the store category grid. Keep the store headers, groups, images and order. Start each group on a new row of six. Open a category to show up to six listings in two rows. Use Brand and Sort by locally. Show the brand, model, operating hours and asking price. Use N/A for an unavailable brand and omit it from the full name. Compare the same configuration when new. Show a discount in green with a minus sign and a higher price in orange with a plus sign. |
| M04 | Allow prices to overlap across different equipment conditions. Some nearly new items can cost more than new equipment. Vary the seller's reason for selling, prior use, care and quality of documentation. Keep the true condition and undisclosed faults private. |
| M05 | Show operating hours, age, reported issues, service history and a seller's note. Match the use to the age, hours and type of equipment. Use general wording for unknown categories. Show the full note in one paragraph with both quotation marks. Keep the summary neutral, without a chevron or click target. Use X, Space or the Service records footer action to open available records. Vary seller personality, length, structure and content. Keep the text stable for each listing. A missing record does not prove that service was missed. The absence of a reported issue does not prove that the equipment has no faults. |
| M06 | Use one server inventory for all farms. Save each listing across restarts. Refresh open markets at month-end. Keep each player's selection local. Opening the market must preserve the player's finance session. |
| M07 | For purchase integration, open the standard 3D configurator from Purchase Options. Lock the configuration on used equipment. Keep configuration choices on new equipment. Route the standard purchase and lease actions to a common LFSO window. |
| M08 | Offer cash and finance on new and used equipment. Follow L09. Show credit information where it changes the terms. Use the cash Message Bar to explain the limited effect on credit. Keep the same window size for each payment method. |
| M09 | Offer leasing only on new equipment. Keep the Lease tab visible on used equipment. Disable its controls and explain the restriction. Replace standard lease pricing when leasing is implemented. |
| M10 | Connect the equipment history to the future maintenance model. Use operating hours for service intervals. Distinguish routine service from diagnosed faults. A component replacement can restore full condition. A repair cannot. Do not add a temporary maintenance bonus. |
| M11 | Identify the used equipment tab by its native frame. Keep other shop pages and their controls unchanged. Log shop startup, page detection, the first inventory response and the first draw. Avoid repeated log messages during idle frames. |

### M12 — Used equipment supply

Count distinct eligible models in the installed catalog. Configuration choices do not increase this count. Draw one target per category per month on the server. Use equal probabilities within each permitted range. Keep active listings until expiration. Only fill the gap to the target. The limits apply to new stock. A save upgrade can temporarily leave more listings than the new limit.

| Models | Target 0 | Target 1–5 | Target 6–10 | Target 11–20 | Maximum listings | Maximum per model |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 95% | 5% | 0% | 0% | 1 | 1 |
| 2 | 90% | 10% | 0% | 0% | 2 | 1 |
| 3–5 | 70% | 30% | 0% | 0% | 3 | 1 |
| 6–10 | 45% | 50% | 5% | 0% | 10 | 2 |
| 11 or more | 25% | 60% | 12% | 3% | 20 | 3 |

### M13 — New equipment offers

Require financing on all three plans. Fix the terms of each offer. Apply the down payment to the discounted price. Use the farm rating for the standard rate. The preview assumes monthly payments and a balanced mix of plans. The 4-year term is exclusive to A. Keep the L06 standard equipment terms unchanged.

| Plan | Price discount | Rate reduction | Down payment | Term | Configuration |
| --- | ---: | --- | ---: | --- | --- |
| A — Finance discount | 10% | None | 20% | 4 years | Adjustable |
| B — Special financing | None | 2 percentage points | 30% | 3 years | Adjustable |
| C — Fixed configuration | 15% | None | 20% | 5 years | Fixed |

### M14 — Recovery of the equipment discount

For A and C, multiply the original discount by the cumulative principal paid early divided by the original financed principal. Round the cumulative fee to cents and deduct prior fees. Never charge more than the original discount. Exclude scheduled installments, overdue amounts and interest. On refinancing, recover the share for the remaining principal in addition to the standard fee. Show the combined cash cost. Do not carry the discount to the replacement loan. Forced recovery after default does not count as voluntary early payment.

**Development scope for 0.5.0.3** — Show the offers and estimated payments in the market. Apply the rules in the finance ledger. Keep M07 and M08 separate. The market cannot transfer money or deliver equipment. L09 still requires a verified purchase. Use market save format 3. On upgrade, assign current terms to existing new offers and preserve used listing facts until expiration.

**Development choices for 0.5.0.2** — Keep the small set of new offers in one list. In Used equipment, the left stick moves between groups and the D-pad moves between categories. Back from a listing grid restores the selected category and scroll position. A mouse click selects a listing. A click on the selected listing opens its configuration. Store actions must not pass through to the hidden sale list.

New listings use a provisional range of 2 to 9.6 operating hours per game year. Nearly new listings use a separate range up to 2.9 hours. Preserve existing listings until their original expiration. Apply the updated note text to all listings.

**Provisional values** — Used listings last 1 to 4 game months. Up to 8 new offers last 1 or 2 game months. Adjust only supported factory options in the preview. Keep used equipment and plan C fixed. No new player settings are required.

## Verification

**V01 — Required for every change.** Identify affected decision IDs. Confirm proposed FS25 operations from direct technical evidence. Record the game version, build, hardware, map, workload and acceptance limits. Test single-player, hosted multiplayer and a dedicated server. Include keyboard, mouse and controller tests for interface changes.

| Area | Multiplayer check | Performance and regression check |
| --- | --- | --- |
| Initialization and saves | Start a new farm, load an existing farm, join late, reload and reconnect. Check that the server and all clients show the same initial score, rate, payment and first due date for each farm. Verify that a reload preserves the fixed rate. Check for duplicate funds, agreements and charges. | Verify one initial score calculation per farm after assets and debt load. Use that score to set the rate without a second asset scan. Measure load and save duration, memory and record count. Test invalid data and interrupted saves. |
| Lending rules (CR08, CR09, K03) | Compare client previews and server quotes at scores 300, 579, 580, 669, 670, 739, 740, 799, 800 and 850. Recheck both terms at acceptance. Verify that a rating change leaves existing loans intact. | Check the limit and the first amount above it for each rating. Verify that reading the rating uses the existing farm score and causes no extra inventory scans or network requests. |
| Excess collateral (K05) | Compare the client preview and server quote after a change in price, selection or rating. For a $50,000 loan, verify that $50,000 of adjusted value remaining after removal triggers the warning. A single item cannot trigger it. Verify that the selection and sale order stay intact. | Test the values just below and above the threshold. Removing the item with the lowest resale value leaves the highest remaining total. Track that minimum while totaling the selection. Check that the warning requires no additional inventory scan or network request. |
| Refinancing selection (U10, R07) | Compare the selection on the server and clients when all, some or none of the current items are eligible. Test a starting loan, manual order, reopening the same offer, cancellation and a concurrent change of ownership. Verify that the existing loan changes only on successful acceptance. | Measure opening time and network traffic on a large farm. Check that reopening the same offer preserves edits without repeating the initial selection on every frame. |
| Shared keypad (U07, U09, U23) | Compare both input methods with no collateral, insufficient collateral and exact coverage. Check that accepting a draft cannot issue a loan. Test payments at and above the balance and cash limits. Change the balance or cash on a second client. Recheck on the server before payment. | Verify that the row and keys stay in place. Check for stale values when switching screens. Measure input latency and check for network requests or inventory scans per digit. |
| Amount and collateral (U07, U09) | Test both entry orders on the host and a remote client. Remove the last item and verify K04. Check that editing the amount preserves the sale order. Verify that the server rejects a stale offer after another manager changes the collateral. | Compare controller and keyboard entry. Check that the controls stay in place. Measure input latency. Check that each digit uses local data without an inventory scan or a server request. |
| Shared collateral screen (U10) | Test entry from both loan types. Compare the initial price order on the host and a remote client. Select and deselect nonadjacent items before and after manual moves. Verify that every row, the highlight and the scroll position stay in place. Check that a refresh preserves manual sale order. Confirm that canceling a selection leaves the current pledge intact. Check changes to ownership by another manager. | Compare control order and layout in both flows. Measure sorting time on large farms. Verify that drawing a frame does not trigger a new sort, asset scan or network request. |
| Loans and collateral | Race offers on the same item. Change its price or owner. Reject stale and unauthorized requests. Check separate farms. | Measure quote time, asset scans and transferred bytes as the inventory grows. |
| Month-end | Join or save across a month boundary. Apply each payment, score change and eligibility change once. | Measure peak server time and client frame time as farm and loan counts increase. |
| Payment frequency (L07) | Check new loans and refinancing on the host, a remote client and a dedicated server. Reject annual payments for a 12-month term at quote and acceptance. Accept two annual payments for an eligible 24-month term. Verify the saved interval after reconnecting. | Check the interval against the selected term without generating a full payment schedule. Measure selector response time and network traffic. |
| Refinancing settings (U16–U18) | Compare the same quote on host and client. Change the balance on another client. Check that the review rejects stale figures. | Check equal and different payment frequencies, both signs and zero. Measure frame time and network traffic during selector changes and while idle. |
| Installment order (D02) | With two $1,000 installments due, test $999, $1,000, $1,500 and $2,000 in cash. Expect total debits of $0, $1,000, $1,000 and $2,000. Verify the oldest unpaid due date and balance on the server and clients after a reload. | Measure month-end time and network traffic with multiple overdue loans. Check that collection does not require a scan of the full payment history. |
| Automatic collection (D07) | Compare the server and client balances after each retry. Test simultaneous manual payment, a scheduled payment on the same date, reload and reconnect. Verify one debit per amount, no extra credit penalty and a final attempt before default. | Use the existing month-end loan calculation. Measure processing time and network traffic with multiple overdue loans. Check for extra requests between month-ends. |
| Default deadline (D04) | Verify the same deadline on a dedicated server and all clients for each payment frequency. Verify that paying January in March moves the deadline from April to May when February remains unpaid. Test partial payment, a year change, save, reload, late join and full payment before default. Check that the server applies the default penalty once. | Check the deadline during the existing month-end loan calculation. Measure month-end time and network traffic with multiple overdue loans. Check that deadline tests require no extra inventory scans. |
| Collateral list controls (U10) | Move one item from the last position to the first across a scroll boundary and back. Verify that the highlight follows the item, even with identical equipment names. Check the saved order on a second client. Check cancellation and concurrent edits. | Test repeated LT and RT presses, Q and E, and mouse dragging. Switch input modes and verify handle visibility, focus and column alignment. Measure frame time and traffic during reordering. Check that moving a row requires no new inventory scan. |
| Collateral sale order (D08) | Test the initial and edited sequences at creation and refinancing. Verify that a change in resale value cannot reorder the saved items. Save, reload and join late. Test concurrent edits, lost permissions, a payment during editing and default with all managers offline. Reject stale changes and changes after default. Verify the order, proceeds, surplus and release on every client. | Measure editing and settlement with a large selection. Verify that manual reordering requires no inventory scan per input. Test sales of one, several and all items in the saved sequence. Verify that settlement does not sort equipment again. Check for idle network traffic and duplicate sales. |
| Contextual messages (U04) | Check message priority and navigation on each screen. Test changes from a second client. Keep each player's message selection local. | Verify stable field positions. Check that cycling through messages causes no network requests or equipment scans. |
| Overview default warning (U08) | Compare the status on the host and remote clients. Test a default with and without pending repossession, multiple loans, a late join, a farm change and payment from a second client. Check that the default warning appears first on entry and when a default occurs. Cycle to other messages and back without moving controls. Reopen the overview and verify that the first message reflects the current loan status. | Measure refresh time when loan status changes. Check for repeated requests and per-frame equipment scans. |
| Repossession screen and escrow payment (U26, D10) | Test a current loan, an overdue loan, default without collateral, pending repossession and completed recovery. Verify that the action follows the selected loan on each client. Check for the same marked items, lock positions and initial cargo warning on each client. Compare U10 and U26 at the same UI scale. The padlocks must align with the checkboxes before and after scrolling. Scroll to both ends of a long list. Verify the full marked count, order and amounts stay unchanged. Test direct confirmation and cancellation from U26. Verify that no input method can change the list or start a sale. Reject partial, stale, duplicate and unauthorized payments. Race full payment against month-end and a second manager. Verify a single outcome and one default penalty after reload. | Check that the screen uses the current loan data and refreshes after payment or sale. Scrolling must not trigger an inventory scan or a server request. Measure opening time, server response, network traffic and frame time with many items. Check for idle requests and repeated inventory scans. |
| Cargo at repossession (D11) | Test empty and loaded equipment on a host and a dedicated server. Compare farm cash and debt for the same equipment with and without cargo. Verify the same outcome on remote clients and after a reload. Test unloading before the deadline, full payoff and release of unsold collateral. | Measure server time and network traffic for loaded and empty equipment at the deadline. Check for continuous cargo scans or price requests during escrow. |
| Escrow and forced repossession (D09) | Test the notice and the same deadline on the host, remote clients and a dedicated server. Test a year change, late join, reload and no farm manager online. Verify driver and passenger exit, worker shutdown, detachment and cargo handling. Check that unrelated equipment remains on the farm. Verify one default penalty, one removal and one credit per sale. | Measure server time and network traffic at notice and repossession. Test multiple farms at the same deadline. Verify that the server saves the deadline and checks it during month-end processing without continuous inventory scans. |
| Refinance and recovery | Race acceptance, payoff and recovery. Recheck cash, authorization, eligibility and pledges. Verify rollback, surplus and shortfall. | Check transaction time, message count and repeated attempts. Do not poll for new offers. |
| Refinancing confirmation (U20, U21) | Open and cancel without a transaction. Check repeated input, loss of permission and changes to the loan by a second manager. Verify both counts on the host and client for the same selection. Apply R10 once for a valid acceptance. | Check the order of the two counts, input focus, held buttons, repeated opening, frame time and idle traffic. Keep the selected terms when the dialog closes. |
| Annual payment history (U25) | Verify current-year events per farm after joining, saving, reloading and changing years. Check for a single Carryover row on all clients, including first use. Verify that no simulated payments enter the event list. Reconcile simultaneous payments and limits with the month-end total. Confirm that the net change excludes the carryover and resets at the start of each year. | Measure the largest farm's event data size, network traffic, year change and list navigation. Test access to every event with all input methods. |
| Credit mix (U25) | Check the same farm on the host, a client and a late joiner. Verify that repayment and reloading preserve each type and that repeated loans add no mix points. Check farm isolation and month-end updates. | Check the totals for zero through four types. Measure panel opening time and network traffic. Verify that changing focus does not scan loan history or request a score. |
| Credit details (U25) | Compare the same farm on host, client and late join. Verify farm isolation and one consistent update for all five values at month-end. | Check focus and stable layout for all five factors. Verify the +2.20 annual change, the 20.63 credit mix example and the score of 678 for all four types on all clients. Check that display rounding requires no new network messages. Check the current point marker at 36, 60, 68 and 120 months. Verify the ratio format and the loss table at 0, 1, 2, 3, 6, 7, 16 and 17 agreements. Measure opening time and verify that selection changes do not request new scores or scan assets. |
| Payment confirmation (U24) | Test simultaneous confirmations, loss of permission and month-end changes. Verify one debit and one collateral release on full payoff. Cancel without a debit. | Check initial focus on Back and preservation of input. Measure dialog open and close time, duplicate requests and idle traffic. |
| Repayment (U23) | Change the cash or loan on another client during review. Recheck permissions, balance and cash before acceptance. Reject stale or duplicate payments. Release collateral only after confirmed payoff. | Check input focus, message changes and switching to full payoff. Measure time to update the preview on the longest term. Check for idle calculations and network traffic. |
| Loan details (U22) | Check the selected farm, loan, permissions and eligibility after a concurrent payment or rating change. Verify the disabled action and the same updated totals on each client. | Check focus and layout in both states. Check that the total matches the remaining payments after rounding. Measure time to open with the longest term. Check for idle traffic and repeated calculations. |
| Directional focus | Verify that focus, scrolling and message position remain local to each player. Test two players on the same farm. Verify that a server update preserves valid selections and cannot cause a purchase or payment. | Check all four directions, screen edges, disabled controls, long histories, messages and return from review. Check that focus movement and scrolling produce no network requests. Measure frame time during held input and at idle. |
| Menu and controls | Test permission loss, farm changes, focus, scrolling, cancellation and stale replies. Test a server without a display. | Check scaling, localization, input bindings, controller-only use and repeated opening. Check for idle traffic and retained handlers. |

**V02 — Evidence.** Compare identical workloads against the previous build or a baseline without LFSO. Measure CPU use, memory growth, frame time, server update time, network traffic and save duration. Record results in the [test record](../qa/verification.md). A calculation test or visual preview cannot establish in-game compatibility. Live multiplayer and performance verification remain pending.

### Loan term feasibility

A temporary Lua simulation of the LFSO development code tested the L06 term lists and a three-digit request field. The original two-digit check rejected three-digit durations before server validation. The unmodified menu and server also restrict all types to 36, 60 or 84 months.

- All 270 repayment cases for a $100,000 principal reached the expected final balance and total. The cases covered 18 type and term combinations, 5 test rates and 3 payment intervals.
- A simulated host selected 20 years for land. A simulated remote manager accepted a 240-month agreement. The same agreement survived two server restarts. A repeat acceptance failed. The last payment cleared the debt and released the pledge.
- The loan calculation uses one step per scheduled payment when creating a quote. Measure the longest schedule under concurrent requests. Keep the month-end operation independent of the total term length.
- These results cover the simulation only. The changes are outside the game package. Refinancing and live multiplayer tests remain pending.

### Development check for 0.4.1.0

- P08, U06 and U20–U24. Simulations checked a second manager, outdated offers, changed cash, cancellation and loss of access. A new review is required if the balance changes.
- U07–U13 and U26. The menu and field shortcut share the loan review check. The simulation checked both input methods, the equipment order and the final debit after early repayment.
- U25. Calendar tests covered January carryover and conversion of retained events. Check the period, latitude and year against the game before release.
- The [verification record](../qa/verification.md) gives the results and limits. The checks do not change any approved rule.

### Development check for 0.4.2.0

- U01–U04 and U08. The menu uses the available area between the native tab rail and footer. The tab uses a separate mask. The controller symbols use the approved directional cues. The overview retains the primary message and credit effects.
- U07, U20 and U24. The keypad and both confirmations exclude covered form text and disable background controls. The menu uses a separate drawing layer for the dialog.
- U10 and U26. Collateral and recovery use the same row positions for selection controls and locks. The five visible rows retain the manual order.
- The [verification record](../qa/verification.md) covers simulated layouts, input, performance and four clients. Live checks remain open. This correction changes no finance rule or setting.

### Development check for 0.4.3.0

- U05, U07–U10, U23–U25. The [currency tests](../tests/review.lua) check signed rounding, borrowing limits and exact settlement. See the [verification record](../qa/verification.md) for multiplayer and performance checks.
- The server still uses the original finance amounts. No save or network format changed.

### Development check for 0.4.4.0

- U03, U10, U22 and U26. The [equipment tests](../tests/equipment.lua) check trigger navigation, keyboard controls, visible images and resource release. The [review tests](../tests/review.lua) check a change to a vehicle reference on two clients. The server keeps the permanent equipment ID for each agreement.
- The [verification record](../qa/verification.md) includes the simulated draw count and reply sizes. Check physical triggers, vehicle images and client performance in FS25 under O03 and O05.

### Development check for 0.4.5.0

- U01–U04. The [interface review](../qa/interface.md) compares the current pages with the approved layouts. It records the common spacing, type sizes, focus, color roles and exceptions. The field shortcut shares the text layout and colors. The main menu retains the native action row.
- U07–U26. The controls retain the same actions and the server keeps the same calculations. The forms align the values and totals. The loan, equipment and credit lists retain their focus and scrolling rules. Each empty list identifies the missing data. A list without eligible equipment disables **Use selection**.
- The [verification record](../qa/verification.md) distinguishes simulated measurements from live checks under O03 and O05. No gameplay setting was added.

### Development check for 0.4.6.0

- U03, U07, U21 and U23. The menu, dialogs, keypad and field shortcut share the bottom right control row. The menu keeps the game tab rail. Mouse actions use the same command as their controller inputs.
- U10, U22 and U26. The equipment display uses the brand and model. The permanent ID, selection, sale order and valuation rules are unchanged.
- See [verification](../qa/verification.md) for simulated input, layout, traffic and performance results. Check the game controls and equipment names in FS25 under O03 and O05.

### Development check for 0.4.7.0

- U03 and U07. The bottom row has no boxes around its controls. The keypad retains the digit keys.
- U04, U08, U21 and U24. Use 56 logical units for the height of all notices. Fit the width to the page or dialog. The first test interval for long text is six seconds. No player setting was added.
- U15. Keep the credit notice first. Use the message selector for a fee warning or excess collateral when applicable. Start with focus on **Back**.
- See [verification](../qa/verification.md) for input, timing, display, multiplayer and performance checks.

### Development check for 0.4.8.0

- U03. Read the game menu button dimensions on the client. Use the previous dimensions if the game has no valid value. This change applies only to control prompts.
- U21 and U24. Keep initial focus on **Back**. Its underline shows what A or Enter will activate. Y or Ctrl+Enter can confirm the transaction.
- See [verification](../qa/verification.md) for simulated sizes, rendering and multiplayer checks. An in-game comparison remains open under O05.

### Development check for 0.4.9.0

- U04 and U08. Apply the game font baseline correction to the notification text. Keep the existing bar height, icons, two-line spacing and message interval.
- U21 and U24. Use standard detail text for collateral changes and release status. Apply the same rule to sale order. Keep the larger amounts for financial totals.
- U03. Keep the control sizes and positions from 0.4.8.0. See [verification](../qa/verification.md) for the simulation results and the remaining in-game checks.

### Development check for 0.4.10.0

- U03, U06 and U25. Check one action per trigger press, return to Overview, native menu exit and factor selection. Keep these actions local. Request the credit report only if the client needs it.
- U08, U10, U22 and U26. Check the read-only gauge, equipment panels, visible images and the separate Collateral row. Keep eligibility, sale order, balances and network data unchanged.
- See [verification](../qa/verification.md) for the automated results and the live checks.

### Development check for 0.4.11.0

- U03. Keep one move per press. Check the case where no release reaches the menu. Check a held trigger, a slow frame and a new press of the same trigger.
- U04 and U25. Check a stable set of five messages on a completed credit report. Verify all five factor selections, a manual message change and history scrolling. Keep the initial notice for a report with no data.
- U08, U10, U22 and U26. Check both item values for all five credit ratings, including a change of score or resale value. The new column has no effect on the credit calculation, borrowing limit, sale proceeds or network messages.
- See [verification](../qa/verification.md) for the controller assumptions, simulated multiplayer results and performance checks.

### Development check for 0.4.12.0

- U04. Give each message one purpose. The empty message area in this build was superseded by U04 in 0.4.13.0. Keep controls in place. See the [message inventory](../qa/notifications.md).
- U08 and U26. List each default separately. Show pending sales first. Retain the exact cargo warning. Omit routine credit tips during default.
- U10, U12 and U22. Give the action that corrects the current selection. Keep sale restrictions and default risk separate. Explain sale order only when the player can change it.
- U15, U17 and U18. Keep the credit consequence first at confirmation. Use one explanation for Net Loan Cost. Show both monthly equivalents only when frequencies differ.
- U23 and U25. Clear a warning when its cause is corrected. Keep two messages across the five report factors. Check focus, payment review and other players' changes without a new request for navigation.

### Development check for 0.4.13.0

- U04 and U25. Verify that all Message Bar pages remain accessible during a warning. Check the count while moving focus. The credit report retains its two information pages.
- K04 and U10. Compare the summary on both borrowing paths. Check the floating row and insertion line. Cancel a drag during a second player's transaction. Confirm that the item, selection and order still agree.
- U19. Compare 4 years 2 months with 3 years on the refinancing page. Check the field shortcut, loan details, payments and credit history.
- See the [interface checks](../qa/interface.md) and [verification report](../qa/verification.md) for the remaining live tests.

### Development check for 0.5.0.0

- M01–M06. Run the market simulations in [tests/market.lua](../tests/market.lua) with the finance tests. Check the inventory, save upgrade, server messages, local filters, service records, controls and image cleanup.
- Verify the native shop tab, input and rendering in FS25. Check two connected players, a late join and a dedicated restart. See the [test record](../qa/verification.md#equipment-market-preview) for the remaining checks.

### Development check for 0.5.0.3

- M02, M05 and M12. Verify probability boundaries, duplicate limits, empty categories, expiry, seller text and the service records action.
- L04, L09, M13 and M14. Test fixed and adjustable configurations, repayment fees, refinancing, access changes and separate farm scores. Verify no purchase or cash action is available from the preview.
- P08 and V01. See the [market checks](../qa/verification.md#equipment-market-preview) for performance results and in-game checks.

### Development check for 0.5.0.2

- M01–M06 and M11. Check category order against the Vehicles tab. Test the mouse, the left stick immediately after the D-pad, the return position and both Message Bar states.
- P08 and V01. Keep category order local and separate from server identifiers. Check the [market tests](../qa/verification.md#equipment-market-preview) and compare existing listings across the save upgrade.

### Development check for 0.5.0.1

- M01, M06 and M11. Compare the active page directly with `pageUsedSale`. Use the exact control ID only if the frame reference is absent. Check registration after startup, frame replacement, unrelated pages and cleanup.
- P08 and C06. Use compressed textures with alpha for the tab, control symbols and credit scale. Verify the full mipmap chain. Check the [test results](../qa/verification.md#used-equipment-tab-and-textures) before live testing.

## Open items

**Open** — The following items require confirmation or test evidence. Record each result under its corresponding ID.

| ID | Follow-up |
| --- | --- |
| O01 | L06 is settled. Verify type-specific term selection, three-digit requests and R06 boundaries in the game. Confirm save and reload, agreement identity, final settlement and performance on a dedicated server. |
| O02 | Verify initial scores against actual debt and assets under S04. Test CR08 and CR09 in the game. |
| O03 | Verify cash and loan menu choices, asset initialization order, U05 display and exact settlement, equipment identity, vehicle images on each client, ownership and every sale or trade route in FS25. |
| O04 | Verify L08 and D03–D12 in the game, including forced removal, cargo loss, missing equipment, retries and the U26 warning. Confirm that a reload cannot credit a sale twice. |
| O05 | Verify U03, U06, U08 and U16–U25 in FS25. Check the native footer size, menu exit, directional focus, one action per trigger press and D-pad selection of credit factors. |
| O06 | Verify M01–M06 in the game. Check the category coverage, store frame, configuration dependencies, service record variety and performance with a large catalog. Test dirt in the 3D configurator separately. No paid inspection requirement is approved. |
| O07 | M07–M09 define the next purchase and lease stages. Verify checkout, lease terms and special finance offers separately. Renewals, repair or paint finance, trade-ins, special down payment rules, cash back, deposit interest and land price changes remain outside this build. |
| O08 | Verify direct purchase integration, treatment of buildings across parcel boundaries, release test limits and remaining implementation gaps. Keep technical results separate from player rules. |

## Decision history

The initial record groups earlier proposals, alternatives and changes by subject. Some alternatives never had approval. Git history records subsequent revisions.

| Superseded direction | Current decision |
| --- | --- |
| At least one used listing per category | M12. Reduce available stock for small categories and allow empty categories. |
| Unconditional new equipment discounts | M13 and M14. Require financing and recover discounts on early repayment. |
| Category selector above the listings | M03. Open the category grid first. Keep only Brand and Sort by above the listings. |
| Boxes around clickable actions in the bottom row | U03. Use symbols and text with an underline for focus. |
| Taller confirmation notices with space for an additional warning | U04. Use the common two-line bar and select each additional message separately. |
| Separate navigation hints and native actions, two keypad rows | U03 and U07. Use one LFSO control row at the bottom right. |
| Model alone in equipment lists | U10. Show the brand and model in the same column when available. |
| Controller bumpers for LFSO tabs and sale order | U03, U10 and U22. Use LT for previous or up and RT for next or down. Retain Q and E. |
| Equipment names without images | U10 and U26 (option B). Show a bordered image in each visible row. |
| Match the game currency display when cents are available | U05 (option A). Display whole currency units, round borrowing limits down and keep cent precision for settlement. |
| Separate downloads, then selectable modules with at least one enabled | P01–P03. One download. All included modules run together. |
| Lease available on used equipment | M09. Limit leasing to new equipment. Keep the disabled Lease tab on used equipment. |
| Independent used market and maintenance modules | P03. One combined module. |
| Standard financial processing alongside LFSO | P04 and S01–S05. Replace the standard system. Preserve the new-game starting choice. |
| Group selected items at the top or sort again on deselection | U10. Start with the lowest resale value. Only an explicit move changes row order. |
| Automatic sale order or sale by selection time | D08, U10 and U22. Use only the numbered sequence. Permit changes during loan creation, refinancing and from Loan details before default. |
| Require cash for all overdue and current installments together | D02 (option B). Collect each complete installment in order of due date, oldest first. |
| Retry only on scheduled due dates | D07 (option B). Retry at each month-end through the default deadline. |
| Keep the first deadline until all arrears clear or restart the period on payment | D04 (option B). Count three months from the original due date of the oldest unpaid installment. |
| Partial payment during escrow or mandatory sale after full payoff | D10 (option B). Only full payoff cancels repossession. The credit penalty remains. |
| Provisional timing, allocation, default and settlement rules | L08, D03, D05, D06 and D12 specify the initial defaults. Keep optional products separate under L09. |
| Persistent default banner at the top of the overview | U04 and U08. Show the default warning first in the existing Message Bar. Allow normal message navigation. |
| Cargo outcome left open after the warning | D11 (option A). The farm loses cargo left on repossessed items without compensation after the full warning month. |
| Immediate sale at default or delay while equipment is in use | D09. Issue a notice at default. Repossess at the end of the following game month regardless of use. |
| Default after three consecutive missed due dates | D04 (option B). Apply the same three-month deadline to every payment frequency. |
| Annual payments for every term | L07 (option C). Require at least two scheduled payments for new loans and refinancing. |
| One term list for all purposes | L03 and L06. Use the approved schedule for each loan type (option B). Retain the original type on refinancing. |
| Percentage for the debt-to-asset ratio and one deduction for recent agreements | U25. Show a decimal ratio and a table of cumulative points lost by agreement count. |
| Separate starting contribution and points gained since the game began | CR04 and U25. Display one earned credit history from 0 to 10 years. |
| Static point rules in the Payment history panel | U25. Show the current year's events and a single opening carryover. |
| Factor score out of 100 in Credit details | U25. Show the points each factor contributes to the overall score. |
| Flat collateral limit and earlier lending examples | CR09. Apply the approved rates and limits by rating to new loans and refinancing. The limit rises from 75% to 95% in five percentage point steps. |
| Flat 6% rate for starting loans | S04, S06 and CR09. Use the initial farm rating to set the fixed rate. |
| A fixed starting score, a required Poor rating or immediate credit changes | S04 and CR01–CR03. Calculate the score from the initialized farm, then update it at month-end. |
| Fixed collateral percentage or general property seizure | K01–K04. Use credit-based limits and eligible equipment only. |
| Disable keypad Accept for every amount above the displayed maximum | U07 (O09 resolved). Allow cash loan drafts above the current collateral limit. Block loan review until the amount is covered. Keep the payment limits on U23. |
| Treating unselected collateral as a zero input limit | U07 and U09. Allow either entry order. Use K04 until the player selects collateral. |
| Purpose and budget fields on cash loans, side-by-side offers and term buttons | U09. Separate borrowing from financing. Show the selected estimate. |
| Excess collateral warning based on the size of the surplus alone | K05 (option C). Show the warning only when at least one item can be removed without reducing coverage below the loan amount. |
| Individual item rows on the loan review and multiple Message Bars | U04 and U11–U12. Use summary values and one message area. |
| Generic fixed-rate reminder and unlimited visible loan rows | U13. Omit the reminder. Scroll after five rows. |
| Reusable rating gains, accumulated opportunities or suspended eligibility | R01–R04. Use the loan's highest rating. Revoke unused opportunities after a decrease. |
| Lower fee examples or financing the fee | R05. Collect $1,000 plus 2% in cash. Include accrued interest in the replacement balance. |
| Unrestricted extensions, a custom fallback term or an exception to the maximum | R06. Keep the two-year extension limit. Disable refinancing when no standard term fits. |
| Cash after refinancing below the collateral count | U16. Move cash after refinancing to the top bar. Show the adjusted collateral value below the item count. |
| Individual item names or a single change count in the confirmation dialog | U21. Show the count added first and the count removed second. |
| Separate full refinancing review screen or direct acceptance from settings | U20. Use a small confirmation dialog before acceptance. |
| Cash balances in the Loan details refinancing panel | U22. Keep available cash in the summary and projected cash on the refinancing screen. |
| Separate Payment schedule action and Total cost from today on Loan details | U22. Show Remaining interest and Total remaining repayment on Loan details. Keep the sum in the panel. Keep the payment frequency selector for new loans and refinancing. |
| Different names for equipment that secures a loan | U01, U22 and U23. Use Collateral in labels and messages. |
| Original repayment C with arrows between values | U23. Compare values under the same dark header band as U16. Keep cash after payment at the right of the summary. |
| Equal column widths or centered text in the loan summary | U19. Size columns to fit the content and left-align labels and values. |
| Variable cost headings and Total Savings | U18. Use Net Loan Cost. Show an increase in orange with a plus sign and a decrease in green with a minus sign. |
| Neutral or partial credit impact | R08. Count one new agreement. Preserve payment history. |
