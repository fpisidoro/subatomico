# subatomico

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

## More examples
Here are some everyday questions from the hot lab and the radiation safety office. All of these are in [example/scenarios.dart](example/scenarios.dart), so you can run them yourself.

#### What's left in the vial after lunch?
I calibrated a Tc-99m vial at 30 mCi at 7:00 AM. How much is in it at 1:00 PM?
```dart
var vial = Radioactive('Tc-99m', '30 mCi', DateTime(2026, 12, 7, 7, 0));
vial.activityAt(DateTime(2026, 12, 7, 13, 0));  // 15.01 mCi
```

#### How much do I draw up ahead of time?
The patient needs 10 mCi of F-18 at 2:00 PM, but I'm drawing the dose at 12:30. How much should be in the syringe?
```dart
var needed = Radioactive('F-18', '10 mCi', DateTime(2026, 12, 7, 14, 0));
needed.activityAt(DateTime(2026, 12, 7, 12, 30));  // 17.65 mCi
```

#### What's the latest I can inject?
We labeled 30 mCi of Ga-68 PSMA at 9:00 AM, and the prescribed dose is 5 mCi. When does it get down to that?
```dart
var ga68 = Radioactive('Ga-68', '30 mCi', DateTime(2026, 12, 7, 9, 0));
ga68.whenActivityIs('5 mCi');  // 11:55 AM
ga68.timeUntil('5 mCi');       // 2 h 55 min
```

#### The capsule is calibrated for a different day
An I-131 capsule is calibrated for 150 mCi on Friday at noon, but the patient is treated Thursday at 9:00 AM. What is it then?
```dart
var capsule = Radioactive('I-131', '150 mCi', DateTime(2026, 12, 11, 12, 0));
capsule.activityAt(DateTime(2026, 12, 10, 9, 0));  // 165.3 mCi
```

#### The label is in becquerels
The Lu-177 label says 7.4 GBq. How many millicuries is that?
```dart
Activity('7.4 GBq').inMillicurie;  // 200.0
```

#### Did the wipe test pass?
My wipe counted 2,200 cpm on a counter that is 30% efficient. Is that under the 0.005 µCi limit?
```dart
var wipe = Activity.countsPerMinute(2200, efficiency: 0.30);
var limit = Activity('0.005 µCi');

wipe.format(unit: 'dpm');  // 7333 dpm
limit.format(unit: 'dpm'); // 11100 dpm
wipe < limit;              // true, it passes
```

#### How long do I hold the waste?
How long is 10 half-lives of I-131 for decay-in-storage, and how much is left after that?
```dart
var i131 = Radionuclide('I-131');
var hold = i131.halflife * 10;    // 80 d 6 h
i131.decayFactor(hold);           // 0.00098, under 0.1% left
```

#### How hot is that old check source now?
Our Cs-137 check source was 200 µCi on June 1, 1995. What is it today?
```dart
var checkSource = Radioactive('Cs-137', '200 µCi', DateTime(1995, 6, 1));
checkSource.activityNow;  // 96.74 µCi on December 7, 2026
```

#### An isotope that isn't built in
I have 100 mCi of Tb-161, with a half-life of 6.89 days. What will it be in 3 days?
```dart
var tb161 = Radionuclide.halflife(Duration(hours: 165, minutes: 22));
var dose = Radioactive(tb161, '100 mCi', DateTime(2026, 12, 7, 8, 0));
dose.activityAfter(Duration(days: 3));  // 73.95 mCi
```

#### Adding up mixed units
I have one vial labeled in mCi, one in MBq and one in µCi. What's the total?
```dart
var total = Activity('10 mCi') + Activity('185 MBq') + Activity('2500 µCi');
print(total);            // 17.5 mCi
print(total.to('MBq'));  // 647.5 MBq
```

## AI agents and the command line

The same calculations are available without writing Dart, for scripts and for AI agents. Every answer includes the formula with the numbers filled in and the source of the half-life, so the working can be checked.

### Download (no Dart needed)

Ready-to-run programs are on the [Releases page](https://github.com/fpisidoro/subatomico/releases). Pick the one for your computer:

| Computer | File |
| --- | --- |
| Mac with Apple Silicon (M1 or later) | `subatomico-macos-arm64` |
| Linux, Intel/AMD | `subatomico-linux-x64` |
| Linux, ARM (e.g. Raspberry Pi, Graviton) | `subatomico-linux-arm64` |

Then make it runnable and put it on your PATH. For a Mac:

```sh
curl -L -o subatomico https://github.com/fpisidoro/subatomico/releases/latest/download/subatomico-macos-arm64
chmod +x subatomico
sudo mv subatomico /usr/local/bin/
```

On Linux, the same steps work with the Linux file name.

If you download with a web browser instead of `curl`, macOS will refuse to open the file the first time ("cannot be verified"), because the program isn't signed by Apple. Clear that once with:

```sh
xattr -d com.apple.quarantine subatomico
```

### Install with Dart

If you have Dart (this is also the way for Windows and Intel Macs):

```sh
dart pub global activate subatomico
```

### Command line

The same questions, from a terminal:

```sh
# What's left in the Tc-99m vial at 1 PM?
$ subatomico decay Tc-99m "30 mCi" --from 2026-12-07T07:00 --at 2026-12-07T13:00
15.01 mCi
A = A0 × 0.5^(t / T½) = 30 mCi × 0.5^(6 h / 6.0072 h) = 15.0125 mCi

# How much F-18 to draw 90 minutes early? (a minus sign means earlier)
$ subatomico decay F-18 "10 mCi" -- -90min
17.65 mCi
A = A0 × 0.5^(t / T½) = 10 mCi × 0.5^(-1.5 h / 109.77 min) = 17.6528 mCi

# When is the Ga-68 down to 5 mCi?
$ subatomico time Ga-68 "30 mCi" "5 mCi" --from 2026-12-07T09:00
2 h 55 min
t = T½ × log2(A0 / A) = 67.71 min × log2(30 mCi / 5 mCi) = 2.91713 h
Reached at 2026-12-07T11:55:01.668655

# How long until the I-131 waste is down to 1%?
$ subatomico time I-131 "50 µCi" "0.5 µCi"
53 d 7 h
t = T½ × log2(A0 / A) = 8.0252 d × log2(50 µCi / 0.5 µCi) = 53.3183 d

# The label is in GBq
$ subatomico convert "7.4 GBq" mCi
200 mCi

# An isotope that isn't built in
$ subatomico decay --halflife "6.89 d" "100 mCi" 3d
73.95 mCi

# Look up a half-life
$ subatomico halflife lutetium-177
Lu-177 (lutetium-177): T½ = 6.6443 d
Decay mode: B-. Source: ENSDF via IAEA Nuclear Data Services (evaluation 30-Aug-2019).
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

If you downloaded the program to somewhere other than your PATH, use its full path as the `command`, e.g. `"/usr/local/bin/subatomico"`.

Then just ask in plain language. The agent calls subatomico instead of recalling half-lives from memory, and shows the formula and where the half-life came from:

> *My patient's F-18 FDG dose was 12.4 mCi at 8:00 this morning. What will it be at 11:15?*

> *We have 740 MBq of Tc-99m calibrated at 6 AM. At what time will it be 10 mCi?*

> *Our I-131 waste bin read 50 µCi on November 1. When can it go out as regular trash at under 0.5 µCi?*

> *Convert 3.2 GBq of Lu-177 to millicuries and tell me what it will be in 48 hours.*

Agents working in a codebase that uses this package can read [AGENTS.md](AGENTS.md). [llms.txt](llms.txt) gives a short summary for language models.

## A note on safety

subatomico does the arithmetic and gives you sourced half-lives. It is not a substitute for a dose calibrator, your institution's procedures, or a qualified person checking patient doses.

## Updating the half-life data

```sh
python3 tool/update_halflives.py
```

This regenerates `lib/src/data/halflives.dart` from the IAEA API. To add an isotope, add it to the list at the top of the script.
