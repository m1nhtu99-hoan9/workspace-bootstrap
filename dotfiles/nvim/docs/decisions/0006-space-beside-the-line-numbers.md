# 0006: Four empty columns beside the line numbers

- Status: Accepted, 2026-12-28
- Scope: the left edge of the code, in `lua/config/options.lua`

## Decision

Four empty columns separate the line numbers from the code. A vertical line now has one meaning: code structure. Grey is an indent level, violet is the block I am in.

## How I changed my mind

| Step | What I wanted | What I learned |
|---|---|---|
| 1 | A line below the breadcrumb and a line beside the numbers | The first colour, `#725A90`, was too loud. |
| 2 | Both lines so faint that I do not notice them | They then had the same colour as the indent guides. |
| 3 | No line beside the numbers | A fixed line next to a violet line that moves made me ask where the code starts, and which line marks my block. |

Most other editors I opened have no such line, only more space. In my screenshot of Zed the gap is about four letters wide, so I copied that. I also saw two and three columns side by side with four, and four separates the two groups best.

The line below the breadcrumb stays. It is horizontal, so it cannot be mistaken for a block.

## What it costs

- The code starts one column further to the right than with the line.
- In Markdown and plain text the violet line is off. Under a heading it was a short dash on an empty line, and it looked like a cursor.

## How to undo it

The width is the number of spaces in `vim.o.statuscolumn`. To get the violet line back in prose, remove `filter` from the `scope` table in `lua/plugins/snacks.lua`.

Before you add a new vertical line anywhere, ask what it means that the other two do not already say.
