# LFSO core design

> **[Current LFSO design decisions](../../docs/DESIGN_DECISIONS.md)** — P02, P03 and P07 replace the selection and settings proposal below. All included modules run together. Equipment maintenance and the used market form one module. Disregard the steps for changing or disabling modules.

**Design proposal.** The current package has no gameplay modules. The following requirements apply to the planned implementation.

The core connects modules. It controls which modules run, when they start and which data they receive. Each module owns its gameplay rules, records and controls. The core cannot change money, equipment or land.

## Module selection

Use one selection for the entire savegame. Keep farm records separate. In single-player, the player controls the selection. In multiplayer, the host or a server administrator can change it. Farm management rights alone do not give this permission.

| Module | Permanent ID | First use of LFSO |
| --- | --- | --- |
| Economy and Finance | `finance` | On |
| Used Equipment | `market` | Off |
| Equipment Maintenance | `maintenance` | Off |

Show only modules included in the installed build. Keep new modules off in existing saves until selected. Never count the core as an active module.

Show **Active now** and **After reload** in one settings panel. Give each module a switch. Apply all switches together. For example, the player can switch from Finance alone to Used Equipment alone in one operation.

### Apply a change

1. Send the complete proposed selection and the last settings revision to the server.
2. Check permission and revision. Reject an empty selection, duplicate IDs and unavailable modules. Return the current settings and a reason on rejection. Exclude private farm data.
3. Ask each module that would stop if it can close safely across all farms. Reject the whole change if any module refuses. For example, Finance can report an open lease. Finance decides which agreements prevent shutdown.
4. If the proposed selection matches **After reload**, leave the revision unchanged. Otherwise, replace the pending selection, advance the revision and inform all clients. Selecting **Active now** cancels a pending change.
5. At each save, check the pending change again against the records being saved. An agreement can start after the initial check. If a module now refuses, cancel the change and advance the revision. Notify clients and save the current selection with the current records.

Continue to run the current selection until reload. A change survives a restart only after a successful save. On the next load, the saved selection becomes **Active now**.

## Module contract

Use a fixed list in the package. Each entry declares its ID, data version and the services it provides or uses. Reject duplicate IDs or two providers for the same service. Loading a script must have no gameplay effects. Only active modules can register game events, add controls or allocate gameplay data.

| Phase | Core responsibility | Module responsibility |
| --- | --- | --- |
| Prepare | Validate the selected IDs and data versions. Supply the execution role and the module’s own data. | Prepare local state. Report any error before changing the game. |
| Connect | Match optional services once after all selected modules are ready. | Supply only the declared operations. Provide a local alternative when a service is absent. |
| Start | Enable the selected modules in list order. Open controls only after synchronization. | Register required events. Keep server operations separate from display functions. |
| Save | Collect a consistent set of records from the server. | Supply versioned data and the result of the shutdown check. |
| Stop | Remove optional connections and stop modules in reverse order. | Remove controls and event handlers. Release all session data. |

For example, Used Equipment can request a finance offer. Without Finance, the cash purchase remains available. A failed finance request must never trigger a cash purchase. Each module retains control of its own records.

If server startup fails, release all prepared resources. Report the module and reason. Block LFSO operations and writes for that session. Never continue with a partial selection. A client startup failure affects only that connection.

## Savegame data

The server stores the LFSO format version, selection for the next load and separate data for each module. Use permanent module IDs and stable farm IDs. Display names can change.

- Use defaults only when the savegame has no previous LFSO data. Treat an empty or invalid saved selection as an error.
- Preserve inactive module data without running the module. Restore its records when it starts again.
- Check data versions before use. Convert a copy of older data only when the module supports the conversion. Preserve the last valid data if a read, conversion or write fails.
- Save the selection and records together. Do not replace the last valid set with an incomplete set.

## Multiplayer

The server controls all writes. A host runs each server operation once, even when the same machine displays the result. Single-player and hosted games use the same checks as a dedicated server. A dedicated server must work without a display.

**Join or reconnect.** The server sends the session identifier, network format version, current selection, pending selection and settings revision. Check the format and available modules before starting client modules. Refuse an incompatible connection. Send only the active module records that the connection may read. Each module supplies an initial copy with a revision for each data set the client can see.

**Changes during a join.** Start tracking updates when the server takes the initial copy. Send changes since that revision before enabling controls. Apply updates in order and ignore duplicates. If a revision is missing or the update buffer fills, request a fresh copy of the affected data. Keep the affected controls closed until the client has current data. On a farm change or loss of permission, remove records the client can no longer read.

**Requests.** Check the session and permission for each operation. For gameplay, also check the active module and farm access. Use consecutive request numbers per connection. Reject duplicates and old sessions. If a number is missing, refuse the operation and return the next expected number. The module validates the transaction and applies it once. Send only the changed records to authorized clients. After a disconnect, refresh the records. Never replay an interrupted operation automatically.

## Performance limits for the design

- Use events. The core must have no per-frame update loop. It must send no periodic messages at idle.
- Resolve optional connections at startup. Route each request directly to its module.
- Keep only the latest settings proposal. Limit the update buffer per connection. Release connection state on disconnect.
- Keep inactive records out of join messages. Never send a full savegame for a settings change.

See the [core verification plan](../../qa/core.md) for the required checks. FS25 integration and measured performance remain unverified.
