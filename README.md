<img src="art/icon.svg" alt="LFSO" width="112" align="right">

# Lemmi's Farm Systems Overhaul (LFSO)

**Farming Simulator 25 · PC** · By Lemmiwinkzzzz

**In development.** No playable build is available.

**[Master design decisions](docs/DESIGN_DECISIONS.md)** · Read this record before each change. Update it when a decision changes. It stays separate from the game download.

LFSO will provide one download. All included modules run together. The core connects the modules and adds no gameplay of its own.

## Planned modules

| Module | Purpose |
| --- | --- |
| Economy and Finance | Manage loans, purchase financing, credit, collateral, payments and refinancing. |
| Equipment Maintenance and the Used Market | Manage equipment condition, repairs and used equipment transactions. |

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

- [Core design](scripts/core/README.md) contains the early design for saved data and multiplayer synchronization.
- [Economy and Finance](scripts/modules/finance/) is the first planned module.
