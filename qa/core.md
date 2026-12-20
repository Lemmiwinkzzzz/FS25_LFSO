# LFSO core test procedure

Use disposable saves. Repeat with single-player, a player host and a dedicated server. Use the same build on every connection.

| Case | Required result |
| --- | --- |
| New farm with a starting loan | Cash is unchanged. One loan exists. Initial credit includes starting property. Standard loan interest does not continue. |
| Existing farm on first use | Standard loan debt is zero. Previously leased equipment is owned. Check the shop, maintenance charges, client display and saved ownership. |
| Reload, new client and reconnect | No repeated initialization or duplicate funds. The manager sees the server balance and open agreements. |
| Two managers quote the same vehicle | Exactly one acceptance succeeds. The other view refreshes. A repeated message cannot create a second debt. |
| Manager loses rights or changes farm | Remove the old view. Reject the old offer. No data from the former farm appears. |
| Separate farms and farm deletion | Keep records independent. Remove records on farm deletion. Reusing an identifier cannot restore former debt. |
| Month boundary and year change | Process one payment cycle and one score update. Reload on each side of the boundary. Compare balances and pending credit. |
| Sale, trade, reset and replacement | Block disposal of pledged machines. Verify identity after a reset and a reload. Check every disposal route. |
| Default with cargo or operator | Verify the full warning month. Check driver exit, AI shutdown, detachment and removal at the deadline. Preserve unrelated equipment. Credit no cargo. |
| Default with surplus or shortfall | Credit the confirmed value once. Stop when covered. Pay surplus once or retain a zero-interest debt. |
| Save interruption and corruption | Detect a damaged record. Verify restoration from a full backup. Do not overwrite valid records with an empty ledger. |
| First menu tab | Check that LFSO appears first. Select all original pages. Close and reopen the menu. Check the selected page, names, icons and controller focus. |
| Menu and shortcut | Open each view in turn. Switch tabs with an offer open. Confirm that closing a view never accepts an offer. Verify one farm request per opening and no requests while idle. |
| Repeated panel and session changes | Verify controls on foot and inside a vehicle. Check keyboard conflicts and input rebinding. No stale callbacks or duplicate events. |
