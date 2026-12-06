/// One row of the built-in half-life table.
class NuclideData {
  /// IUPAC-style symbol, e.g. `Tc-99m`.
  final String symbol;

  /// Full name, e.g. `technetium-99m`.
  final String name;

  /// Half-life as published by the evaluation, e.g. `6.0072 h`.
  final String halflifeText;

  /// Half-life in seconds.
  final double halflifeSeconds;

  /// Main decay mode code from ENSDF (`B-`, `EC`, `EC+B+`, `A`, `IT`).
  final String decayMode;

  /// ENSDF evaluation cut-off date for this nuclide.
  final String evaluationDate;

  const NuclideData(this.symbol, this.name, this.halflifeText,
      this.halflifeSeconds, this.decayMode, this.evaluationDate);
}
