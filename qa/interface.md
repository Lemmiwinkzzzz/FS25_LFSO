# LFSO finance interface review

The comparison uses the approved [screen decisions](../docs/DESIGN_DECISIONS.md#interface) and simulated draws from 0.4.4.0 and 0.4.5.0. FS25 must still confirm the final appearance.

| Area | Difference in 0.4.4.0 | Change in 0.4.5.0 |
| --- | --- | --- |
| Page spacing | The gap between the main panels and the message bar varied from 4 to 10 units. The two status bars had different heights. | Use a 12-unit gap and a 48-unit status bar on both pages. Keep the overview default warning in the message bar. |
| Text and color | Some totals used the same type as ordinary values. Credit terms used different colors on different pages. | Use bold totals and white amounts. Repeat the same credit rating color and mint terms. Use amber for cost increases and red for urgent actions. |
| Shape and focus | Large fields looked like buttons. A square focus outline covered rounded rows. | Frame editable values at the right. Keep labels visible and retain the full row for mouse input. Follow the shape of the row in lists. Use a triangle for warnings. |
| Overview and loans | Status, headings and column spacing changed between tabs. The empty list gave instructions for a loan that did not exist. | Align status bars, add a score-to-terms arrow and use fixed headings with row arrows. Keep five visible loans. Indicate how to start when no loans exist. |
| Loan settings and refinancing | The settings and cost totals ended at different heights. A locked balance looked like a normal field. | Keep selectors at the same positions on both forms. Show a lock with the balance. Align the two totals. Keep the signed payment change smaller than the payment. |
| Loan details and payment | Status occupied a data row. The totals had less emphasis than in the concept. | Place status next to the panel title. Align payment and interest totals. Show exact whole years for full-year terms and retain months for partial years. |
| Review and confirmation | The cash equation was left aligned across separated cells. The refinancing warning used a text character. | Center the three related amounts. Use matching confirmation headers, icons, totals and controls. Keep Back as the initial selection. |
| Equipment, sale order and repossession | Long names could shrink to fit a single line. The lock legend and count ran together. | Allow two lines without moving images, checkboxes, locks or prices. Separate the count from the legend. Show the current item and position during a move. |
| Credit report | Some lists had no header band. Weight, points and maximum points had little distinction. | Use common table headings and numeric columns across all five factors. Separate earned and maximum points. Retain the two-decimal ratio and point values. |
| Keypad, notices and controls | Some messages split at an arbitrary character count. The field shortcut used a separate palette. | Fit one or two lines in the same area. Keep the keypad information row fixed. Use the same color roles and selection treatment in the shortcut. |

## Control row and equipment labels in 0.4.6.0

Use one LFSO row for navigation and actions. Align the last action with the right edge of the message bar. Show only the controls for the active page, keypad or confirmation. Keep Back or Cancel at the right. A disabled action keeps its position. The field shortcut uses the same layout with its keyboard commands.

Use the full equipment name in the existing column. Allow a long name to use two lines. Keep the price, image, selection mark and lock in their original columns.

## Notification bars and controls in 0.4.7.0

All notification bars have a height of 56 logical units. Center the icon, heading and message vertically. Use the available width of the page or dialog. Keep one or two lines in view. For longer messages, advance by two lines every six seconds. Center the final line if it is alone. Keep focus, amounts and controls in position. Use the message selector to change to another message.

Leave the bottom row free of boxes around each control. Use 26 logical units between prompts when space permits. The mouse target extends halfway into each gap. Underline the selected confirmation action. Keep disabled actions dim.

## Notification alignment and row sizes in 0.4.9.0

Use the center of the bar to position the icon, title, message and selection counter. Apply the FS25 baseline offset to the text. With two lines, put their centers 12 logical units above and below the center of the bar. Repeat this check when the message changes to a single line.

Use 19 logical units for the regular label and bold value in a detail row. Apply this rule to the collateral count, release status, sale order and unavailable loan limit. Keep the last detail row free of a bottom line. Use 23 units for the amount in a monetary total. If a dash replaces the amount in a detail panel, use 19 units.

## Equipment, loan details and controls in 0.4.10.0

- On Available equipment, the heading starts at the left edge of the first image. The table uses the space for the sale order and the selection mark on the other screens. Show five rows before scrolling. Keep the Credit score panel above Borrowing capacity.
- Keep the center of the image frame on the center of the row. Use a 128 × 86 frame on Available equipment and a 112 × 74 frame on the other equipment lists. Use the proportions of the visible part of the texture.
- On Loan details, put the count and Change collateral sale order in a separate row below both panels. Check the count when a loan has zero, one and several items. Only an active loan with at least two items has a sale order control.
- The Overview gauge has no action. The Credit report tab opens the report. The left stick enters or leaves the factor list. D-pad up and down change the factor and the details together. The message and history controls keep their own D-pad actions.
- Check that each LT or RT press gives one tab or one row change. Hold the trigger across a server reply. Release the trigger and press again. Check B and Esc from a dialog, the loan list, Credit report and Overview.

## Controller, item values and messages in 0.4.11.0

- Press RT twice to move from Overview through Loans to Credit report. Press LT twice to return. Repeat this sequence. Hold each trigger for several seconds. Each hold should move one position. Repeat the check on a collateral list with at least three items.
- Check the two value columns on all equipment lists. At a score of 655, a resale value of $10,000 gives an adjusted value of $8,000. Reorder an item and check that both amounts stay with it. Check that a price change or a new credit rating updates the result.
- The credit report in this build had five messages. Use the 0.4.12.0 checks for the current list.
- Move focus across the other screens and scroll lists. The number of messages should remain unchanged until an action or a data change creates or clears a message.

## Short messages in 0.4.12.0

The 0.4.13.0 Message Bar checks supersede the empty states and single-warning counts below.

- Check Loans, Available equipment and a valid cash loan. Verify that the empty message area has no focus target. The controls must keep their position.
- Move through the five factors. The selected message positions should be 1, 1, 1, 2, 1. The total stays at 2. Change the message manually and move between sections. The message should stay selected until the factor changes.
- Reduce the resale value during review. Check that the form shows one warning if the amount now exceeds coverage. Correct the amount and check that the warning clears. If coverage is still sufficient, check for the price change message.
- Reduce available cash below the refinancing fee during review. Verify one fee warning and a disabled review action.
- Check each loan in default. Preserve the deadline and payoff amount on Overview. Check the cargo warning first on Repossession. Check the credit consequence second.
- Compare the field shortcut with the menu. Verify that a single message has no selector and a second message makes the selector available.

## Message Bar and collateral in 0.4.13.0

- Verify an information page on Loans, Available equipment and a ready cash loan. Change the selected field. Keep the page count stable. Read a summary during an active warning. Check the count and wrap in both directions. Repeat with the field shortcut.
- On a default, check the amount and deadline first on Overview. On Repossession, check the cargo warning first, credit consequence second and sale estimate third. Verify the complete credit report still has two pages.
- Compare Select collateral for a new loan and refinancing. Check the right panel from the credit score down to the loan amount. The amount must appear once. Check an empty selection, a shortfall and full coverage. Compare a fractional adjusted value with the whole-unit borrowing limit.
- Drag a selected row in both lists. Check the name, picture, prices, check mark and number together. Verify the insertion line, cancellation, focus after release and local draft. Check a list with more than five items. Change a resale value from another client during a drag. The old drag must stop.
- Check 1 month, 1 year, 1 year 1 month, 4 years 2 months and 20 years. Verify the two payoff columns at several scales. Keep the payment count numeric and the calendar date unchanged.

## Layout reference

The design grid is 1380 × 760 logical units. The page fills the area to the right of the game tab rail down to the bottom edge. The grid does not specify a fixed screen resolution.

- Keep 20 units at each page edge. Use 22 units of horizontal padding for panel titles. The two main form panels are 663 units wide with 14 units between them.
- Use 28 units for the page title, 23 for section titles, 19 for regular rows, 17 for table headings and 29 for summary amounts. Allow smaller labels on scales. Use a larger amount for cash after payments.
- Leave 12 units between the end of a main panel and the message bar. Use mint for a positive state, blue for information, amber for caution and red for a critical issue. Pair color with words, signs or a symbol.
- Keep one action per prompt. LT and RT change tabs or move a row. Read the label size, font weight, controller symbol width and height, and keyboard symbol text size from the game menu. Use uppercase labels. Center the symbols and labels at half the native panel height. The right margin is 12 logical units. At a reference height of 1080 pixels, the fallback sizes are 16 pixels for text, 30 pixels for the control canvas and 40 pixels for the row. Use 72% of the canvas for face buttons. The ring occupies 58 of the 64 source pixels. Keep the gaps equal. Reduce the gaps first. Scale the row together only if it still exceeds the available width or height.

See [verification](verification.md) for the test scope and live checks.
