# LFSO core

The core starts all registered modules. It supplies no gameplay settings. Each module owns a named record with a format version. The core rejects missing, duplicate and unknown module records. Gameplay data stays separate for each farm.

## Server

The server loads the save and checks the farm balances before first use. It records the last processed period. The server processes a period once and saves the records in `lfso.xml`. It first writes and reads back a second copy in `lfsoBackup.xml`. These files belong to the same game save. A checksum failure stops loading. Restore a consistent copy of the full save if the files disagree with the game.

The server resolves each request to the sender's farm. Only a farm manager can request an offer or payment. A view has a connection token and a farm revision. A transaction consumes its token. A finance change replaces the other open views on that farm. Each connection gets a new token. The server checks access again. It shares a sorted equipment list only for the same farm and revision during that request. It omits unchanged equipment only when the client can identify the previous view. An unknown base requires a new view. A separate identifier prevents a reply from a closed tab from replacing a new view. Repeated and outdated requests cannot apply the same transaction twice.

## Game menu

The client loads the LFSO frame on mission start. It registers the frame in position one and keeps the tab list and the page list in the same order. The other pages retain their relative order. A dedicated server loads no menu. The frame and field shortcut share the finance panel. LFSO draws the controls in one row at the bottom right. The keypad and confirmations replace the page controls. The frame hides the game button panel on entry and restores its previous visibility on exit. Loan, collateral and repossession lists each show up to five rows. The menu shares the draft with the field panel. It skips the hidden rows. The keypad reuses the background until the data changes. The frame builds draw commands and mouse targets on input or data changes. Drawing never requests farm data. Leaving the frame clears the view and restores the menu input handler.

The GUI input callback passes the analog flag to the active page. Verify the flag with each controller. If the game omits it, the page uses the same contextual axes for focus and field changes. Check the game menu before and after each test. The field shortcut keeps the compact keyboard panel.

The active frame uses the gamepad list page actions for LT and RT. These triggers change the LFSO tab or move a row in an editable sale order. Each direction accepts one press. A new press requires a release. The frame listens for releases only while open. It accepts both the menu release and the input binding release. If neither arrives, a gap in the input samples can enable a new press. Continuous samples restart the gap measurement. Q and E retain the keyboard page actions. The game handles the controller bumpers outside dialogs. The keypad and confirmation dialogs block page changes. Back from Overview calls the native menu Back handler. Back from Loans and Credit report returns to Overview. The credit factor list uses D-pad selection and retains its row when focus leaves.

### Menu rendering

The page fills the full height to the right of the game tab rail. The bottom row uses the same page coordinates when a dialog is open. The 1380 × 760 coordinates define relative positions. The game area determines the display size. The mouse uses the inverse transform. Dialogs, icons and the score gauge use equal horizontal and vertical pixel scales.

The bottom row uses the height of the game button panel when available. It reads the first menu button's text size and weight. It reads the controller and keyboard sizes separately because a hidden button can retain its previous input mode. LFSO uses the same screen coordinates as the game. It does not apply the UI scale a second time. The text measurements stay in the cache until the dimensions or content change. The field shortcut uses the same sizing rules.

The tab uses the alpha channel of `gui/tab.dds`. The controller symbols and selection marks share `gui/menu.dds`. The frame loads one overlay for this texture. It reuses text measurements until a view or its dimensions change. Each dialog drops the background control list and overlapping labels before it draws the foreground on a separate layer.

The server uses `Vehicle:getFullName()` for the equipment label. It keeps the equipment ID for transactions. The client resolves a local vehicle and calls `Vehicle:getImageFilename()`. The frame adjusts the visible part of standard vehicle images once at load. Other paths keep the full image. The frame keeps at most five equipment overlays. Visible rows reuse the formatted resale and adjusted values while the item, score and price remain unchanged. A row move reuses the overlay. A row that leaves the visible area releases it. The frame releases all images when the list closes. A missing image does not disable the row.

In multiplayer, the equipment list can include a temporary numeric network reference. A change to that reference invalidates the cached list. Only the client loads the image. No image paths or textures cross the network. Transactions and saves still use the permanent equipment ID.

The field shortcut uses the menu text renderer and palette without loading any textures. It caches commands until the rows, selection, waiting state, heading, message or aspect ratio change. Closing it clears this cache. Both views measure long labels on first draw and after layout changes. They split text at a space when a second line is available.

The three interface DDS files ship with the source. To regenerate them, install Pillow and ImageMagick 7. Run `python3 tools/gauge.py` for the credit scale. The tab and controls also need Inkscape. Run `python3 tools/menu_art.py` for those two textures. Both scripts generate DXT5 files with mipmaps down to 1 × 1. The standard package checks do not need the graphics tools.

## Client

The client requests the current view when the manager opens Finance. A change invalidates other open views of that farm. Each affected client requests a fresh view. Closing the panel releases the session. A farm change or loss of access clears the displayed data. A reconnect starts a new session. The client does not replay a payment or loan acceptance.

## Processing limits

There is no periodic network refresh or per-frame asset scan. Each month the server calculates farm totals in one pass through each asset collection. The panel draws only while open. Offer acceptance and payment stage a copy of the affected ledger. The parser limits the command length and pledge count. The transport caps a view at 1 MiB.

The transport sends a complete authorized view on refresh. Measure large inventories and concurrent open panels before release. The core does not provide an atomic transaction across the game save and its own files.
