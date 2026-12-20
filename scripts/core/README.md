# LFSO core

The core starts all registered modules. It supplies no gameplay settings. Each module owns a named record with a format version. The core rejects missing, duplicate and unknown module records. Gameplay data stays separate for each farm.

## Server

The server loads the save and checks the farm balances before first use. It records the last processed period. The server processes a period once and saves the records in `lfso.xml`. It first writes and reads back a second copy in `lfsoBackup.xml`. These files belong to the same game save. A checksum failure stops loading. Restore a consistent copy of the full save if the files disagree with the game.

The server resolves each request to the sender's farm. Only a farm manager can request an offer or payment. A view has a connection token and a farm revision. A transaction consumes its token. A finance change replaces the other open views on that farm. Each connection gets a new token. The server checks access again. It shares a sorted equipment list only for the same farm and revision during that request. It omits unchanged equipment only when the client can identify the previous view. An unknown base requires a new view. A separate identifier prevents a reply from a closed tab from replacing a new view. Repeated and outdated requests cannot apply the same transaction twice.

## Game menu

The client loads the LFSO frame on mission start. It registers the frame in position one and keeps the tab list and the page list in the same order. The other pages retain their relative order. A dedicated server loads no menu. The frame and field shortcut share the finance panel. The frame uses native footer actions. A dialog displays its own actions once. Loan, collateral and repossession lists each show up to five rows. The menu shares the draft with the field panel. It skips the hidden rows. The keypad reuses the background until the data changes. The frame builds draw commands and mouse targets on input or data changes. Drawing never requests farm data. Leaving the frame clears the view and restores the menu input handler.

The GUI input callback passes the analog flag to the active page. Verify the flag with each controller. If the game omits it, the page uses the same contextual axes for focus and field changes. Check the game menu before and after each test. The field shortcut keeps the compact keyboard panel.

## Client

The client requests the current view when the manager opens Finance. A change invalidates other open views of that farm. Each affected client requests a fresh view. Closing the panel releases the session. A farm change or loss of access clears the displayed data. A reconnect starts a new session. The client does not replay a payment or loan acceptance.

## Processing limits

There is no periodic network refresh or per-frame asset scan. Each month the server calculates farm totals in one pass through each asset collection. The panel draws only while open. Offer acceptance and payment stage a copy of the affected ledger. The parser limits the command length and pledge count. The transport caps a view at 1 MiB.

The transport sends a complete authorized view on refresh. Measure large inventories and concurrent open panels before release. The core does not provide an atomic transaction across the game save and its own files.
