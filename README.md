<img src="art/icon.svg" alt="LFSO" width="112" align="right">

# Lemmi's Farm Systems Overhaul (LFSO)

**PC · Development build 0.4.13.0 · Lemmiwinkzzzz**

[Download the LFSO test package](FS25_LFSO.zip) · [Design decisions](docs/DESIGN_DECISIONS.md) · [Interface review](qa/interface.md) · [Message Bar](qa/notifications.md) · [Verification](qa/verification.md)

**Use a disposable save.** First use on an existing farm clears the standard loan and converts leased equipment to owned equipment. Default can permanently remove equipment and cargo. Back up the complete save before testing. Do not use this build on a live farm.

## Test scope

The core and finance module run together. The build includes cash loans, credit scoring, collateral order, payment collection, refinancing and default recovery. The first menu tab includes the overview, loan list, credit report, shared collateral list and controller keypad. Direct purchase financing remains disabled. Live game, multiplayer and performance checks are pending.

Install the intact `FS25_LFSO.zip` in the mods folder. Enable LFSO on a test save. Use the same package on the server and each client.

- Open the first LFSO tab. Press B or Esc in Loans or Credit report to return to Overview. Press B or Esc in Overview to return to the game. Left Alt + F opens the field shortcut.
- Select **New cash loan**. Set the amount, term and payment frequency. Select equipment. Move a row to change sale order. Review the loan before acceptance.
- Open **Loans** to see five agreements at a time, oldest first. Open an agreement to make a payment, check refinancing or use **Change collateral sale order** in the separate Collateral row. Check the fee and net loan cost before acceptance.
- The Overview gauge shows the score only. Open **Credit report** and use D-pad up and down to select one of the five factors. Use the left stick to move between the list, payment history and messages. The report uses the last completed calculation. A change of factor selects its message in the same list. Pending events appear after month-end.
- LFSO shows the controls in one row at the bottom right. The row uses the game menu text and icon sizes when available. The underline shows the action that A or Enter will select. Payment and refinancing confirmations start on **Back**. The game controls return when you leave the tab.
- The **Message Bar** shows warnings first. The page count includes the summaries. Move the left stick to the selector. Use D-pad left or right to read the other pages. A single page has no selector. Text longer than two lines advances every six seconds.
- On **Select collateral**, compare **Collateral value** with **Loan amount**. The adjusted value uses the current collateral limit. The maximum cash loan rounds down to a whole currency unit.
- To change the sale order with a mouse, drag the handle beside a selected item. The row follows the pointer. Release at the line to move it. Press Esc or release outside the list to cancel. A farm update cancels an active drag.
- Durations use years and months. For example, 50 months appear as **4 years 2 months**. Payment counts and calendar dates keep their own formats.
- Use the left stick to move focus. Use the D-pad to change a selection or scroll a list. Use LT for the previous tab and RT for the next tab. In a sale order list, LT moves the highlighted item up and RT moves it down. Release the trigger before each move. Use Q and E on the keyboard.
- Select **View equipment** to see eligible equipment, credit score and borrowing capacity. The **Adjusted Value** column shows the resale value of each item multiplied by the current collateral limit. The loan limit uses the unrounded total. A sale uses resale value. Equipment names include the brand when available. Equipment images have a mint border for selected collateral and a red border for items marked for repossession. A dash indicates that the image is unavailable.
- Type amounts directly on a keyboard. On a controller, press A on an amount to open the keypad. Y accepts the amount. A separate confirmation is required for a transaction.
- If cash or collateral changes during review, check the updated amounts and confirm again. The server cancels the old offer.
- For a default, read the first message. Open the loan and select **View repossession** if a sale is pending. Unload and detach marked equipment. Full payment before the deadline cancels repossession.
- In the field panel, use Up and Down to select a row. Use Left and Right to adjust it. Use Enter to activate and Backspace to return. In the menu, use the corresponding buttons.

The earliest test saves lack installment dates. The build rejects these records if a loan is overdue. Saves from 0.3.0.0 retain the last score. The first detailed report for those saves becomes available at the next month-end.

The server supplies payment dates when the calendar is available. Otherwise the menu shows relative dates. Check the year change in FS25. Enter whole currency units. The menu rounds money to the nearest unit and rounds borrowing limits down. Calculations retain cents. Select **Use payoff amount** to clear the exact balance. Verify the display and input bindings in FS25.

## Development

Use Python 3 and Lua 5.4. The test runner can use the Lua 5.4 shared library.

```sh
python3 tools/test.py
python3 tools/build.py
python3 tools/build.py --check
```

The ZIP includes the descriptor, icon, menu graphics, credit scale, menu layout and registered Lua files. Design records and tests stay outside the download.

See the [core](scripts/core/README.md) and [finance](scripts/modules/finance/README.md) notes.
