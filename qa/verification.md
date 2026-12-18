# LFSO change verification

> **[Current LFSO design decisions](../docs/DESIGN_DECISIONS.md)** — Record the affected decision IDs with each result. P02 replaces the selection tests below. Verify that all included modules start together, remain active and restore their records on reload.

Use a separate record for each feature or change. Record the commit, game version, active modules, savegame, hardware, farm count, client count and test duration.

Mark each check as passed, failed or pending. Attach the measured results. Keep the change open if a required check fails or has no result.

For changes to the core, include the [core tests](core.md).

## Function and multiplayer tests

| Test | Required result | Status |
| --- | --- | --- |
| Single-player | The change gives the expected result. Existing functions still operate. | Pending |
| Hosted session | The host and connected clients see the same result. | Pending |
| Dedicated server | The server can complete the operation without a local display. All clients agree. | Pending |
| Farm access | The server rejects requests without permission. Each transaction affects only the specified farm. | Pending |
| Concurrent requests | The server applies each accepted operation once. A repeat request cannot duplicate it. | Pending |
| Late connection | A new client receives the current module selection and correct farm data. | Pending |
| Disconnect and reconnect | An interrupted request causes no duplicate or partial transaction. | Pending |
| Save and reload | The module selection and farm records persist. Inactive module data stays intact. | Pending |
| Module selection | Each module works alone. The server rejects a selection with no active module. | Pending |

## Performance tests

Compare the previous build and the changed build under the same conditions. For the first build, use the same savegame without LFSO as the baseline. Set the acceptance limits before the test.

Test idle operation, normal activity, peak activity, a late connection and an extended session. Repeat with more farms and active records. Record client and server results separately where applicable.

| Measurement | Baseline | Changed build | Limit | Result |
| --- | --- | --- | --- | --- |
| Client frame time (ms) | | | | Pending |
| Server update time (ms) | | | | Pending |
| CPU use (%) | | | | Pending |
| Peak memory (MiB) | | | | Pending |
| Memory growth (MiB per hour) | | | | Pending |
| Network traffic in each direction (KiB/s) | | | | Pending |
| Data per connection (KiB) | | | | Pending |
| Save and load time (s) | | | | Pending |
