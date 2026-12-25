<img src="art/icon.svg" alt="Lemmi's Farm Systems Overhaul (LFSO)" width="96" align="right">

# LFSO player guide

[Overview](README.md) · [Equipment market](#equipment-market-preview) · [Credit report](#credit-report) · [Multiplayer](#multiplayer)

## Install

**Back up your complete save first.** The first time you enable LFSO on an existing farm, it clears the standard loan and converts leased equipment to owned equipment.

Place `FS25_LFSO.zip` in your FS25 mods folder. Keep the ZIP intact. Enable LFSO when you load the farm. If you select a starting loan in a new game, the loan runs for 5 years with monthly payments.

## Equipment market preview

Use a copy of your save for this development build. The market save format changed in 0.5.0.2. Keep the original save if you want to return to an earlier build.

Open the used equipment tab in the shop. This preview lets you compare listings. It does not process a purchase.

- Use **LT** or **RT** on a controller or **Q** or **E** on a keyboard to switch between used equipment and new equipment offers.
- On **Used equipment**, use the left stick or **Tab** to move between category groups. Use the D-pad or arrow keys to select a category. Press **A** or **Enter**, or click the category, to see its listings. **Back** returns to that category in the grid.
- Use the left stick or **Tab** to move between **Brand**, **Sort by**, the listings and the Message Bar. Use the D-pad or arrow keys to change a value or select a listing. **N/A** means the brand is unavailable.
- With a mouse, click a listing to select it. Click the selected listing to see its configuration. Click **Service history** to see the available records.
- Compare the price with the same configuration when new. A green minus sign shows a discount. An orange plus sign shows a higher price.
- Read the seller's note and check the reported issues. Press **X** or **Space** to see available service records. A missing entry does not prove that the owner skipped a service.
- Press **A** or **Enter** to check the fixed configuration. Press **B** or **Esc** to go back.

The server updates the listings at month-end. All farms see the same prices. Filters and selections apply only to your screen.

## Open Farm finance

Open the first tab in the game menu. **Overview** shows your cash, payments due and borrowing capacity. Press **Left Alt + F** in the field to open the finance shortcut.

- Move the left stick between controls. Use the D-pad to change a value or move through a list.
- Press **LT** or **RT** to switch tabs. In the collateral list, these controls move an item up or down.
- Move to the **Message Bar** and press D-pad left or right to read each page. Warnings appear first. The page count includes the summaries.
- Press **B** or **Esc** in **Loans** or **Credit report** to return to **Overview**. Press it again to close the menu.

## Take out a cash loan

1. Select **New cash loan**. Enter a whole amount with the keyboard or press **A** to open the controller keypad.
2. Choose a term of 1, 2, 3 or 5 years. Select monthly or quarterly payments. Annual payments require a term of at least 2 years.
3. Select equipment as collateral. **Adjusted Value** shows how much each item contributes to your borrowing limit. You can select equipment before you enter the amount.
4. Set the sale order. Item 1 sells first. With a mouse, drag the handle beside a selected item and release it at the line. Selecting an item does not move it.
5. Check the payment, first due date and total interest. Review the loan before you confirm it.

To change the order later, open the loan and select **Change collateral sale order**.

## Make a payment

LFSO collects scheduled payments automatically. If cash is insufficient, LFSO retries each month, starting with the oldest unpaid installment on the loan.

Open **Loans**, select the loan and choose **Make a payment**. You can pay extra without a fee. Select **Use payoff amount** to clear the exact balance, even if the displayed amount is rounded.

## Credit report

LFSO calculates your first score after the farm starts. The score ranges from 300 to 850. It updates at the end of each month. Use D-pad up or down to check payment history, debt-to-asset ratio, credit history length, credit mix and recent agreements.

| Credit score | Rating | Annual interest rate | Collateral limit |
| ---: | --- | ---: | ---: |
| 300–579 | Poor | 8% | 75% |
| 580–669 | Fair | 7% | 80% |
| 670–739 | Good | 6% | 85% |
| 740–799 | Very good | 5% | 90% |
| 800–850 | Exceptional | 4% | 95% |

The rate applies to new loans. Existing loans keep their fixed rate. The collateral limit is the percentage of the equipment's resale value that you can borrow.

## Refinance a loan

A new highest credit rating for a loan can unlock refinancing. Unused opportunities do not accumulate. A drop in rating cancels an unused opportunity. Bring overdue payments up to date before you refinance.

Check the fee and **Net Loan Cost**. The fee is 1,000 plus 2% of the outstanding balance, paid from farm cash. A negative **Net Loan Cost** means you save money after the fee. A positive value means you pay more.

## Default and repossession

If an installment remains unpaid 3 months after its due date, the loan goes into default. If the loan has collateral, select **View repossession**. Pay the full balance by the end of the following month to stop the sale. The default stays on the credit record.

**Detach all marked equipment and unload all cargo before repossession.** Equipment can be removed while in use. Cargo can be lost.

LFSO sells equipment in the order you set until the debt is paid or no collateral remains. The farm keeps any excess proceeds. You still owe any remaining balance.

## Multiplayer

Use the same ZIP on the server and every player's PC. Farm managers can manage loans for their own farm. If the cash balance or equipment value changes during a transaction, review the updated figures before you confirm.
