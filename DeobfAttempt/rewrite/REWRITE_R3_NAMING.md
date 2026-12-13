# Rewrite R3 — state and UI naming

Non-executable static review only. No gameplay, access, networking or control-flow changes.

Base R2 blob: `1365e486d3ce0fe6df1a115e33c88c5f1aad104b`
R3 blob: `33b92cbf3b9197bf33a615c8c89d17aa7ecfd6fe`

| Original | R3 | Occurrences | Review definition / assignment line | Evidence |
|---|---|---:|---:|---|
| t1 | scheduler | 524 | 154 | queue, fallback, tasks, priority; Clean scheduler |
| t5 | uiControls | 625 | 241 | ToggleSwitch, SetDropdown, SetSlider; Clean toggleSwitchTable |
| t6 | consoleLogger | 152 | 242 | log, warn, error, print; Clean console |
| t7 | uiTemplates | 68 | 243 | template assignments and Clone calls |
| t8 | uiRegistry | 88 | 303 | UI section registry and uicolor |
| t9 | threadRegistry | 78 | 403 | Add/Get/Cancel and thread list; Clean threads |
| t10 | connectionRegistry | 102 | 426 | Add/Get/Cancel and Disconnect; Clean connections |
| t12 | configSettings | 841 | 594 | configuration groups and JSON persistence; Clean settings |
| u63 | activePresetName | 44 | 1235 | loaded config and autoload filename; Clean activePresetName |
| u4613 | selectedPresetName | 25 | 70279 | selected dropdown value, distinct from loaded config |

Ten symbols, 2547 token occurrences. Lexical replacement skips strings and comments; new names had no pre-existing token or text matches. Reversal yields exactly the original R2 body. Original line mapping retained (review line = original line + 3). The outer long comment remains intact. These checks are not a full lexical-scope proof, syntax validation or runtime test. No newly audited safety guarantees. Existing access checks unchanged. Previous R1/R2 and release untouched.
