# LFSO finance messages

**Development build 0.4.12.0**

A message should tell the player what to do or explain a consequence that the screen does not show. Omit repeated values and instructions that the controls already give. Keep separate risks separate.

| Screen | Previous messages | Current messages |
| --- | ---: | ---: |
| Loans with an active loan | 2 | 0 |
| Cash loan ready for review | 2 | 0 |
| Credit report with data | 5 | 2 |
| Available equipment with items | 1 | 0 |
| Repossession | 3 | 2 |

These examples use the same inputs in both builds. The [verification report](verification.md) includes all 38 simulated states.

The tables use the previous IDs for comparison. Shared wording appears once. Braces identify values that can change. Multiple loans can each have a default message. A selector appears only when two or more messages apply. The [menu](../scripts/modules/finance/Views.lua) and [field shortcut](../scripts/modules/finance/Panel.lua) use the same text where possible.

[Loan forms](#loan-forms-and-equipment) · [Loan details](#loan-details) · [Reviews](#reviews) · [Payments](#payments) · [Transaction results](#transaction-results) · [Access](#access-and-loading) · [Inline indicators](#inline-indicators)

## Overview and credit

Show each pending sale before any remaining debt. Show a transaction result before routine credit information. The Loans tab has no message bar.

| ID | When it applies | Display |
| --- | --- | --- |
| O01 F01 | Pending repossession | {loan}. Pay {amount} by the end of {month} to stop repossession. |
| O02 F02 | Sale incomplete | {loan}. The server will retry repossession at month-end. |
| O03 F03 | Debt after sale | {loan}. Pay the remaining {amount}. |
| F04 | Field shortcut only | Loan #{id} overdue. Pay {amount}. |
| O05 F05 | First eligible loan | You can refinance {loan}. |
| O07 F06 | Next rating available | At {score} points, new loans have {rate}% interest and a collateral limit of {limit}%. |
| C01 | Credit updates | Your score updates at month-end. |
| C04 | Credit mix | You keep credit mix points after payoff. |

The menu uses the loan type and number. The field shortcut uses Loan #{id} and adds “in default” to F01–F03. Its deadline is the end of this month. On the report, Credit mix selects C04. The other factors select C01. The list stays the same.

## Loan forms and equipment

| ID | When it applies | Display |
| --- | --- | --- |
| N01 | No eligible collateral | No eligible equipment. |
| N02 F08 | No selection on the loan form | Select equipment to secure the loan. |
| N03 E03 F09 S18 | Insufficient collateral | Select more collateral. |
| N04 R02 F10 S22 | Cash below the fee | Insufficient cash for the refinancing fee. |
| N07 | Net Loan Cost | Includes the fee and the change in interest. |
| N11 | Different payment frequencies, monthly equivalent | Current {amount}    New {amount} |
| E04 | Selection limit | Limit of 128 items. |
| E05 F11 F14 | More than one item in sale order | Item 1 sells first. |
| E08 F16 | Repossession, first warning | Ensure all marked equipment is unattached and all cargo is unloaded to avoid unintended losses. |
| E09 | Repossession, credit history | The default stays on record after payoff. |

## Loan details

| ID | When it applies | Display |
| --- | --- | --- |
| D02 S24 | Pending repossession | Pay in full to stop repossession. |
| D03 D04 S16 | Default blocks borrowing | Clear the default first. |
| D05 | Overdue payment | Pay the overdue amount first. |
| D06 | No eligible term | No term fits the 24-month extension limit. |
| D07 | No higher rating | This loan reached the highest rating. |
| D09 | Refinancing available | The fee is due at acceptance. |

## Reviews

The refinancing dialog shows R01 first. The cash loan review shows R03 first when it applies. N04 covers an unpaid fee.

| ID | When it applies | Display |
| --- | --- | --- |
| R01 F12 | Refinancing | You keep your payment history. Your score can fall at month-end. |
| R03 F13 | Excess collateral | The collateral value exceeds the loan by {amount}. |
| R04 | Cash loan, sale restriction | You cannot sell or trade collateral. |
| R05 | Cash loan, default risk | You can lose collateral if you default. |

## Payments

The payment form and confirmation use the same rules. The exact payoff action includes any remaining fraction of a currency unit.

| ID | When it applies | Display |
| --- | --- | --- |
| P01 S10 | Payment exceeds available cash | Insufficient cash. |
| P02 | Entry rounds to the payoff amount | Select “Use payoff amount” to close the loan. |
| P03 | Confirmation of rounded entry below payoff | A balance will remain. |
| P04 | Other invalid entry | Check the payment amount. |
| P05 F15 | Payoff during repossession | Payment stops repossession. The default stays on record. |
| P06 | Full payoff with collateral | Full payment closes the loan and releases all collateral. |
| P07 | Full payoff without collateral | Full payment closes the loan. |
| P08 | Payment with arrears | The oldest installment is paid first. |
| P09 | Extra payment on a current loan | Next payment of {amount} due {date or in N months}. |
| P10 | Partial payment on remaining default debt | The remaining balance stays in default. |

## Transaction results

O06 displays a result on Overview. N12 displays a reason for review on a restored form. Each uses the applicable text below or an existing warning. A matching warning appears once. The server keeps its original reasons. Unknown errors pass through unchanged.

| ID | When it applies | Display |
| --- | --- | --- |
| S01 | New cash loan accepted | Loan {id} funded |
| S02 | Refinancing accepted | Loan {id} refinanced |
| S03 | Payment accepted | Payment recorded |
| S04 | Sale order accepted | Sale order saved |
| S05 | Order contains invalid, missing or repeated items | Invalid order |
| S06 S09 S17 | Invalid selection or item | Check the collateral. |
| S07 | Loan is missing | Unknown loan |
| S08 | Unverified purchase | Purchase verification required. |
| S11 | Cash changed before confirmation | Cash changed. Check the balance. |
| S12 S14 S19 S26 | Expired request, expired offer or changed loan | Review the loan again. |
| S13 | Loan does not qualify | Refinancing unavailable |
| S15 | Invalid loan parameters | Invalid terms |
| S20 | Item value changed after review | Resale value changed |
| S21 | Deposit check in the purchase path, which is disabled for ordinary use | Insufficient down payment |
| S23 | Invalid payment or insufficient available funds | Check the amount and available cash |
| S25 | Payment omits accrued interest needed to close the loan | Include accrued interest |

Other replies use N03, N04, D02, D03 or P01. Purchase checks remain in the service. Ordinary purchase financing is unavailable.

## Access and loading

These states do not enter the message selector. Access loss has its own message.

| ID | When it applies | Display |
| --- | --- | --- |
| A01 | Request pending | Waiting for server |
| A02 | No service or no available finance view | Finance unavailable |
| A03 A08 | Different farm or expired session | Reopen finance. |
| A04 | Lost farm access | Farm access changed |
| A05 | Permission check failed | Farm manager permission required |
| A06 | Missing farm state | Farm unavailable |
| A07 | Missing, busy or stopped service | Service unavailable |
| A09 | Service request failed | Finance stopped. Check log. |
| A10 | Request cannot be decoded | Invalid command |
| A11 | Response exceeds the payload limit | View too large |

## Inline indicators

These cues appear in their own fields. They do not enter the message selector.

| ID | When it applies | Display |
| --- | --- | --- |
| I01 | Overview and Loans · current | All payments current |
| I02 | Overview and Loans · arrears without default | Overdue {amount} |
| I03 | Loans · default | Loan in default |
| I04 | Overview · projected cash includes pending sale payoff | Includes full payoff |
| I05 | Loans · empty list | No outstanding loans |
| I06 | Loan details and payment · current | Payments current |
| I07 | Loan details and payment · arrears | Overdue |
| I08 | Loan details, payment and due date · default | In default |
| I09 | Refinancing · loan qualifies | Available |
| I10 | Refinancing or borrowing blocked, or missing item | Unavailable |
| I11 | Required rating on Loan details | You need {points} more points to reach {rating}. |
| I12 | Credit terms · next rate | At {score} points, the rate falls to {rate}%. |
| I13 I15 | Credit terms or equipment, next limit | At {score} points, the limit rises to {limit}%. |
| I14 | Highest credit tier | Highest rating reached |
| I17 | Credit report without a statement | The first report is due at month-end. |
| I18 | Payment history · empty year | No payments recorded this year. |
| I19 | Debt-to-asset ratio · calculation | Divide total debt by total asset value. |
| I20 | Debt-to-asset ratio · effect | A lower ratio can increase your credit score. |
| I21 | Equipment · empty list | No eligible equipment |
| I22 | Repossession · locked items | Collateral marked for repossession {marked} of {count} |
| I23 | Repossession · deadline passed | Recovery incomplete |
| I24 | Payment keypad · amount exceeds cash | Insufficient cash |
| I25 | Payment keypad, entry resembles payoff | Cancel and select “Use payoff amount”. |
| I26 | Loan or collateral limit · no selection | Amber label and dash |
| I27 | Loan or payment amount exceeds its limit | Red limit label and value |
| I28 | Projected cash below zero or insufficient | Red projected amount |

The inventory excludes permanent field labels, controller hints, ledger entries and log output. The [previous inventory](https://github.com/Lemmiwinkzzzz/FS25_LFSO/blob/3703158cf041e11ccad75039e1c5f2d37a0c328f/qa/notifications.md) contains the original IDs.
