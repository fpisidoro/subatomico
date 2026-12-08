# subatomico for AI agents

subatomico calculates radioactive decay, converts activity units, and supplies
evaluated half-lives (ENSDF, via the IAEA Nuclear Data Services API). Use it
instead of recalling half-lives or conversion factors from memory.

## Three ways to call it

1. **MCP server**: `subatomico mcp` (stdio). Tools: `convert_activity`,
   `get_halflife`, `decay_activity`, `time_to_activity`, `list_isotopes`.
   Install with `dart pub global activate subatomico`, or download a
   ready-to-run program (macOS Apple Silicon, Linux x64/arm64) from
   https://github.com/fpisidoro/subatomico/releases, then
   `claude mcp add subatomico -- subatomico mcp`.
2. **CLI with JSON**: same tools from a shell.
   - `subatomico call <tool> '<json args>'` runs any tool and prints JSON.
   - `subatomico tools` prints every tool's JSON Schema.
   - Short forms: `subatomico decay F-18 "12.4 mCi" 3h --json`,
     `subatomico time F-18 "12.4 mCi" "5 mCi" --json`,
     `subatomico convert "10 mCi" MBq --json`, `subatomico halflife I-131 --json`.
   - Errors: exit code 1; with `--json`, `{"error": "..."}` on stdout.
3. **Dart library**: `import 'package:subatomico/subatomico.dart';` (see
   README.md). JSON tool functions are in `package:subatomico/agent.dart`
   (`callTool(name, args)`).

## Input conventions

- **Activity**: text, a number then a unit: `"12.4 mCi"`, `"370 MBq"`,
  `"2.5e6 dpm"`. Units: Bq, kBq, MBq, GBq, TBq, Ci, mCi, µCi/uCi, nCi, pCi,
  dps, dpm, cps, cpm, or the words. Case matters only for MBq vs mBq; a
  lower-case `mbq` is rejected as ambiguous. `MCi` is rejected too.
- **cps/cpm** are treated as decays (100% counting efficiency). Results say
  so in a `note`. Divide by detector efficiency first if you know it.
- **Isotope**: `"F-18"`, `"Tc-99m"`, `"I-131"`, `"gallium-68"`, `"68Ga"`.
  Must include the mass number. For isotopes that aren't built in, pass
  `halflife` (e.g. `"6 h 30 min"`) instead of `isotope`.
- **Elapsed time**: `"3h"`, `"90 min"`, `"1h 30m"`, `"2.5 days"`, `"PT3H"`.
  Prefix `-` for decay back (before calibration). Years are 365.25 days.
- **Date-times**: ISO 8601. Include a UTC offset
  (`"2026-12-06T08:00:00-10:00"`); output times are in UTC (`Z`).

## Output conventions

Every activity in a result looks like
`{"value": 3.979, "unit": "mCi", "display": "3.979 mCi"}`: `value` is full
precision, `display` is rounded to 4 significant figures. `decay_activity` and
`time_to_activity` also return `formula` (with numbers filled in) and
`isotope.source`. When the result matters, such as a patient dose, show the
user the formula and the half-life source.

`time_to_activity` returns a negative time when the target is higher than the
starting activity (the source had that activity before calibration).

## Built-in isotopes (79)

Am-241, At-211, Au-195, Ba-133, Bi-212, Bi-213, C-11, C-14, Ca-45, Cd-109,
Cl-36, Co-57, Co-58, Co-60, Cr-51, Cs-131, Cs-137, Cu-62, Cu-64, Cu-67, Dy-165,
Er-169, F-18, Fe-55, Fe-59, Ga-67, Ga-68, Ge-68, H-3, Ho-166, I-123, I-124,
I-125, I-129, I-131, In-111, In-113m, Ir-192, Kr-81m, Kr-85, Lu-177, Mo-99,
N-13, Na-22, Na-24, Ni-63, O-15, P-32, P-33, Pb-212, Pd-103, Po-210, Pu-239,
Ra-223, Ra-226, Rb-81, Rb-82, Re-186, Re-188, Rn-222, S-35, Sc-47, Se-75,
Sm-153, Sn-113, Sr-82, Sr-85, Sr-89, Sr-90, Tc-99, Tc-99m, Th-227, Tl-201,
U-235, U-238, W-188, Xe-133, Y-90, Yb-169

## Not covered

Parent-daughter ingrowth (generators such as Mo-99/Tc-99m), branching ratios,
dose or exposure-rate calculations, and decay correction for counting
statistics. Simple single-isotope exponential decay only.

## Working on this repository

- Dart 3, no runtime dependencies. `dart test`, `dart analyze`, `dart format .`
- `lib/src/data/halflives.dart` is generated: edit `tool/update_halflives.py`
  and rerun it, don't hand-edit.
- Tool definitions live in `lib/agent.dart`; the MCP server (`lib/mcp.dart`)
  and CLI (`bin/subatomico.dart`) are thin wrappers over it. Add a tool there
  and both pick it up.
