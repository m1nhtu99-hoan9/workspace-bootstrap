# Rules for the scripts in this folder

Each script checks this config and changes nothing. The rules in [`../AGENTS.md`](../AGENTS.md) also apply here, type comments included.

- **Start with a comment** that says what the script checks, the command to run it from the config folder, and what each exit code means.
- **Exit 0** when all is right, **1** when the config is wrong, **2** when the script itself failed. Print one line for each fault, with the place.
- **Use only Neovim and Lua.** A new machine has nothing else at first.
- **Leave my real state alone.** Run with `-i NONE`, and make test files in a temporary folder that the script deletes.
- **See it fail once** on the fault it is for, before you trust it.
- **A new script is not required yet.** The list of required checks is in `../AGENTS.md`, and I decide what goes on it.

Design notes and decisions about these scripts go in [`docs/`](docs/). Decisions about the config itself go in `../docs/decisions/`.
