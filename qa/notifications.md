# LFSO notification inventory

**Development build 0.4.11.0**

This inventory covers the player messages in the finance menu and the field shortcut. It also includes status bars, inline warnings, disabled feature responses and access errors. It excludes ordinary field labels, control hints, ledger entries and developer log output. Braces mark values supplied by the game or the farm. Spacing is normalized. Each ID identifies a message or a conditional version of a message.

[Overview and loans](#overview-and-loans) · [Credit report](#credit-report) · [Loan settings](#loan-settings) · [Equipment](#equipment) · [Loan details](#loan-details) · [Reviews](#reviews) · [Payments](#payments) · [Status and inline text](#status-and-inline-text) · [Field shortcut](#field-shortcut) · [Server replies](#server-replies) · [Access and loading](#access-and-loading)

The source defines the available messages. This list does not imply that every error can occur during normal play. A screen can have no messages. A single message has no selector. Navigation can select a different message in the same list. An action or a change in farm data can change the list.

## Overview and loans

Source files include [Views.lua](../scripts/modules/finance/Views.lua) and [Panel.lua](../scripts/modules/finance/Panel.lua). On Overview, pending sales precede unpaid balances. Each loan in default can have its own message.

| ID | Title and condition | Message |
| --- | --- | --- |
| O01 | Loan in default · sale pending | Pay {amount} on {loan} before the end of {month and year or this month} to stop repossession. |
| O02 | Loan in default · sale deadline reached | {loan} recovery is incomplete. The server will retry at month-end. |
| O03 | Loan in default · unpaid balance after sale | {loan} has an unpaid balance of {amount}. |
| O04 | New loans · any default | You cannot borrow while a loan is in default. |
| O05 | Refinancing · first eligible loan, no default | {loan} can be refinanced. Check the fee and remaining cost. |
| O06 | Farm finance · result from the server | {result from Server replies} |
| O07 | Credit score · higher rating available | At {score} points, new loans have a {rate}% annual rate and a {limit}% collateral limit. Existing rates stay fixed. |
| O08 | Credit score · highest rating | Your rating gives you the lowest rate and highest collateral limit for new loans. |
| L01 | New cash loan · empty loan list | Select New cash loan to choose an amount, loan term and collateral. |
| L02 | Loan details · at least one loan | Select a loan to view its payments, collateral and refinancing options. |
| L03 | Payments · at least one loan | The next payment includes interest. The last payment clears the balance. |

## Credit report

A completed report has five messages. C05 and C06 share the last position. Payment history and Recent agreements select C01. Debt-to-asset ratio selects C02. Credit history length selects C03. Credit mix selects C04. C00 appears alone before a report is available.

| ID | Title | Message |
| --- | --- | --- |
| C00 | Credit report | The first breakdown will be available at month-end. |
| C01 | Credit updates | New agreements and payments affect your score at month-end. |
| C02 | Credit score | The five factors add {points} points to the base score of 300. The total rounds to {score}. |
| C03 | Credit history | Credit history grows each month, even without a loan. |
| C04 | Credit mix | You earn points once per loan type. You keep the points after you pay off the loan. |
| C05 | Credit terms · higher rating available | At {score} points, new loans have a {rate}% annual rate and a {limit}% collateral limit. Existing rates stay fixed. |
| C06 | Credit terms · highest rating | Changes to your credit score do not change the rate on existing loans. |

## Loan settings

The first applicable condition from N01 through N05 takes priority on New cash loan or Refinance loan. N07 through N11 apply to refinancing.

| ID | Title and condition | Message |
| --- | --- | --- |
| N01 | Equipment · empty list | No eligible equipment is available for collateral. |
| N02 | Collateral required · no selection | Select equipment before you review the loan. |
| N03 | Insufficient collateral · amount exceeds coverage | Select more equipment or reduce the loan amount. |
| N04 | Insufficient cash · fee exceeds cash | The farm must pay the refinancing fee in full. |
| N05 | Sufficient collateral · cash loan ready for review | The selected collateral covers the loan. You can review the loan terms. |
| N06 | Credit score · current terms | Your rating sets the {rate}% annual rate and the {limit}% collateral limit. |
| N07 | Net Loan Cost · no change | The total cost is unchanged. The new total includes the {fee} cash fee. |
| N08 | Net Loan Cost · nonzero change below the display threshold | The change in total cost is less than one unit. The new total includes the {fee} cash fee. |
| N09 | Net Loan Cost · increase | You pay {amount} more over the full term. The new total includes the {fee} cash fee. |
| N10 | Net Loan Cost · decrease | You pay {amount} less over the full term. The new total includes the {fee} cash fee. |
| N11 | Payment change · payment frequency changes | Monthly amounts for comparison Current {amount} New {amount} |
| N12 | Review required · a change affects the loan form or a payment | {result from Server replies} |

## Equipment

Available equipment, Select collateral, Collateral sale order and Repossession use the same value columns. The cargo warning has priority on the repossession screen with marked items.

| ID | Title and condition | Message |
| --- | --- | --- |
| E01 | Equipment · empty list | No eligible equipment is available. Return to the previous screen. |
| E02 | Collateral required · selection is empty | Select equipment before you review the loan. |
| E03 | Insufficient collateral · selection is too small | Select more equipment or reduce the loan amount. |
| E04 | Collateral · selection limit reached | You can select up to 128 items. |
| E05 | Sale order · selection or order list | If the farm defaults, item 1 sells first. Move an item to change the sale order. |
| E06 | Adjusted Value · available equipment or selection | Your credit score sets Adjusted Value at {limit}% of resale value. The loan limit uses the unrounded total. |
| E07 | Adjusted Value · sale order or repossession | Your credit score sets Adjusted Value at {limit}% of resale value. The sale estimate uses resale value. |
| E08 | Risk of cargo loss · repossession | Ensure all marked equipment is unattached and all cargo is unloaded to avoid unintended losses. |
| E09 | Full payment · repossession | Full payment releases the collateral. The default stays on your credit record. |

## Loan details

| ID | Title and condition | Message |
| --- | --- | --- |
| D01 | Collateral · multiple items, current loan, no default | If the lender repossesses equipment, the sale follows the order you set. |
| D02 | Loan in default · sale pending | Pay the full balance to stop repossession. |
| D03 | Loan in default · unpaid balance after sale | Pay the remaining debt to restore access to new loans. |
| D04 | Refinancing · another loan in default | Clear the default balance before refinancing. |
| D05 | Overdue · unpaid installment | Pay the overdue amount to bring the loan up to date. |
| D06 | Refinancing · term restriction | No available term fits the remaining time plus 24 months. |
| D07 | Refinancing · no higher rating available | This loan has already reached the highest rating. |
| D08 | Loan terms · refinancing available | Annual payments require a term of at least 24 months. |
| D09 | Cash fee · refinancing available | Pay the base fee and 2% of the loan balance when you accept refinancing. |

## Reviews

| ID | Title and condition | Message |
| --- | --- | --- |
| R01 | Credit score · confirmation of refinancing | Refinancing keeps your payment history. Your credit score can decrease at month-end. |
| R02 | Refinancing fee · insufficient cash at confirmation | Insufficient cash for the refinancing fee. |
| R03 | Excess collateral · either loan review, an item can be omitted | The collateral value exceeds the loan by {amount}. |
| R04 | Collateral · cash loan review | Equipment used as collateral cannot be sold or traded until it is released. |
| R05 | Default risk · cash loan review | If the loan enters default, the farm can lose the collateral. |

## Payments

The amount screen and confirmation share the primary message. The title is **Payment amount** for invalid input, **Full payment** for the exact payoff, or **Extra payment** for a partial payment. The first applicable condition from P01 through P10 determines the text. P11 is a separate message on the amount screen.

| ID | Condition | Message |
| --- | --- | --- |
| P01 | Payment exceeds available cash | Insufficient cash. |
| P02 | Entry looks like the full payoff after rounding | To close the loan, select “Use payoff amount”. |
| P03 | Confirmation of a rounded amount below the exact payoff | A balance will remain after this payment. |
| P04 | Other invalid payment | Check the available cash, payment amount and full payoff amount. |
| P05 | Full payoff during repossession | Payment cancels repossession. The default stays on your record. |
| P06 | Full payoff with collateral | Full payment closes the loan and releases all collateral. |
| P07 | Full payoff without collateral | Full payment closes the loan. |
| P08 | Partial payment with arrears | Payments clear the oldest unpaid installment first. |
| P09 | Partial payment on a current loan | The next payment of {amount} is due {month and year or in N months}. |
| P10 | Partial payment on remaining default debt | The remaining balance stays in default. |
| P11 | Collateral · partial payment with collateral | Full payment releases the collateral. A partial payment keeps it on the loan. |

## Status and inline text

These indicators are outside the notification selector. They do not change the message count.

| ID | Location or condition | Text or visual indication |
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
| I13 | Credit terms · next collateral limit | At {score} points, the limit rises to {limit}%. |
| I14 | Credit terms or Credit report · highest rating | Highest credit rating reached. / Highest rating reached |
| I15 | Available equipment · next collateral limit | At {score} points, the collateral limit rises to {limit}%. |
| I16 | Available equipment · highest rating | Your credit score gives you the highest collateral limit. |
| I17 | Credit report · no statement | No monthly credit report available. |
| I18 | Payment history · empty year | No payments recorded this year. |
| I19 | Debt-to-asset ratio · calculation | Divide total debt by total asset value. |
| I20 | Debt-to-asset ratio · effect | A lower ratio can increase your credit score. |
| I21 | Equipment · empty list | No eligible equipment |
| I22 | Repossession · locked items | Collateral marked for repossession {marked} of {count} |
| I23 | Repossession · deadline passed | Recovery incomplete |
| I24 | Payment keypad · amount exceeds cash | Insufficient cash |
| I25 | Payment keypad · rounded entry resembles payoff | For full payment, cancel and select “Use payoff amount”. |
| I26 | Loan or collateral limit · no selection | Amber label and dash |
| I27 | Loan or payment amount exceeds its limit | Red limit label and value |
| I28 | Projected cash below zero or insufficient | Red projected amount |

## Field shortcut

The field shortcut uses [Panel.lua](../scripts/modules/finance/Panel.lua). It shares the server replies and access messages below. A pending sale or shortfall can also appear on the selected loan.

| ID | Condition | Message |
| --- | --- | --- |
| F01 | Sale pending | Loan #{id} in default. Pay {amount} before the end of this month to stop repossession. |
| F02 | Sale deadline passed | Loan #{id} in default. Recovery incomplete. The server will retry at month-end. |
| F03 | Remaining debt | Loan #{id} in default. Balance due: {amount} |
| F04 | Payment overdue | Loan #{id} overdue. Pay {amount} to bring it current. |
| F05 | Refinancing available | Loan #{id} can be refinanced. Compare the cost before you accept. |
| F06 | Borrowing available | Your credit rating sets the rate and the {limit}% collateral limit. |
| F07 | Borrowing blocked | You cannot borrow while a loan is in default. |
| F08 | Loan form · no selection | Collateral required. Select equipment before review. |
| F09 | Loan form · inadequate collateral | Insufficient collateral. Reduce the amount or select more equipment. |
| F10 | Loan form or refinancing review · insufficient cash | Insufficient cash for the refinancing fee. |
| F11 | Loan form · selection and coverage valid | Sale order runs from top to bottom. Move a row to change its position. |
| F12 | Refinancing review | Refinancing keeps your payment history. Your credit score can decrease at month-end. |
| F13 | Cash loan review · excess collateral | The collateral value exceeds the loan by {amount}. |
| F14 | Edit sale order | Move a row to change its position. The first item sells first. |
| F15 | Confirm payment during repossession | Full payment cancels repossession. The default stays on your record. |
| F16 | Repossession | Ensure all marked equipment is unattached and all cargo is unloaded to avoid unintended losses. |

## Server replies

[Service.lua](../scripts/modules/finance/Service.lua) and [Finance.lua](../scripts/modules/finance/Finance.lua) supply transaction results. The client can display them under Farm finance on Overview or Review required on a restored form. The field shortcut can show the same result. S26 originates on the client when it restores a changed offer.

| ID | Condition | Message |
| --- | --- | --- |
| S01 | New cash loan accepted | Loan {id} funded |
| S02 | Refinancing accepted | Loan {id} refinanced |
| S03 | Payment accepted | Payment recorded |
| S04 | Sale order accepted | Sale order saved |
| S05 | Order contains invalid, missing or repeated items | Invalid order |
| S06 | Invalid equipment selection request | Invalid selection |
| S07 | Loan is missing | Unknown loan |
| S08 | Direct purchase request without a verified purchase | Purchase financing requires a verified purchase |
| S09 | Unknown item index | Invalid item |
| S10 | Cash changed and is insufficient | Insufficient cash. Review the amount again. |
| S11 | Other change to cash during review | Cash changed. Review the new balance before confirming. |
| S12 | Request no longer applies | Request expired |
| S13 | Loan does not qualify | Refinancing unavailable |
| S14 | Loan type, amount or cost has changed | Loan changed |
| S15 | Invalid loan parameters | Invalid terms |
| S16 | Default blocks borrowing | Clear the default first |
| S17 | Ineligible or missing collateral | Check the collateral |
| S18 | Amount exceeds adjusted collateral | Insufficient collateral |
| S19 | Offer revision is stale | Offer expired |
| S20 | Item value changed after review | Resale value changed |
| S21 | Deposit check in the purchase path, which is disabled for ordinary use | Insufficient down payment |
| S22 | Cash does not cover the fee | Insufficient cash for the refinancing fee |
| S23 | Invalid payment or insufficient available funds | Check the amount and available cash |
| S24 | Attempt to make a partial payment during repossession | Only full payoff can cancel a pending sale |
| S25 | Payment omits accrued interest needed to close the loan | Include accrued interest |
| S26 | Offer changed during editing | Loan details changed. Review the updated terms. |

## Access and loading

Sources include [Core.lua](../scripts/core/Core.lua), [Runtime.lua](../scripts/core/Runtime.lua), [Network.lua](../scripts/core/Network.lua) and [Panel.lua](../scripts/modules/finance/Panel.lua). These messages can replace the normal finance view. A client can discard a late response before display.

| ID | Condition | Message |
| --- | --- | --- |
| A01 | Request pending | Waiting for server |
| A02 | No service or no available finance view | Finance unavailable |
| A03 | Unexpected farm in the response | Farm changed |
| A04 | Lost farm access | Farm access changed |
| A05 | Permission check failed | Farm manager permission required |
| A06 | Missing farm state | Farm unavailable |
| A07 | Missing, busy or stopped service | Service unavailable |
| A08 | Stale session, token or farm revision | View expired. Reopen finance. |
| A09 | Service request failed | Finance stopped. Check log. |
| A10 | Request cannot be decoded | Invalid command |
| A11 | Response exceeds the payload limit | View too large |
