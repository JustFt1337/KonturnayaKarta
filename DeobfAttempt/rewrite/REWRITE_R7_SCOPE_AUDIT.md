# Rewrite R7 — targeted scope and closure audit

## Baseline and reconciliation

- Main snapshot: `b1d8b4b2d739001d2c929e3d270c823089029546`
- Current R6 blob: `bf4ebd3d3434f531c6676dbe52883bcd372a8d95`
- Earlier R6 commit 4205446418e52bd01d1ac65747d7ea84366acf3f contains blob ea4faa0da8d90c90285781c71c120e61970d55f2.
- The two R6 versions differ on 166 lines. Current R6 differs from R4 on 226 lines. All three have the same line count.
- Independently replayed the CURRENT R6 naming report on R4 (blob 8635b7b52780bd0ae7f72e2ef9e13809c8f9c990), using token-aware replacement excluding strings and comments. The rebuilt text exactly matches current R6, with zero differing lines: 117 function-name occurrences and 203 scoped occurrences (320 total, 49 mappings).
- This verifies the actual text transformation, not semantic equivalence, lexical scope correctness across the whole file, or runtime safety. No original source compiled or executed.

## Targeted closure review

| Area | Source | Observation | Assessment |
|---|---|---|---|
| Draggable title bar | [61967–62011](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L61967-L62011) | Local dragStartPointer, dragStartPosition and visible are declared inside the constructor and referenced by its callbacks. Definition precedes the four call sites. | Per-constructor state visible in source; drag-event ordering remains a runtime dependency. |
| Slider | [63929–63989](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L63929-L63989) | X, X2 and sliderControl are per-constructor locals. DragContinue shadows its c parameter with a numeric local c after using the original pointer. | Shadowing is not by itself a lost capture. Width may be zero or state uninitialized if event assumptions fail. |
| Color picker | [64121–64159](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L64121-L64159) | updateColorPicker reads outer n93/n94/n95 and bound settings; n95 is read for the brightness indicator before assignment of brightness. | Capture is visible. Indicator can use the previous brightness; rendering impact untested. |
| Preset callbacks | [70279–70380](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L70279-L70380) | selectedPresetName and deleteConfirmTimestamp are locals shared by related callbacks. | Shared state is explicit, not proof of correct confirmation lifecycle. |
| Deferred refresh | [70393–70405](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L70393-L70405) and [71470–71471](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L71470-L71471) | Callback calls u34, which has an outer local declaration at line 49 and later function assignment at 71470. | Late lookup through a captured variable; not an immediate nil snapshot. Availability depends on initialization completing. |

## Other observed defects and review candidates

| Source | Finding | Confidence |
|---|---|---|
| [319–320](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L319-L320) | Negative compact numbers with absolute value below 1000 lose their sign. | Direct branch behavior; inherited candidate from R4. |
| [63957–63963](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L63957-L63963) and [63991–64003](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L63991-L64003) | Slider drag divides by width; SetSlider divides by Max-Min without explicit zero guards. | Conditional defect; not proven reachable. |
| [64136–64151](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L64136-L64151) | Brightness indicator calculation reads old n95 before new value is stored. | Confirmed ordering; visible symptom untested. |
| [64500–64514](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L64500-L64514) and [69727–69728](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L69727-L69728) | createConfigSelectionButton has no explicit return, while callers assign its result. | Nil result confirmed; downstream impact not established. |
| [70310–70329](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L70310-L70329) | Rename callback has no explicit same-name or existing-target guard before file write/delete. | Potential preset loss; file behavior not tested. |
| [70365–70380](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L70365-L70380) | Delete confirmation timestamp is not tied to selected preset and not reset in success branch. | State mismatch risk; callback interaction untested. |
| [70388–70399](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L70388-L70399) | Autoload selection is saved before JSON decoding and successful refresh. | Confirmed order; already noted in R4. |
| [64275–64324](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L64275-L64324) and [64325–64382](https://github.com/JustFt1337/KonturnayaKarta/blob/b1d8b4b2d739001d2c929e3d270c823089029546/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L64325-L64382) | Search filtering has a second loop that hides the first visible element encountered. | Intent unresolved (could be layout/separator handling); do not classify as a definite bug. |

## Scope and next steps

Documentation-only audit of selected generic UI and configuration closures, not a complete parser-based scope or dependency audit. No source changes, access-control changes, functional reconstruction, or new safety guarantees. Existing long-comment guard checked and retained. The next documentation step can map section boundaries and ownership of shared UI state; independent generic UI tests can be written against synthetic fixtures. Do not treat this static review as a validated executable.
