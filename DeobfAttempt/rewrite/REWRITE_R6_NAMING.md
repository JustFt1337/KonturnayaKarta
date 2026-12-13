# Rewrite R6 — UI utility naming

Non-executable static review. Base R4 blob: `8635b7b52780bd0ae7f72e2ef9e13809c8f9c990`. R6 blob: `ea4faa0da8d90c90285781c71c120e61970d55f2`. R5 is documentation only.

50 name mappings; 266 token occurrences. The five function names are based on inspected definitions and call sites. Other names are limited to the listed source windows.

| Scope (review lines) | Old | New | Occurrences |
|---|---|---|---:|
| whole body | `v3720` | `createUiSlider` | 68 |
| whole body | `v3748` | `createColorPickerButton` | 2 |
| whole body | `v3829` | `openSelectionPopup` | 2 |
| whole body | `v3842` | `createSelectionPopupButton` | 20 |
| whole body | `v3768` | `updateColorPicker` | 8 |
| 63063–63071 | `p509` | `separatorParent` | 2 |
| 63063–63071 | `p510` | `separatorHeight` | 3 |
| 63072–63098 | `p511` | `labelText` | 3 |
| 63072–63098 | `p512` | `labelParent` | 3 |
| 63072–63098 | `p513` | `wrapLabelText` | 2 |
| 63099–63180 | `p514` | `tabName` | 4 |
| 63099–63180 | `p515` | `tabIcon` | 2 |
| 63099–63180 | `p516` | `enableSecondColumn` | 4 |
| 63099–63180 | `p517` | `selectInitially` | 2 |
| 63929–63989 | `p568` | `sliderLabel` | 3 |
| 63929–63989 | `p569` | `sliderParent` | 2 |
| 63929–63989 | `p570` | `sliderCallback` | 4 |
| 63929–63989 | `p571` | `minimumValue` | 2 |
| 63929–63989 | `p572` | `maximumValue` | 2 |
| 63929–63989 | `p573` | `sliderSettings` | 5 |
| 63929–63989 | `p574` | `sliderSettingKey` | 4 |
| 63929–63989 | `p575` | `sliderOptions` | 10 |
| 63929–63989 | `t221` | `sliderControl` | 15 |
| 64028–64037 | `p580` | `hue` | 2 |
| 64028–64037 | `p581` | `saturation` | 2 |
| 64028–64037 | `p582` | `brightness` | 2 |
| 64028–64037 | `color36` | `convertedColor` | 5 |
| 64028–64037 | `v3745` | `redChannel` | 3 |
| 64028–64037 | `v3746` | `greenChannel` | 3 |
| 64028–64037 | `v3747` | `blueChannel` | 3 |
| 64038–64271 | `p583` | `colorButtonText` | 3 |
| 64038–64271 | `p584` | `colorButtonParent` | 2 |
| 64038–64271 | `p585` | `colorCallback` | 3 |
| 64038–64271 | `p586` | `colorSettings` | 4 |
| 64038–64271 | `p587` | `colorSettingKey` | 4 |
| 64038–64271 | `n93` | `currentHue` | 7 |
| 64038–64271 | `n94` | `currentSaturation` | 7 |
| 64038–64271 | `n95` | `currentBrightness` | 6 |
| 64121–64159 | `p589` | `newHue` | 7 |
| 64121–64159 | `p590` | `newSaturation` | 7 |
| 64121–64159 | `p591` | `newBrightness` | 4 |
| 64121–64159 | `p592` | `skipIndicatorUpdate` | 2 |
| 64121–64159 | `v3769` | `selectedColor` | 2 |
| 64121–64159 | `v3770` | `hexText` | 2 |
| 64121–64159 | `v3771` | `rgbText` | 2 |
| 64500–64514 | `p605` | `selectionButtonText` | 4 |
| 64500–64514 | `p606` | `selectionPopupTitle` | 2 |
| 64500–64514 | `p607` | `selectionButtonParent` | 2 |
| 64500–64514 | `p608` | `selectionSettings` | 2 |
| 64500–64514 | `p609` | `selectionSettingKey` | 2 |

## Verification

Pinned source SHA, absence of new-name collisions in edited windows, token replacement excluding quoted strings and comments, reverse mapping for each transformation, preserved line count and outer long comment. This is not a full parser or semantic scope proof. No source was executed or compiled. No algorithm, access-control or network changes. No new safety guarantees. Existing revisions and release untouched.
