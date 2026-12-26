# LFSO 0.5.0.3 verification

The automated checks use Lua with a simulated game interface. No in-game acceptance result is available.

| Feature | Automated coverage | In-game evidence required |
| --- | --- | --- |
| Credit | 120 starting cases, five factor contributions, deferred payoff, monthly history, year change, save migration and report isolation | Check initial property timing, score agreement and server time at month-end. |
| Lending | 265 valid schedules across four loan types. Five annual one-year cases rejected. Purchase payout blocked. | Verify money display, loan replacement, ownership and quote time. |
| Refinancing | Rating high, expiration, changed price, insufficient fee, two managers, duplicate acceptance and reload | Verify actual cash posting, collateral changes, stale offers, response time and month-end cost. |
| Default | Monthly retries, final payment, full warning month, escrow payoff, sale order, incomplete inventory, missing IDs, failed removal, surplus and shortfall | Measure server and client cost. Verify that only eligible property leaves the farm. |
| Multiplayer | Simulated host, remote manager, repeat request, permission loss and dedicated restart | Verify late joins, farm changes, actual event sizes, permissions and simultaneous actions. |
| Save | Round trip, corrupt record, restart and first-use conversion | Check save duration, XML handling, restarts and interrupted saves. |
| Menu | Simulated first position, page order, navigation, remote updates, rebind, denial, late reply, cleanup and dedicated startup. No extra requests during 120 draws. | Confirm first position, icon, tab switching, mouse and controller focus, pause behavior, frame time and traffic. |
| U07–U26 | Simulated direct input, analog and digital navigation, keypad limits, cancellation, five-row scrolling, repeated equipment moves, payment and refinancing reviews, default warnings and empty lists | Check native bindings, mouse drag, glyphs, dialog focus and calendar labels. Test a refresh during editing on two clients. |
| Panel | Navigation, quote and acceptance through simulated input | Check layout, translations, resolution, key conflicts and frame time. |

## Used equipment tab and textures

**Incident in 0.5.0.0** — The FS25 1.26.0.0 log showed that LFSO loaded. The standard sale page stayed visible. The log contained no LFSO script error and nine raw texture warnings. The earlier test used an assumed frame name. With the `pageUsedSale` reference, the earlier code failed to open the market in the simulation. It could also open on an unrelated page named Sale.

**Regression tests in 0.5.0.1** — The simulated shop opens the market when the active page matches the registered frame. The test checks an unnamed frame, an unrelated sale, a closed shop, delayed registration, a replacement frame and an exact control ID when the reference is absent. The native draw function and controls return on exit. After the first load, 100 updates and draws generated no further requests, image loads, text measurements, catalog scans or log entries.

**Textures** — The package contains DXT5 versions of `tab.dds`, `menu.dds` and `creditScale.dds`. The three files total 415,536 bytes before ZIP compression. The previous files totaled 1,616,936 bytes. All 27 mipmap levels decoded through 1 × 1. At full resolution, every fully transparent and fully opaque pixel retained its original alpha value. Compression can change intermediate opacity and color values.

**Live checks still required** — Open Used Vehicle Sale in the shop on a test save. Verify the LFSO equipment market, then switch to another shop tab and back. Repeat on a connected client. Check the tab icon, button symbols and credit scale at different interface sizes. Check that the nine raw texture warnings do not recur.

In `log.txt`, search for `LFSO market |`. Check for callback installation, detection of `pageUsedSale`, a listing count and completion of the first draw. On a remote client, the first draw can occur before the listings arrive. If the tab stays unchanged, retain the lines with the shop page ID, name and root. A dedicated server has no shop display.

## Equipment market preview

**Automated checks** — The market fixture covers 96 eligible categories and 24 monthly updates. It checks eligibility, duplicates, option sets, price variation, missing records, expiration, save upgrades and repeat loads. A simulated remote client receives the public inventory in parts. The test checks a cached response, a delayed close, a catalog mismatch and an existing finance session. A market request cannot authorize a financial transaction.

**Store layout and input in 0.5.0.3** — The [market tests](../tests/market.lua) simulate ordered groups with six and ten categories. They check a partial row, category images, the missing brand label, the return position and the two listing controls. They also check the note text for beet loading and unknown equipment, complete quotation marks and the text bounds. The tests cover a switch from D-pad to stick without a clock advance, repeated input, tabs, service records, configuration details and a catalog error.

The simulator sends mouse events to the listener before the controller. It checks clicks on the rail, categories, filters, listings, tabs, the inactive Service history summary, scroll bar and footer. It checks canceled clicks and the return to the original listener. Listing clicks and text checks cover 4:3, 16:9, 21:9 and 32:9. The [FS25 GUI reference](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=436) describes mouse dispatch at lines 690–702 and control input at lines 830–869. The [store reference](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=75&class=609) describes category names, titles, images, types and insertion order at lines 390–419.

**Performance** — The test limits the market to 18 visible category images or 6 visible listing images and one shared interface texture. After layout, 100 updates and draws on each grid caused no additional market requests, texture loads, text measurements or catalog scans. These results do not measure game frame time.

**Inventory sample** — A 60-month simulation used catalog names, categories and base prices for 606 eligible models in 101 categories. The sample excluded configuration data. Used inventory ranged from 0 to 20 listings per category. Approximately 52% of the category counts were between 1 and 5. The first snapshot had 132 listings and 6,641 bytes of public data before protocol overhead. The seller notes had 118 distinct texts.

**Category size** — In a separate 10,000-month simulation, the rice harvester category had one eligible model. It was empty for 8,700 months and had one listing for 1,300 months. Small tractors had 22 eligible models and showed 1 to 5 listings for 7,183 months. These counts include listings that remained from previous months. They differ from the target weights in M12.

**Upgrade** — Loading a simulated 0.5.0.2 save preserved the public data for all 793 used listings. The same data survived a save and reload. All original used listings expired by month 5. Market save format 3 changes the terms on existing new offers. Keep a copy of the original save.

**Offers** — The tests check all three financing plans, fixed and adjustable configurations, scheduled and split early payments, and refinancing. The multiplayer simulation checks that the shared inventory excludes farm scores and that the preview clears private terms after a loss of permission. These tests do not cover equipment delivery or purchase.

**In-game checks still required**

1. Use a copy of a finance save. Check the existing loan balance, credit score and collateral before and after a save and reload. Keep an original copy for a return to the finance build.
2. Open and close the used equipment tab. Check the tab rail, footer, controller, keyboard and mouse. Open another shop page and check its original controls. Check that the preview cannot start a purchase.
3. Compare the group headers, category images and order with the standard Vehicles tab. Test a large catalog. Check long names, configuration details, missing images and used listings with no records. Check the Message Bar and scrolling across display sizes.
4. Compare the same listing on two clients. Open a finance quote on one client. Change month with a service record open. Check expiration, refresh, late join, reconnect and server restart.
5. Click several cards, return to the category grid and check the selected position. Test the left stick directly after the D-pad. Verify that the hidden sale list does not receive a click.
6. Measure the first open, filter changes, repeated scrolling, month-end, network traffic and memory after close. Check the game log for script errors and texture warnings.
7. Check the counts on empty and populated categories. Check that X, Space and the footer open Service records. A click on the Service history summary must have no effect.
8. Compare the same offer on two farms with different scores. Change a configuration and check the price and payments. Check the locked offer. Remove manager access with the offer open and check that the farm rate disappears.

## Message Bar, collateral and durations in 0.4.13.0

**Coverage.** The simulations checked 38 interface states and 194 focus positions. The 35 page and dialog states had a Message Bar. The three keypad states kept their own information row. Focus changes preserved the page count. Warnings preceded the summary. The field shortcut reused the existing equipment list when the player changed pages.

**Layout.** The tests covered six resolutions, three interface scales and two input modes. The 1,368 cases had no detected text overlap or control text size reduction. The tests checked the order of all six summary entries and a single Loan amount label. They also checked a refinancing comparison of 4 years 2 months and 3 years, including singular, zero and whole-year duration cases.

**Reordering.** The input tests tracked the row text, picture, insertion line and draft order. They checked movement in both directions, cancellation, focus after release and a price change during a second client's payment. That update cancelled the drag. The draft kept the correct equipment after its list index changed.

**Performance.** The drag simulation used 10, 100, 500 and 1,000 items. Each run used five equipment images. Movement caused no image loads, image deletions, text measurements, currency formatting, inventory scans or server requests. Drawing counts exclude the five equipment pictures.

| Select collateral | Text, rectangle and interface image calls per frame with 1,000 items |
| --- | ---: |
| 0.4.12.0 idle, empty selection | 110 |
| 0.4.13.0 idle, empty selection | 120 |
| 0.4.13.0 during mouse drag | 124 |

**Multiplayer.** A payment with four simulated farm managers and 1,000 items used one inventory scan and four replies in both builds. The replies totalled 1,387 payload bytes in each run. All four cash balances agreed. This build changes no server calculations, saved data or network fields.

**Live checks.** Verify the [interface checks](interface.md#message-bar-and-collateral-in-04130) on a host and a remote client. Confirm mouse movement, text and image layering, release outside the list and frame time. The simulations cannot verify the game renderer or its input events.

## Short notifications in 0.4.12.0

The comparison used the same 38 simulated states for both builds. Each state contributed its complete menu message list once. The count includes separate states for the five credit factors. It does not measure how often players see messages in a game.

| Measure | 0.4.11.0 | 0.4.12.0 |
| --- | ---: | ---: |
| Menu message conditions in the [inventory](notifications.md) | 64 | 42 |
| Messages across the 38 states | 79 | 35 |
| Median words per message | 12 | 7 |
| States with no message | 3 | 13 |
| Messages on each completed credit report | 5 | 2 |

The inventory count uses the same menu IDs in each build. It includes the two locations for server replies. Shared text appears once with all applicable IDs. The earlier 145 entries also included inline indicators, the field shortcut, transaction results and access errors. The length check counts words separated by spaces in the displayed body. It excludes titles and counters.

**Navigation and layout.** The list stayed stable across 179 focus positions. The layout check covered six resolutions, three UI scales and two input modes. The simulation reported no overlap or reduced text size in 1,368 cases.

**Multiplayer.** With 1,000 equipment items and four simulated managers, a payment used one inventory scan and four replies in each build. Each run transferred 1,387 payload bytes after the payment. All four balances agreed. The tests also cover access loss, a changed sale value, a cash shortfall and a new review. The server, loan rules, save data and network format are unchanged.

**Performance.** On Select collateral, the simulation counted 110 text, rectangle and interface image calls per idle frame, down from 122. Five equipment images remained in use. Local input caused no inventory scans or server requests. These counts do not measure game frame rate. Verify the [interface checks](interface.md#short-notifications-in-04120) in game on a host and a remote client.

## Trigger release, equipment values and notifications in 0.4.11.0

**Controller.** A simulation of the 0.4.10.0 code reproduced the reported fault when the input stream stopped without a release or zero value. Each direction worked once. The old test helper supplied a release after each press. The new tests bypass that helper. See [equipment tests](../tests/equipment.lua) and [menu tests](../tests/menu.lua).

The active page also observes the menu release described in the [FS25 GUI reference](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=436). A release or a reading at or below 10% allows an immediate new press. If the release does not arrive, the next sample can start a new press after 100 ms of silence with at least two complete frames without samples. If the clock stops, the fallback uses eight displayed frames. Activation still requires 90% travel. These are LFSO assumptions. Verify the actual event spacing on a physical controller. An unusually long gap between held samples could look like a new press. A very fast second pull without a release event could be ignored.

**Equipment.** The [review tests](../tests/review.lua) check the exact resale value, displayed adjusted value and maximum loan. For $14,650.67 at 80%, the displayed values are $14,651 and $11,721. The loan maximum is $11,720. The five rating bands, item movement, a price change, the visible row cache and the use of resale value for recovery passed the simulation.

**Messages.** The [notification inventory](notifications.md) lists messages and conditions. Focus checks covered 191 field positions across 38 simulated screen states. No focus change altered the list. The tests also check factor changes, manual message selection and a longer history after a report update. All five factors use the same five messages. Payment history and Recent agreements select the month-end update. There is no general message to fill an empty bar.

**Layout.** The 38 states passed the text overlap and boundary checks at six resolutions, three scales and two input modes. Confirm actual game text, controller input and multiplayer behavior in FS25.

### Performance and multiplayer

The comparison used a simulated fleet of 1,000 machines and the same Lua test environment. Timings are approximate medians of nine batches. The draw counts use simulated rendering functions. They exclude GPU work.

| Workload | 0.4.10.0 | 0.4.11.0 |
| --- | --- | --- |
| Overview draw | 94 calls, 0.0219 ms | 94 calls, 0.0233 ms |
| Collateral draw | 116 calls and 5 images, 0.0300 ms | 122 calls and 5 images, 0.0301 ms |
| Change selection | 0.0874 ms | 0.0964 ms |
| Move an item and release | 0.0909 ms | 0.0953 ms |
| Local changes and drawing | 0 inventory scans, 0 network requests | 0 inventory scans, 0 network requests |
| One payment with four clients | 1 scan, 4 replies, 1,387 payload bytes | 1 scan, 4 replies, 1,387 payload bytes |

The new column adds one heading and up to five values. Visible rows reuse formatted amounts until the item, price or score changes. Both builds showed 0.00 KiB of idle heap growth per draw at the test precision. The four clients received matching balances. The initial payload total was 448,316 bytes in each build. No live server or game performance result is available.

## Equipment, loan details and navigation in 0.4.10.0

| Area | Result with simulated inputs | Check in FS25 |
| --- | --- | --- |
| Equipment | The heading and first image have the same left edge. Credit score is above Borrowing capacity. Image centers, aspect ratios, missing images and the five-image limit passed. | Check tall and wide vehicles, implements and alternate configurations. Check for clipping. |
| Loan details | The Collateral row is below the two panels. Only a loan with multiple items and active status permits a change to its sale order. | Check the count and order after saving, loading and changing the order from a second client. |
| Controller | Partial travel, repeated events, equivalent actions, release callbacks, zero input, a delayed server reply and cleanup passed. B from Overview calls the game Back handler. | Check actual input travel and release events. Hold LT and RT separately. Test return to the game, pause state and the other game tabs. |
| Credit report | The gauge has no mouse or focus target. Five factors use one D-pad list. Stick movement between sections retains the factor. Scrolling the event list leaves the factor unchanged. | Check the input type from the controller and test a long history at month-end. |
| Control row | Screen size, panel height, uppercase labels, mouse targets and changes to input type and UI scale passed. | Compare with the game footer at the same resolution and UI scale. Check the symbol size, font and baseline. |

The layout simulation checked 38 screen states at six resolutions, three UI scales and two input modes. The 1,368 cases had no detected text overlaps or page boundary errors. These checks used simulated font widths and button dimensions. They cannot verify the game engine output.

### Test assumptions

- Use 90% travel to activate an analog trigger. A release event or a reading at or below 10% enables the next press. Digital events use 1 and 0. These are LFSO thresholds. Verify the controller input values in the game.
- The supplied reference shows clear space above the vehicle in standard store images. Omit the upper 28% for images under the game vehicle data path. Other paths use the full texture. The client changes texture coordinates once when the image loads.
- The reference footer at 2048 × 1152 uses a test height of 42 pixels. A 32-pixel controller canvas produces a visible face ring of approximately 21 pixels. The game supplies the actual panel and button sizes.

### Performance and multiplayer

The comparison used the same simulated farm with 1,000 machines. Times are approximate medians of nine batches in the Lua test environment. The draw counts include mocked text, rectangle and overlay calls. They exclude GPU work.

| Simulated workload | 0.4.9.0 | 0.4.10.0 |
| --- | --- | --- |
| Overview draw | 90 calls, 0.0212 ms | 94 calls, 0.0217 ms |
| Collateral draw | 110 calls and 5 images, 0.0263 ms | 116 calls and 5 images, 0.0277 ms |
| Move one selected item and release | 0.0903 ms | 0.0897 ms |
| Local edits and drawing | 0 inventory scans, 0 network requests | 0 inventory scans, 0 network requests |
| One payment with four clients | 1 scan, 4 replies, 1,387 payload bytes | 1 scan, 4 replies, 1,387 payload bytes |

The new control separators and trigger label add draw calls. The idle heap test showed 0.00 KiB growth per draw at the test precision. The four clients received the same updated cash balance. The initial payload total was 448,316 bytes in both builds. No image data was transmitted. Measure frame times and network traffic on a live server before release.

### FS25 references

- [Gui](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=436) documents menu input and release events. [TabbedMenu](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=491) documents the default Back callback and menu exit.
- [Vehicle](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=91&class=888) supplies the configured store image. [GuiUtils](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=445) and [Overlay](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=474) document texture coordinates and overlay display.

## Notification alignment and collateral in 0.4.9.0

The FS25 [TextElement drawing code](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=497) applies a vertical offset of 10% of the font size at lines 1186–1194. The prior check used the text box center. The new [notification tests](../tests/notices.lua) compare the corrected text baselines with the icon and bar center. They include a final single line after a pair of lines. The [layout tests](../tests/layout.lua) check the overview at six resolutions.

Run `python3 tools/test.py`. The menu tests check the final detail row in the payment and refinancing dialogs and on the sale order page. The form tests check missing and available loan limits.

A separate preview comparison used 39 simulated states at 2048 × 1152. It included the field shortcut. The control row draw commands matched 0.4.8.0 in all 39 states. The comparison measured the visible bounds of text and symbols in 41 active bars. The icon, title and message in the refinancing confirmation were each within one pixel of the bar center. Across the set, visible text bounds could differ by approximately four pixels, depending on the letters in a line. The previews used a substitute font. Verify the result in FS25.

The menu layout simulation covered 38 states at six resolutions with keyboard and controller inputs. The test scale factors were 0.8, 1 and 1.25. No overlap was detected.

| Simulated workload | 0.4.8.0 | 0.4.9.0 |
| --- | ---: | ---: |
| Approximate overview draw time in Lua, ms | 0.0220 | 0.0222 |
| Approximate collateral draw time in Lua, ms | 0.0273 | 0.0279 |
| Overview draw calls | 90 | 90 |
| Collateral draw calls including five images | 115 | 115 |
| Local input and draw requests or inventory scans | 0 | 0 |
| Initial views for four clients, total payload bytes | 448,316 | 448,316 |
| Payment update for four clients, total payload bytes | 1,387 | 1,387 |

The timing test used the median of five runs with 1,000 items. Each run used the median of nine batches of 200 draws. Host load can affect the result. Check the actual game font, graphics time and network traffic on a host and remote clients. Compare one-line and two-line messages, a warning with a counter and both collateral confirmations.

## Control sizes in 0.4.8.0

The FS25 [TabbedMenu](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=491) reference identifies the menu buttons. [ButtonElement](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=424) documents the controller and keyboard dimensions. [TextElement](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=497) and [ButtonOverlay](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=425) document label and key text sizes.

Run `python3 tools/test.py`. The [control size tests](../tests/promptSizes.lua) compare the text and icon draw calls with synthetic game menu sizes. They exercise changes to UI scale at a fixed resolution, a stale input mode, missing dimensions, button targets, cached measurements and a crowded row.

An additional simulation used 38 states, six resolutions, two input modes and three scale factors (0.8, 1 and 1.25). Each row fit at the supplied sizes. The controller keypad kept its own controls. The sizes were test inputs. They do not establish the actual FS25 defaults.

| Simulated workload | 0.4.7.0 | 0.4.8.0 |
| --- | ---: | ---: |
| Approximate overview draw time in Lua, ms | 0.0214 | 0.0221 |
| Approximate collateral draw time in Lua, ms | 0.0267 | 0.0276 |
| Overview draw calls | 90 | 90 |
| Collateral draw calls including five images | 115 | 115 |
| Local input and draw requests or inventory scans | 0 | 0 |
| Initial views for four clients, total payload bytes | 448,316 | 448,316 |
| Payment update for four clients, total payload bytes | 1,387 | 1,387 |

The timing comparison used 1,000 eligible items and five alternating runs. Each run used the median of nine batches of 200 draws. Small differences can result from host load. The simulation excludes graphics hardware and network transport.

In FS25, compare the action row on the adjacent game tab with the LFSO row at the same resolution and UI scale. Check both input modes, including the first visit after a restart. Check the width and height of the icon areas separately from the visible artwork. Verify the controls after a scale change and recheck a host and two remote clients.

## Notifications and controls in 0.4.7.0

Run `python3 tools/test.py`. The [notification tests](../tests/notices.lua) check bar height, line centering, word breaks, UTF-8 text, timing, repeated cycles and cached text measurements. The [layout tests](../tests/layout.lua) check control spacing, mouse targets and the absence of button backgrounds. The [review tests](../tests/review.lua) check the credit notice, the excess collateral message and the return to **Back** without a transaction.

An additional simulation checked 38 states at six screen sizes in keyboard and controller modes. It checked text overlap, menu boundaries, right alignment and mouse targets. The keypad retained controller labels. A separate test compared the bar height on pages, in dialogs and in the field shortcut at 16:9, 16:10 and 3440 × 1440.

| Simulated workload | 0.4.6.0 | 0.4.7.0 |
| --- | ---: | ---: |
| Overview draw calls | 93 | 90 |
| Collateral draw calls including five images | 118 | 115 |
| Approximate overview draw time in Lua, ms | 0.0221 | 0.0217 |
| Approximate collateral draw time in Lua, ms | 0.0282 | 0.0275 |
| Inventory scans and requests during local input or drawing | 0 | 0 |
| Initial views for four clients, total payload bytes | 448,316 | 448,316 |
| Payment update for four clients, total payload bytes | 1,387 | 1,387 |

The test used 1,000 eligible items. Times are medians of five runs. Each run used the median of nine batches of 200 draws. Small differences can result from host load. This test excludes game rendering and network transport. The byte counts exclude transport headers.

The display uses the game clock locally. The [FS25 scripting reference](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=78&class=616) shows elapsed time checks with `g_time`. Confirm the interval with the game paused and running. Verify focus, text centering, mouse clicks and the restored game controls. Repeat on a host and two clients connected to a dedicated server. Check frame time and traffic while long notices repeat.

## Control row and equipment names in 0.4.6.0

Run `python3 tools/test.py`. The [layout tests](../tests/layout.lua) check the right edge, symbol proportions, action positions, keypad clicks and reuse of text measurements at six sizes. The [menu tests](../tests/menu.lua) check input changes, disabled actions, an old click released after a page change, loss of access and restoration of the original game panel visibility. The [game tests](../tests/game.lua) and [review tests](../tests/review.lua) check missing and repeated brands, host and remote names and permanent IDs.

An additional simulation drew 38 menu states at six sizes with controller and keyboard input modes. Both passes checked the page bounds, text overlap, right edge and mouse targets. An open controller keypad kept its controller labels in both passes. These checks used test font measurements.

| Simulated workload | 0.4.5.0 | 0.4.6.0 |
| --- | ---: | ---: |
| Overview draw calls | 86 | 93 |
| Collateral draw calls including five images | 109 | 118 |
| Overview draw, approximate Lua ms | 0.020 | 0.021 |
| Collateral draw, approximate Lua ms | 0.025 | 0.026 |
| Additional inventory scans or requests during local input and drawing | 0 | 0 |
| Initial views for four clients, total payload bytes | 404,360 | 448,316 |
| Payment update for four clients, total payload bytes | 1,387 | 1,387 |
| Inventory scans for the payment | 1 | 1 |

The test farm had 1,000 eligible items. The new names included an 11-byte brand prefix on 999 items. Each initial view grew by 10,989 bytes. An unchanged equipment list used the previous view after payment. The byte counts exclude transport headers. The time values are medians of nine batches of 200 draws. The counts include LFSO calls only. The simulation excludes native game rendering, real store lookups and network transport.

Check the [vehicle name](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=91&class=888), [frame buttons](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=492) and [menu button handling](https://gdn.giants-software.com/documentation_scripting_fs25.php?version=script&category=43&class=491) against the installed game version. Switch between LFSO and other tabs. Check for duplicate prompts, missing inputs and changes to the game controls. Test the keypad, confirmations and farm access loss. Check long brand names and sale order on a host and two dedicated server clients. Measure frame time and traffic.

## Interface alignment in 0.4.5.0

Run `python3 tools/test.py`. The [interface tests](../tests/interface.lua) check common form bounds, selector positions, totals, empty states, color changes, two-line names and text measurement reuse. The [game tests](../tests/game.lua) also check the compact field shortcut cache. The [interface review](interface.md) lists the differences from the approved screens.

An additional simulation exported 38 menu states at six sizes, from 1280 × 720 to 3840 × 2160, including 1280 × 800 and 3440 × 1440. All 228 combinations passed the page boundary, mouse target center and text overlap checks with the test font metrics. The smallest measured text in this sample was 16 logical units. Longer names, different fonts and other currency formats can change that result.

| Simulated workload | 0.4.4.0 | 0.4.5.0 |
| --- | ---: | ---: |
| Overview draw calls | 85 | 86 |
| Collateral draw calls including five images | 107 | 109 |
| Overview draw, approximate Lua ms | 0.018 | 0.021 |
| Collateral draw, approximate Lua ms | 0.023 | 0.026 |
| Heap growth per idle overview draw to 0.01 KiB | 0.00 | 0.00 |
| Local input and draw requests or scans | 0 | 0 |
| Initial replies for four clients, bytes | 404,360 | 404,360 |
| Payment replies for four clients, bytes | 1,387 | 1,387 |
| Inventory scans for the payment | 1 | 1 |
| Server view generation, approximate Lua ms | 2.01 | 1.99 |
| Save serialization, approximate Lua ms | 0.78 | 0.71 |

Both builds used the same 1,000-item workload. The server view and save probes used ten loans. The draw times are medians of nine batches of 200 draws. The added arrow and wrapped machine names increased drawing work. These results include simulated callbacks only. The byte counts exclude transport headers. The server and save code did not change. Timing differences can include host load.

Check the actual game font, colors, native footer, key prompts and focus at each UI scale. Test real store images and long names. Measure frame time, video memory, save duration and network traffic on a host and a dedicated server with two clients. Verify that the second client sees the same data after payment, role loss and reconnect.

## Equipment and controls in 0.4.4.0

Run `python3 tools/test.py`. See [equipment](../tests/equipment.lua), [menu](../tests/menu.lua) and [multiplayer](../tests/review.lua).

- Simulated LT and RT actions changed LFSO tabs and moved rows in both editable lists. The highlight followed the equipment. The ordinary controller page actions did not change the LFSO tab or order. The keyboard retained Q and E.
- The list opened five simulated images. During 120 draws it did no further vehicle lookup or image load. Moving a row within the visible list reused its image. Scrolling one row past the visible area released one image and loaded one. Closing the list released all five. Missing, deleted, unavailable and wrong-farm vehicles left the controls usable.
- The layout check covered 21 screen states at six sizes. The simulated overlay check used three aspect ratios. A change to a network reference replaced the equipment data on the host and remote client. The selection and row focus stayed on the same permanent ID.

Additional simulations used 1,000 equipment records and the same inputs on both builds. The byte counts measure the serialized reply payload. They exclude transport headers. The draw counts include text, rectangles and overlay calls. They exclude the native menu.

| Measurement | 0.4.3.0 | 0.4.4.0 |
| --- | ---: | ---: |
| First inventory reply for one manager, bytes | 90,194 | 101,090 |
| Payment replies for four managers with unchanged equipment, bytes | 1,387 | 1,387 |
| Inventory scans for that payment | 1 | 1 |
| Inventory scans or requests for local movement and drawing | 0 | 0 |
| Overview draw calls | 85 | 85 |
| Collateral draw calls with five rows | 87 | 107 |

The initial reply includes the numeric vehicle references. Each visible image adds three frame draws and one image draw. All four managers received the new balance. The simulation cannot measure actual texture memory, rendering time or network latency.

In FS25, compare the image with the same configuration in Vehicles. Test a late join, scrolling, removal, loss of access and reopening on two clients. Check physical trigger presses, release, keyboard switching and the game tab controls. Measure frame time and client memory during repeated scrolling. Verify that the dedicated server loads no menu images.

## Currency display in 0.4.3.0

Run `python3 tools/test.py`. The [review tests](../tests/review.lua) check the display and server amounts separately.

- The currency formatter receives a whole value and zero decimal places. Half units round away from zero. A signed change that rounds to zero has no sign. Credit points and the debt-to-asset ratio keep their previous precision.
- A resale value of $14,650.67 gives a limit of $11,720.53 at 80%. The overview, equipment page, collateral list, loan form and keypad showed a maximum of $11,720. A request for $11,721 remained blocked. The quote for $11,720 retained the exact resale value and limit.
- Balances of $999.83 and $1,000.17 both displayed as $1,000. Manual input retained the typed amount. The payoff control selected each exact amount. Each confirmed payment closed the loan and posted the exact debit once.
- A scheduled debit of $1,005.83 displayed as $1,006 on the payment preview, overview, list and details. The ledger still debited $1,005.83. The earlier results below describe prior builds.
- The layout simulation covered 21 screen states at six sizes. No currency label in the simulated screen output showed cents. Live checks must include currency format, exact balances, and concurrent payment on a host and a dedicated server.

With 1,000 items, the simulated menu used 85 overview draw commands in each build. The local controls and draws caused no network requests or inventory scans. Lua time per overview draw was approximately 0.019 ms in 0.4.2.0 and 0.017 ms in 0.4.3.0. These are medians of nine batches of 200 draws. They exclude the game renderer and do not establish a performance gain. The same payment with four simulated managers took one inventory scan and 1,387 reply bytes in each build. All clients received the updated balance.

## Menu corrections in 0.4.2.0

The game captures from 0.4.1.0 showed a small page with a large margin, a solid tab square, stepped control outlines and form text over the keypad. These are the reproduction cases for this build.

- [Layout tests](../tests/layout.lua) use a simulated menu frame. The 2048 × 1152 case reserves 133 pixels on the left and 42 at the bottom. The expected page measures 1915 × 1110 pixels. Other sizes are 1280 × 720, 1280 × 800, 1920 × 1080, 3440 × 1440 and 3840 × 2160. The tests check boundary changes, dial and icon proportions, repeated draws, keypad position and mouse input.
- [Menu tests](../tests/menu.lua) and [review tests](../tests/review.lua) check the keypad, payment and refinancing dialogs. Covered labels and background input targets must be absent. The tests check the layer change, cancellation, texture cleanup and access changes.
- The package check verifies the new tab and control textures, including transparency and mipmaps. The mod cover remains separate.
- A separate simulation replayed 21 screen states at each of the six sizes. This included all five credit factors, the three reproduction cases, default, repossession and both confirmation dialogs. All 126 cases passed the page boundary and control centre checks. Font widths were approximate. Check actual display and input in FS25.

### Menu performance

The table uses the same simulated farm with 1,000 items for both builds. Timings are approximate medians of nine batches. One batch contains 200 overview draws. Each action has a separate batch. Draw counts include text, rectangles and texture draws. The older comparison below excluded the credit scale texture.

| Measurement | 0.4.1.0 | 0.4.2.0 |
| --- | ---: | ---: |
| Draw commands per overview | 86 | 85 |
| Lua time per overview draw | 0.0136 ms | 0.0178 ms |
| Lua time per collateral selection | 0.0877 ms | 0.0817 ms |
| Lua time per keypad edit | 0.0335 ms | 0.0383 ms |
| Heap growth per idle draw, to 0.01 KiB | 0.00 KiB | 0.00 KiB |
| Inventory scans and requests during local controls and draws | 0 | 0 |
| Inventory scans per payment with four managers | 1 | 1 |
| Reply payload bytes per payment with four managers | 1,387 | 1,387 |

The updated controls used more Lua time per draw and keypad edit. The two new DDS files total about 1.42 MiB before ZIP compression. The client loads the control texture once per menu registration. The dedicated server does not load the menu. The network comparison used one payment on a farm with four simulated clients and unchanged equipment. All four clients received the updated balance. Native rendering, frame time, hardware memory use and actual network traffic remain unmeasured.

### In-game test

1. Open the first tab. Check the farm outline in selected and inactive states. Check for exposed margins beside the rail and above the game actions. Change the UI scale and reopen the page.
2. Compare the overview at normal and wide aspect ratios. Check the score marker and the button outlines. Verify the left stick, D-pad and trigger symbols. Switch to the mouse and check the same controls.
3. Select two items in a list of six. Move a row, scroll, clear a check and verify the sale order. Compare the lock and check positions on the recovery and collateral pages.
4. Open the loan and payment keypads. Use each corner digit. Check the information row and both control rows. Cancel, reopen and accept. Check for visible form text inside the keypad and both confirmations.
5. Repeat on two clients. Change the balance during review. Verify the second confirmation and one debit. Record frame time and network use under the release checks below.

## Corrections in 0.4.1.0

Run `python3 tools/test.py`. The menu checks use the registered scripts and a simulated game connection. See [review cases](../tests/review.lua), [navigation](../tests/menu.lua) and [ledger checks](../tests/finance.lua).

- With an $80,000 limit, both input methods sent one review request after the loan amount changed from $90,000 to $50,000. The server rejected an offer when the resale value fell below the required coverage.
- A $99,000 payment on a $100,000 loan left a final payment of $1,005.83. The preview, overview, list, details and ledger agreed.
- Separate cash changes stopped funding, refinancing and payment before posting. The tests checked the revised cash balance and a second confirmation. Cancelling refinancing retained the original loan. The credit notice and excess collateral warning appeared together.
- A second manager paid $1. The first manager kept the $12,000 draft, selection and manual order. A price change reversed the inventory indices. The selected item kept its identity. Removing access cleared the session. The menu ignored a late reply after it reopened.
- The date tests used March and September as the first periods in opposite hemispheres. October of Year 3 plus three months gave January of Year 4. Check both mappings and the year boundary in the game. Relative dates remain available when the server lacks calendar data.

## Performance comparison for 0.4.1.0

These measurements use simulated farm data and Lua 5.4. Times and memory figures are approximate. Each timing uses the median of nine batches. The equipment tests used 1,000 items. Confirm results in the game with the same save on both builds.

| Operation | 0.4.0.0 | 0.4.1.0 |
| --- | ---: | ---: |
| Change the term, CPU time | 1.009 ms | 0.041 ms |
| Format currency labels per term change | 1,010 | 8 |
| Temporary heap growth per term change | 191.20 KiB | 27.56 KiB |
| Select an item, CPU time | 1.097 ms | 0.075 ms |
| Move an item, CPU time | 1.116 ms | 0.077 ms |
| Recalculate schedules per keypad edit | 1 | 0 |
| Prepare and encode a credit report | 1.723 ms | 0.663 ms |
| Inventory scans at loan acceptance | 2 | 1 |
| Inventory scans per payment with four managers | 4 | 1 |
| Total reply bytes per payment with four managers | 360,784 | 1,387 |
| Overview draw calls | 73 | 85 |
| Simulated overview draw, CPU time | 0.0118 ms | 0.0137 ms |
| Ledger CPU time for 100 farms over 60 months | 12.13 ms | 12.39 ms |

The payment test used four open views of one farm. The equipment list did not change. Counts exclude packet headers. First visits and changes to equipment still require the full list. The menu test recorded no requests or inventory scans during local input or drawing. Heap samples paused garbage collection. The overview used more draw calls with the new controls. The ledger test alternated both builds. The times exclude native rendering, network transport and disk access. These measurements do not establish a frame rate.

## Release checks

For every public release, review and update the [README](../README.md) before you publish the tag.

1. Compare the overview and feature list with the changes since the last public release. Identify the systems available now and keep future plans separate.
2. Check the installation steps, existing save warning, multiplayer instructions and [player guide](../GUIDE.md). Verify the icon, headings and four links in the rendered README.
3. Match the English description in `modDesc.xml` to the marked section of the README. Use plain text in the game.
4. Run `python3 tools/test.py`, `python3 tools/build.py` and `python3 tools/build.py --check`. Verify the tag, version, patch notes and release links. Compare the published ZIP with the verified package.

Use the [core test procedure](core.md) for each change. Record the build, game version, hardware, map, farm and client counts and session duration. Use the same save without LFSO as the baseline. Set measurement limits before the run. Record average and peak results separately.

- Check idle sessions for zero periodic LFSO network messages and zero per-frame asset scans.
- Measure client frame time, server update time, CPU use, peak memory and memory growth.
- Measure bytes per connection and per transaction. Repeat with more assets and agreements.
- Compare save and load time, month-end processing and repeated joins. Confirm that handler counts return to baseline.

All live checks are pending. Do not mark a feature ready for release without multiplayer and performance results.
