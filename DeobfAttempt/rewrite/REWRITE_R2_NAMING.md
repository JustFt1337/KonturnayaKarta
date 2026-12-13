# Rewrite Review R2 — naming map

Static, non-executable review only. No gameplay or access-control logic changed. R1 is the base.

| Original symbol | R2 symbol | Identifier occurrences | Review definition line |
|---|---|---:|---:|
| `v3580` | `createUiSeparator` | 11 | 63063 |
| `v3581` | `createUiLabel` | 46 | 63072 |
| `v3582` | `createUiTab` | 12 | 63099 |
| `v3583` | `createUiFolder` | 70 | 63181 |
| `v3584` | `createUiButton` | 17 | 63305 |
| `v3585` | `createUiToggle` | 282 | 63355 |
| `v3586` | `createUiTextBox` | 16 | 63480 |
| `v3587` | `createUiDropdown` | 81 | 63560 |
| `v3668` | `formatDropdownItemText` | 6 | 63654 |
| `v3743` | `formatColorChannels` | 4 | 64028 |
| `v4448` | `deepEqual` | 6 | 69006 |

Total: 11 functions, 551 identifier occurrences. R1 line numbering retained.

Eight names correspond directly to names in Clean; the dropdown name is normalized to reflect generic use, and the tab name is descriptive. All changes reverse exactly to the R1 body. No compiler or execution tests performed. Remaining network/client dependencies are unaudited.

R2 Git blob SHA-1: `1365e486d3ce0fe6df1a115e33c88c5f1aad104b`.
