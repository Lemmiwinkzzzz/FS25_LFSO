# LFSO core

The core connects the gameplay modules. It contains no gameplay rules.

## Required behavior

- Load the module selection for the savegame. Reject a selection with no active module.
- Let the server control the selection. Send the same selection to each client, including clients that join later.
- Start only the active modules. Preserve saved data for inactive modules.
- Let each module operate when all remaining modules are inactive.
- Permit a module to use an optional connection only when both modules are active.

## Verification

Test each module alone. Then test combinations. Try to deactivate the last active module. Check that the previous selection stays active on the server and all clients.

Measure startup time, memory use and join traffic. Check that inactive modules run no gameplay code and send no periodic data.
