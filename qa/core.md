# LFSO core verification

> **[Current LFSO design decisions](../docs/DESIGN_DECISIONS.md)** — P02 replaces the selection plan. Skip the module switching and inactive module cases below. Test all included modules together. Apply V01 and V02 to each change.

**Design stage.** FS25 tests are pending. Use the [change record](verification.md) for each build. Test the [core design](../scripts/core/README.md) in single-player, a hosted session and a dedicated server session. Use separate farms and include a connection without administrator rights.

## Module selection

Test each nonempty combination of the modules available in the build. Treat the complete selection as one request.

| Starting condition | Action | Expected result |
| --- | --- | --- |
| First use | Load a savegame with no LFSO data. | Only Finance starts. The core adds no gameplay. |
| Any valid selection | Turn off all modules. | The server refuses the request. Both displayed selections and the revision stay unchanged. |
| Finance alone | Replace Finance with Used Equipment in one request. | Finance runs until reload. After a successful save and reload, only Used Equipment runs. |
| Pending change | Select the current modules again. Save and reload. | The pending change is cancelled. All clients retain the original selection. |
| Open agreement that prevents shutdown on a separate farm | Replace Finance with another module. | The entire request fails. The server gives a reason without disclosing private records. |
| Accepted change | Create a blocking agreement before saving. | The save retains Finance and the new agreement. Clients receive the cancellation. |
| Two administrators with the same revision | Send different changes. | Only the first valid change takes effect. The second request receives the current settings. |
| Farm manager without server rights | Change the selection. | No change to either selection or the revision. |

Repeat the replacement test for every available pair of starting and target selections. Include an unchanged selection. With all three planned modules, there are seven valid selections and 49 ordered pairs. Record unavailable combinations as pending.

## Data and connections

| Test | Required result |
| --- | --- |
| Disable, save twice, then enable | The module restores its records. No inactive module handles an event or sends a message. |
| Missing optional service | A cash purchase is possible. With Finance active, a refused offer cannot authorize a purchase. |
| Invalid selection, unknown active module or incompatible data | No partial start or write. The last valid save remains available. |
| Failure during preparation, startup or save | No duplicate event handlers or partial replacement of saved data. |
| Join during a change | The new client receives the latest permitted data before controls open. Existing clients continue to operate. |
| Missing update, duplicate update or full buffer | Only the affected data needs a new copy after a gap or overflow. A duplicate has no effect. |
| Repeat a request, disconnect during a transaction, then reconnect | The server applies an accepted transaction once, including on the host. The client displays the server result. |
| Change farms or remove permissions | The client loses access to restricted records. The server rejects further unauthorized requests. |
| Incompatible client | The connection cannot use LFSO. The server and compatible clients retain their state. |

## Performance

Set numerical limits in the change record before each run. Compare the same workload with and without the change. Record test duration and repeat each run under the same conditions.

| Workload | Measure | Required behavior |
| --- | --- | --- |
| Idle | Frame time, server update time, CPU use, event counts and traffic | No core update loop or periodic LFSO synchronization. |
| Load and save | Time, peak memory and saved data size | No initialization of inactive modules. Retain their data. |
| Join and reconnect | Bytes sent, time to enable controls and server update time | Exclude inactive and unauthorized records. |
| Change settings | Message count and bytes sent as farm records increase | Send the selection and revision. Do not send farm records. |
| Repeat connects, disconnects and reloads | Memory after cleanup, connection count and event handler count | Release all session resources. No repeated growth in retained handlers or connections. |

Before implementation, confirm how FS25 supplies server permissions, save completion, connection order and cleanup events. Verify each operation in the target game build.
