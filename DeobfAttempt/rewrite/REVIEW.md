# Atlas v1.2 Rewrite — static review R1

> Not an executable build. The original source includes destructive account-state operations and collection of identifying data. Do not execute it.

## Source

- Uploaded filename: `atlasbss_rewrite.lua (1).txt`
- Size: 1,636,961 bytes; 72,670 physical lines.
- SHA-256: `5230a592bc5c3d61cac8f780156968c94a80204e3ac947f44a12e31f759d3955`
- Original Git blob SHA-1: `2e6763b73ed14330164b91cbfe997c20eaba98ce`

The original has not been published in this public repository. The local review copy is non-executable and retains the original access-denial decisions. It is not a repaired or validated game client.

## Static safety findings

| Original lines | Finding | Local review disposition |
|---|---|---|
| 1386–1521 | Destructive crash behavior in a denial branch | Crash body omitted; denial retained |
| 1523–1687 | Destructive crash behavior in another denial branch | Crash body omitted; denial retained |
| 72120–72670 | Destructive tail including account-state operations and identifying telemetry | Entire tail omitted; no replacement functionality |

Other network calls, downloaded code and client dependencies are not validated. No source was executed.

## First readability pass

| Original symbol | Review name | Original definition line |
|---|---|---:|
| geniter | createGeneralIterator | 14 |
| u44 | showNotification | 245 |
| v49 | formatCompactNumber | 306 |
| v170 | containsArrayValue | 344 |
| v50 | requestWithStatusLogging | 355 |
| v51 | deepCopyTable | 387 |
| v64 | mergePresetSettings | 1233 |

131 textual symbol occurrences renamed in the offline review. Original source line mapping retained (review line = original line + 3). The review is enclosed in a Lua long comment to prevent accidental execution. Renaming is not a proof of semantic equivalence.

## Next review scope

Check lexical scopes, remaining network and file side effects, and verify generic helper behavior in isolated, authorized test fixtures. Keep existing access checks intact. No changes to release, testrealm, or previous archives.
