# c-project-doctor.nvim

`c-project-doctor.nvim` is a small Neovim plugin that catches common C project
mistakes before compilation. It compares a Makefile with the files on disk,
checks quoted local includes, and verifies a minimal set of Makefile targets.

The implementation uses only Lua and Neovim's standard API.

## Features

- Detects `.c` files that exist but are missing from `SRCS`.
- Detects entries in `SRCS` whose `.c` files do not exist.
- Detects missing headers referenced by `#include "header.h"` in `.c` and `.h`
  files. System includes such as `<stdio.h>` are ignored.
- Checks for the `all`, `clean`, `fclean`, and `re` Makefile targets.
- Supports `SRCS = ...`, `SRCS += ...`, and backslash continuation lines.
- Shows results in a floating window and fills the quickfix list.
- Uses the nearest Git root, or the current working directory when no Git root
  is found.

## Installation with lazy.nvim

```lua
{
  "yourname/c-project-doctor.nvim",
  config = function()
    require("c-project-doctor").setup()
  end,
}
```

Neovim 0.9 or newer is recommended. There are no external runtime
dependencies.

## Usage

Open Neovim inside a C project and run:

```vim
:CProjectDoctor
```

The floating window can be closed with `q` or `<Esc>`. The same diagnostics are
stored in the quickfix list, which can be opened with:

```vim
:copen
```

When no issue is detected, the floating window displays `No problems found`.

`setup()` currently has one optional setting, useful when the project root
should be fixed explicitly:

```lua
require("c-project-doctor").setup({
  root = "/absolute/path/to/a/c-project",
})
```

## Example output

Running the doctor in `examples/broken-c-project` produces output similar to:

```text
c-project-doctor.nvim
========================
Project: /path/to/c-project-doctor.nvim/examples/broken-c-project

[missing-source] src/foo.c:1 - src/foo.c exists but is not listed in Makefile SRCS

[dead-source] Makefile:4 - src/missing.c is listed in SRCS but does not exist

[missing-target] Makefile:1 - required target 'fclean' is missing

[missing-target] Makefile:1 - required target 're' is missing

[missing-header] src/foo.c:1 - included header 'ghost.h' does not exist in the project
```

## Local verification

Clone the repository, start Neovim with this directory added to its runtime
path, and open the intentionally broken example:

```sh
cd /path/to/c-project-doctor.nvim
nvim --cmd "set runtimepath+=${PWD}" examples/broken-c-project/main.c
```

Inside Neovim, set the project as the working directory and run the doctor:

```vim
:cd examples/broken-c-project
:lua require("c-project-doctor").setup({ root = vim.fn.getcwd() })
:CProjectDoctor
:copen
```

The explicit `root` keeps this nested example separate from the plugin
repository's own Git root. Normal projects do not need this setting.

For a clean-room check that ignores the user's Neovim configuration:

```sh
cd /path/to/c-project-doctor.nvim/examples/broken-c-project
nvim --clean --cmd "set runtimepath+=/path/to/c-project-doctor.nvim"
```

Then run `:lua require("c-project-doctor").setup({ root = vim.fn.getcwd() })`
followed by `:CProjectDoctor`. The example intentionally has an unlisted
`src/foo.c`, a dead `src/missing.c`, a missing `ghost.h`, and no `fclean` or
`re` target.

## Roadmap

- Understand common Make functions and variables used to construct `SRCS`.
- Resolve quoted includes using compiler-like relative and include paths.
- Add configurable required targets and ignored directories.
- Offer optional Neovim diagnostics and automated checks on file save.

## Motivation

For people learning C, build failures often come from project bookkeeping
rather than from the C code itself. A stale Makefile entry, a forgotten source,
or a misspelled local header can produce noisy compiler or linker errors.
`c-project-doctor.nvim` makes those mismatches visible inside the editor, close
to the files that need attention.
