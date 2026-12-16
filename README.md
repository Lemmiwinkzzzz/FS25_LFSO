<img src="art/icon.svg" alt="LFSO" width="112" align="right">

# Lemmi's Farm Systems Overhaul (LFSO)

**Farming Simulator 25 · PC** · By Lemmiwinkzzzz

**In development.** No playable build is available.

LFSO will provide one download for all farm systems. Select the modules to use in a savegame. Keep at least one module active.

The core connects the modules. It adds no gameplay of its own. Each module must work with the core alone.

## Planned modules

| Module | Purpose |
| --- | --- |
| Economy and Finance | Finance purchases, lease equipment and land, and manage payments. |
| Used Equipment | Find and sell used equipment. |
| Equipment Maintenance | Monitor equipment condition and manage repairs. |

Development starts with the core and Economy and Finance.

## Multiplayer and performance

Each change requires checks in single-player, player-hosted multiplayer and dedicated server sessions. Tests must cover synchronization, farm permissions, processing time, memory use and network traffic.

Use the [test record](qa/verification.md) for each change. Multiplayer and performance tests are pending.

## Development package

Run these commands from the repository root with Python 3.

```sh
python tools/build.py
python tools/build.py --check
```

The first command creates `FS25_LFSO.zip`. The second command compares the ZIP with the source files. The current package contains the descriptor and icon only. It has no active gameplay module.

- [Core design](scripts/core/README.md) covers module selection, saved data and multiplayer synchronization.
- [Economy and Finance](scripts/modules/finance/) is the first planned module.
