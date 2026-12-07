## 1.0.0

First published release. The package was started in 2021 and finished in 2026.

- **Pure Dart**: Flutter is no longer needed, and there are no runtime
  dependencies. Requires Dart 3.5 or later.
- **Radionuclide**: 79 built-in half-lives, regenerated from evaluated ENSDF
  data (IAEA Nuclear Data Services) with the source recorded for each one.
  This corrects some old values, notably Re-186 (was 2.2% long). Half-lives
  are stored in seconds, so very long-lived isotopes (U-238, U-235, I-129) no
  longer overflow `Duration`. Spelling is more forgiving (`68Ga`,
  `caesium-137`), and errors suggest what you meant. New: `halflifeText`,
  `halflifeInSeconds/Hours/Days/Years`, `decayConstant`, `decayMode`, `source`,
  `decayFactor`.
- **Activity**: finished. Create one from a number and unit (`Activity(12.4,
  'mCi')`) or text (`Activity('10.4 millicuries')`). Output getters for every
  unit (`inMillicurie`, `inMegabecquerel`, ...), `inUnit()`, `to()`,
  `format()`, arithmetic and comparison. Ambiguous units (`mbq`, `MCi`) are
  rejected instead of guessed. Counting-efficiency option for cps/cpm.
- **Radioactive**: new. `activityAfter`, `activityBefore`, `activityAt`,
  `activityNow`, `timeUntil`, `whenActivityIs`, `calibratedAt`.
- **Extensions** (optional import): `12.4.mCi`, `370.MBq`, `3.hours`.
- **For AI agents**: `subatomico` CLI with `--json`, an MCP server
  (`subatomico mcp`), JSON tool functions in `package:subatomico/agent.dart`,
  `AGENTS.md` and `llms.txt`.
- **Breaking** (from the unpublished 0.0.1): `UnitPrefix` was removed;
  `Activity.becquerel` the field is now `inBecquerel`; `curie()` and
  `millicurie()` are now the getters `inCurie` and `inMillicurie`;
  unknown isotopes throw instead of returning a zero half-life.

## 0.0.1

- Unpublished work in progress (2021).
