# Retired Python agent box

The prototype was retired on 2027-01-01. No one maintains it. Repository checks do not build or run the archived files. The Markdown link check and the disclosure scan still cover the archive.

The snapshot comes from commit `d690323752b60959f6f527516e9e55de625fc477`. The files retain their original content and have a `.txt` suffix to keep them out of code discovery:

| Archived file | Original path | Lines |
|---|---|---:|
| [`agent-box.py.txt`](agent-box.py.txt) | `tools/agent-box.py` | 620 |
| [`relay.py.txt`](relay.py.txt) | `tools/agent-box/relay.py` | 229 |
| [`Containerfile.txt`](Containerfile.txt) | `tools/agent-box/Containerfile` | 12 |
| [`claude.json.txt`](claude.json.txt) | `tools/agent-box/claude.json` | 6 |

[The historical test results](test-results.tsv) record 52 passes and one unproven case, N5 (`localhost`). The table keeps each case ID, subject, and result. The archive omits the test programs and raw logs.

Decision 0001 uses the snapshot in [Prototype evidence](../0001-run-coding-agents-in-a-box-without-a-network.md#prototype-evidence), [Options](../0001-run-coding-agents-in-a-box-without-a-network.md#options), and [Scope of the first version](../0001-run-coding-agents-in-a-box-without-a-network.md#scope-of-the-first-version).
