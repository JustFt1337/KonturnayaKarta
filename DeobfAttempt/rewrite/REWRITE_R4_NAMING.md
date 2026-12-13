# Rewrite R4 — configuration and utility naming

Non-executable static review only. No changes to gameplay, access controls, or configuration behavior.

Base R3 blob: 33b92cbf3b9197bf33a615c8c89d17aa7ecfd6fe
R4 blob: 8635b7b52780bd0ae7f72e2ef9e13809c8f9c990

50 scoped name mappings, 184 token occurrences. The changes are restricted to the following ranges (R3/R4 review line numbers).

| Lines | Function or block | Representative mappings |
|---|---|---|
| 309–345 | formatCompactNumber | p20 → inputNumber; v164 → roundedNumber; v166 → absoluteValue; t31 → magnitudeSuffixes |
| 347–353 | containsArrayValue | p21 → array; p22 → targetValue |
| 390–402 | deepCopyTable | p25 → sourceTable; t32 → copiedTable |
| 1236–1260 | mergePresetSettings | p44 → incomingPreset; v196 → incomingSection; v199 → incomingValue; v201 → incomingNestedValue |
| 1268–1285 | Autoload preset | v202 → autoloadFilename; v203 → presetJson |
| 69006–69032 | deepEqual | p752 → leftValue; p753 → rightValue |
| 70279–70380 | Preset selection, rename and deletion UI | now2 → deleteConfirmTimestamp; p787 → chosenPresetName; p789 → newPresetName |
| 70381–70416 | Load preset UI | v4618 → selectedPresetFilename; result → decodedDefaults; result2 → decodedSelectedPreset |
| 70427–70454 | Create preset UI | p790 → presetTemplate; s18 → availablePresetFilename |
| 70464–70500 | Import preset UI | p792 → importJson; s19 → importPresetFilename; result → importedPreset |

Static observations (not fixed in this revision):
- formatCompactNumber returns the unsigned absolute value for negative inputs with magnitude below 1000 (319–320).
- deepCopyTable and deepEqual do not explicitly handle cyclic tables.
- Load Config writes the autoload selection before confirming that both JSON decodes succeed (70388–70397).
- Blue and Red preset template options explicitly report that they are unavailable (70439–70449).
- The import callback checks decoding success but does not explicitly validate the top-level type and nested schema before using decoded fields (70464–70494).

Verification: checked the pinned R3 blob SHA; no pre-existing new names in each edited range; lexical token replacement skips quoted strings and comments; reverse mapping reproduces each original edited range byte-for-byte; line count and outer long-comment guard preserved. This is not a full parser or semantic scope proof. No source was compiled or executed, and the previous safety audit was not expanded. R1–R3 and release unchanged.
