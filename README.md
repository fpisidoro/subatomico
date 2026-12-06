# subatomico

[![CI](https://github.com/fpisidoro/subatomico/actions/workflows/ci.yml/badge.svg)](https://github.com/fpisidoro/subatomico/actions/workflows/ci.yml)

Radioactivity unit conversions, half-life, and decay calculations made quick and easy for Dart. These calculations are not difficult, but this package was created to help reduce the work of looking up conversion factors and equations. You should be able to write them almost the way you would say them.

subatomico also has a command line tool and an [MCP](https://modelcontextprotocol.io) server, so AI agents can use the same calculations with sourced half-lives instead of recalling numbers from memory. See [AI agents and the command line](#ai-agents-and-the-command-line).

If you use subatomico in your app, please let us know, so we can proudly let everyone else know.

### Getting Started

```sh
dart pub add subatomico
```

```dart
import 'package:subatomico/subatomico.dart';
```

The subatomico package consists of only three easy classes:
- **Radionuclide** - specify the isotope
- **Activity** - specify how much radioactivity
- **Radioactive** - calculate decay

### Quick Overview Example
I have a 12.4 mCi dose of F-18 fluorodeoxyglucose right now, but the patient is unable to be injected for another 3 hours. What will be the new activity at that time?

```dart
var dose = Radioactive('F-18', '12.4 mCi');

print(dose.activityAfter(Duration(hours: 3)));  // 3.979 mCi
```

And when will it be down to 5 mCi?

```dart
print(dose.timeUntil('5 mCi'));       // 2:23:50 (a Duration)
print(dose.whenActivityIs('5 mCi'));  // the DateTime it gets there
```

This is probably enough to get most of you started, but read on for more options on input and output.

## Radionuclide class (for half-life)
You would want to create an instance of the **Radionuclide** class for the following situations:
 - to reference built-in half-life values without having to look them up. The half-lives of 79 radioisotopes used in industry are included, especially those used in nuclear medicine.
 - to specify a radionuclide for the **Radioactive** class for decay calculations

Spelling is forgiving. The IUPAC style ("In-111", "indium-111") is preferred, but these all work:

```dart
var radioiodine = Radionuclide('I-131');
var uranium = Radionuclide('uranium-235');
var technetium = Radionuclide('Tc99m');      // both Tc-99 and Tc-99m are included
var gallium = Radionuclide('68Ga');          // mass number first is fine too
var pointSource = Radionuclide('COBALT 57'); // not the usual style, but still works
```

If you ask for something that isn't built in, the error tells you why and what to try:

```dart
Radionuclide('iodine');
// ArgumentError: "iodine" is not a built-in isotope. Include the mass number,
// e.g. I-123, I-124, I-125, I-129, I-131. ...
```

How do you know if a radioisotope is included in the built-in list? You can check individually or get a list of all (e.g. to create a pulldown menu, etc.):

```dart
bool isU238included = Radionuclide.included('U-238'); // true
bool isU237included = Radionuclide.included('U-237'); // false

var abbreviations = Radionuclide.listAbbreviations(); // Am-241, At-211, etc.
var fullNames = Radionuclide.listFullNames();         // americium-241, astatine-211, etc.
```

The list of radioisotopes whose half-lives are built in:
>Am-241, At-211, Au-195, Ba-133, Bi-212, Bi-213, C-11, C-14, Ca-45, Cd-109, Cl-36, Co-57, Co-58, Co-60, Cr-51, Cs-131, Cs-137, Cu-62, Cu-64, Cu-67, Dy-165, Er-169, F-18, Fe-55, Fe-59, Ga-67, Ga-68, Ge-68, H-3, Ho-166, I-123, I-124, I-125, I-129, I-131, In-111, In-113m, Ir-192, Kr-81m, Kr-85, Lu-177, Mo-99, N-13, Na-22, Na-24, Ni-63, O-15, P-32, P-33, Pb-212, Pd-103, Po-210, Pu-239, Ra-223, Ra-226, Rb-81, Rb-82, Re-186, Re-188, Rn-222, S-35, Sc-47, Se-75, Sm-153, Sn-113, Sr-82, Sr-85, Sr-89, Sr-90, Tc-99, Tc-99m, Th-227, Tl-201, U-235, U-238, W-188, Xe-133, Y-90, Yb-169

The half-lives are evaluated nuclear data (ENSDF), taken from the [IAEA Nuclear Data Services](https://www-nds.iaea.org/relnsd/vcharthtml/VChartHTML.html) API. Each isotope knows where its number came from:

```dart
var f18 = Radionuclide('F-18');
f18.halflifeText;      // 109.77 min
f18.halflife;          // a Dart Duration
f18.halflifeInHours;   // 1.8295
f18.decayConstant;     // λ = ln 2 / T½, per second
f18.decayMode;         // EC+B+
f18.source;            // ENSDF via IAEA Nuclear Data Services (evaluation ...)
```

If an isotope is *not* in this list, you can create *any* **Radionuclide** by providing the half-life as a Dart **Duration**:

```dart
var uranium237 = Radionuclide.halflife(Duration(days: 6, hours: 18));
```

A Dart **Duration** can't hold more than about 292,000 years, so for I-129, U-235 and U-238 use `halflifeInSeconds` or `halflifeInYears` instead of `halflife`.

## Activity class (for unit conversion)
You would want to create an instance of the **Activity** class for the following situations:
 - to easily convert radioactivity units between curies, becquerels, disintegrations per minute, etc.
 - to specify a radioactivity amount for the **Radioactive** class for decay calculations

### Create an Activity

```dart
var initialActivity = Activity.millicurie(10.0);
var radioiodineDose = Activity.microcurie(257);
var basicActivity = Activity.becquerel(3.7e10);
var sourceActivity = Activity.megabecquerel(1.2);

var doseActivity = Activity(12.4, 'mCi');
var injectedDose = Activity('10.4 millicuries');
var wipeTest = Activity('52,004 dpm');
```

Units can be written as symbols or words, singular or plural: Bq, kBq, MBq, GBq, TBq, Ci, mCi, µCi (or uCi), nCi, pCi, dps, dpm, cps, cpm, "megabecquerels", "counts per minute", and so on. Capital letters only matter where they change the meaning: "MBq" (mega) and "mBq" (milli) are different, so a lower-case "mbq" is an error that asks you which one you meant.

Counts (cps, cpm) are treated as decays, which assumes 100% counting efficiency. If you know your detector's efficiency, pass it in:

```dart
var trueActivity = Activity.countsPerMinute(52004, efficiency: 0.32);
```

### Activity outputs

```dart
var dose = Activity(12.4, 'mCi');

dose.inMegabecquerel;   // 458.8
dose.inGigabecquerel;   // 0.4588
dose.inBecquerel;       // 458800000.0
dose.inMicrocurie;      // 12400.0
dose.inUnit('kBq');     // 458800.0 — any unit, by name

print(dose);            // 12.4 mCi
print(dose.to('MBq'));  // 458.8 MBq
dose.format(unit: 'GBq', significantFigures: 2);  // 0.46 GBq
```

Activities can be added, subtracted, scaled and compared:

```dart
var total = Activity('10 mCi') + Activity('185 MBq');  // 15 mCi
Activity('1 mCi') == Activity('37 MBq');               // true
```

## Radioactive class (for nuclear decay)
Create a **Radioactive** instance by providing all three of the following:
1. the radionuclide, using the **Radionuclide** class or just its name
2. the radioactivity amount, using the **Activity** class or just text like `'12.4 mCi'`
3. the time the radioactivity amount occurs or is measured, using a Dart **DateTime** (leave it out to mean right now)

```dart
var f18 = Radionuclide('F-18');
var initialActivity = Activity(12.4, 'mCi');
var calibrationTime = DateTime(2026, 12, 6, 8, 0);

var f18fdg = Radioactive(f18, initialActivity, calibrationTime);

// or, the short way
var sameDose = Radioactive('F-18', '12.4 mCi', calibrationTime);
```

### Decay forward and back

```dart
f18fdg.activityAfter(Duration(hours: 3));       // 3.979 mCi
f18fdg.activityBefore(Duration(minutes: 30));   // decay back to earlier
f18fdg.activityAt(DateTime(2026, 12, 6, 11, 0));
f18fdg.activityNow;
```

Results come back in the same unit you started with. Use `.inMegabecquerel`, `.to('MBq')`, etc. to change it.

### Time to reach an activity

```dart
f18fdg.timeUntil('5 mCi');        // Duration: 2 h 24 min after calibration
f18fdg.whenActivityIs('5 mCi');   // DateTime: 10:23:50
```

If the target is *higher* than the calibrated activity, `timeUntil` is negative: the source had that activity before calibration.

### Shorthand (optional)

If you like, a second import lets you write numbers with units directly:

```dart
import 'package:subatomico/extensions.dart';

var dose = Radioactive('F-18', 12.4.mCi);
dose.activityAfter(3.hours);   // 3.979 mCi
370.MBq.inMillicurie;          // 10.0
```

## AI agents and the command line

The same calculations are available without writing Dart, for scripts and for AI agents. Every answer includes the formula with the numbers filled in and the source of the half-life, so the working can be checked.

### Install

```sh
dart pub global activate subatomico
```

or build a standalone binary that doesn't need Dart:

```sh
dart compile exe bin/subatomico.dart -o subatomico
```

### Command line

```sh
$ subatomico decay F-18 "12.4 mCi" 3h
3.979 mCi
A = A0 × 0.5^(t / T½) = 12.4 mCi × 0.5^(3 h / 109.77 min) = 3.97919 mCi

$ subatomico time F-18 "12.4 mCi" "5 mCi" --from 2026-12-06T08:00:00-10:00
2 h 24 min
t = T½ × log2(A0 / A) = 109.77 min × log2(12.4 mCi / 5 mCi) = 2.39727 h
Reached at 2026-12-06T20:23:50.162102Z

$ subatomico convert 10mCi MBq GBq
370 MBq
0.37 GBq

$ subatomico halflife tc99m
Tc-99m (technetium-99m): T½ = 6.0072 h
```

Add `--json` to any command for machine-readable output. Run `subatomico help` for everything else, including `--halflife` for isotopes that aren't built in.

### MCP server (Claude and other agents)

`subatomico mcp` runs a [Model Context Protocol](https://modelcontextprotocol.io) server over stdio with these tools:

| Tool | What it does |
| --- | --- |
| `convert_activity` | Convert between activity units |
| `get_halflife` | Look up a built-in half-life, with its source |
| `decay_activity` | Decay an activity forward or back in time |
| `time_to_activity` | How long until a source reaches an activity, and when |
| `list_isotopes` | List the built-in isotopes |

To add it to Claude Code:

```sh
claude mcp add subatomico -- subatomico mcp
```

For other clients (Claude Desktop, Cursor, ...), add it to the client's MCP config:

```json
{
  "mcpServers": {
    "subatomico": { "command": "subatomico", "args": ["mcp"] }
  }
}
```

Agents working in a codebase that uses this package can read [AGENTS.md](AGENTS.md). [llms.txt](llms.txt) gives a short summary for language models.

## A note on safety

subatomico does the arithmetic and gives you sourced half-lives. It is not a substitute for a dose calibrator, your institution's procedures, or a qualified person checking patient doses.

## Updating the half-life data

```sh
python3 tool/update_halflives.py
```

This regenerates `lib/src/data/halflives.dart` from the IAEA API. To add an isotope, add it to the list at the top of the script.
