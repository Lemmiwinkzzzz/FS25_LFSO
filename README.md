<img src="art/icon.svg" alt="LFSO" width="112" align="right">

# Lemmi's Farm Systems Overhaul (LFSO)

**PC · Development build 0.3.0.0 · Lemmiwinkzzzz**

[Download the LFSO test package](FS25_LFSO.zip) · [Design decisions](docs/DESIGN_DECISIONS.md) · [Verification](qa/verification.md)

**Use a disposable save.** First use on an existing farm clears the standard loan and converts leased equipment to owned equipment. Default can permanently remove equipment and cargo. Back up the complete save before testing. Do not use this build on a live farm.

## Test scope

The core and finance module run together. The build includes cash loans, credit scoring, collateral order, payment collection, refinancing and default recovery. The menu uses development controls. The final layouts, controller keypad, detailed credit report and direct purchase financing remain incomplete. Live game, multiplayer and performance verification is pending.

Install the intact `FS25_LFSO.zip` in the mods folder. Enable LFSO on a test save. Use the same package on the server and each client.

- Open the first LFSO tab or press Left Alt + F in the field.
- Select **New cash loan**. Set the amount, term and payment frequency. Select equipment. Move a row to change sale order. Review the loan before acceptance.
- Open an agreement to make a payment, change the sale order or check refinancing eligibility. Review the fee and net cost before acceptance.
- For a default, read the first message. Open the loan and select **View repossession** if a sale is pending. Unload and detach marked equipment. Full payment before the deadline cancels repossession.
- In the field panel, use Up and Down to select a row. Use Left and Right to adjust it. Use Enter to activate and Backspace to return. In the menu, use the corresponding buttons.

Older development saves with overdue loans lack the original installment dates. This build rejects those records. Use a new test save.

## Development

Use Python 3 and Lua 5.4. The test runner can use the Lua 5.4 shared library.

```sh
python3 tools/test.py
python3 tools/build.py
python3 tools/build.py --check
```

The ZIP includes the descriptor, icon, menu layout and registered Lua files. Design records and tests stay outside the download.

See the [core](scripts/core/README.md) and [finance](scripts/modules/finance/README.md) notes.
