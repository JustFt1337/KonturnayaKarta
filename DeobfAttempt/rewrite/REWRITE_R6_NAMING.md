# Rewrite R6 — UI naming pass

Non-executable static review only. R5 remains a documentation-only catalog. R6 is based on R4.

Base R4 blob: 8635b7b52780bd0ae7f72e2ef9e13809c8f9c990
R6 blob: bf4ebd3d3434f531c6676dbe52883bcd372a8d95

## Function identifiers

| Original | R6 | Occurrences | Definition line | Evidence |
|---|---|---:|---:|---|
| v101 | attachDraggableTitleBar | 6 | 61967 | Clones bar, attaches drag and visibility events |
| v3720 | createUiSlider | 68 | 63929 | Clones slider, binds drag and value callback |
| v3748 | createColorPickerButton | 2 | 64038 | Button opens HSV/RGB/hex color picker |
| v3768 | updateColorPicker | 8 | 64121 | Updates text, indicators, color state and callback |
| v3799 | bindListSearchFilter | 7 | 64275 | Connects textbox change to list visibility |
| v3812 | bindGroupedSearchFilter | 4 | 64325 | Filters nested groups and refreshes folders |
| v3829 | openConfigSelectionPopup | 2 | 64383 | Resizable configuration modal, dispatch by selection kind |
| v3842 | createConfigSelectionButton | 20 | 64500 | Button calls selection popup |

## Local arguments and state

| Review lines | Area | Mappings |
|---|---|---|
| 61967–62011 | Title bar | p495→parentWindow; p496→windowTitle; p497→onVisibilityChanged; p498→excludeFromTheme; Position2→dragStartPosition; u3453→dragStartPointer |
| 63929–63989 | Slider | p568→sliderLabel; p569→parentFolder; p570→onValueChanged; p571→minimumValue; p572→maximumValue; p573→boundSettings; p574→settingKey; p575→sliderOptions; t221→sliderControl |
| 64028–64037 | HSV conversion | p580→hue; p581→saturation; p582→brightness; color36→selectedColor; v3745→redChannel; v3746→greenChannel; v3747→blueChannel |
| 64121–64159 | Color refresh | p589→hue; p590→saturation; p591→brightness; p592→skipIndicatorUpdate; v3769→selectedColor; v3770→hexText; v3771→rgbText |
| 64383–64499 | Config modal | p599→selectionKind; p600→popupTitle; p601→boundSettings; p602→settingKey; vector25→popupSize; vector26→minimumPopupSize; v3832→popupTopOffset |
| 64500–64514 | Modal button | p605→buttonLabel; p606→popupTitle; p607→parentFolder; p608→boundSettings; p609→settingKey |

8 function identifiers, 117 occurrences; 41 scoped argument/local mappings, 203 occurrences. Total 49 mappings and 320 occurrences.

## Review observations (not fixes)

- Slider drag math divides by track width at 63959/63961; SetSlider divides by Max-Min at 63995–63996. No explicit zero-denominator checks in these functions.
- Selection button wrapper at 64500–64514 returns no value, yet a caller assigns its result at 69728. This could be intentional or a reconstruction defect; runtime equivalence unverified.

## Verification and limitations

Pinned R4 blob verified. Token-aware replacement avoids strings/comments and member accesses, with interpolation checks, expected function occurrence counts, per-range collision checks and exact reverse checks. Original line mapping and the non-executable outer comment are retained. The initial checker misidentified concatenation as member access; no output was written from that attempt. Corrected checker distinguishes '..' from '.'. Ambiguous X/X2 names deliberately left unchanged. These checks are not a full parser/scope proof; no compilation, execution or new safety audit. Existing revisions and release untouched. R6 is not a repaired or validated executable.
