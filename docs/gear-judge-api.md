# Tempus Gear Advisor API

Other addons can ask Tempus how much an item would upgrade the player, and ask the group how much it would upgrade
everyone. The shape follows Sharpie's Gear Judge (SGJ) API, so code written for one works with the other.

```lua
local API = _G.TempusGearAdvisorAPI        -- nil when Tempus is not installed
if API and API.IsReady() then
    local result, reason = API.ScoreItem(itemLink)
    if result then print(result.specName, string.format("%+.1f%%", result.upgradePct)) end
end
```

## ScoreItem(link) -> result | nil, reason

`result.upgradePct` is how much better the whole character gets, in percent (negative is a downgrade). Compare
people with `upgradePct`, never with raw scores: every character's scores are on their own scale.

| Field | Meaning |
|---|---|
| `status` | `"OK"` |
| `upgradePct`, `upgrade` | the gain as a percent of the character score, and in points |
| `itemScore`, `equippedScore` | the item's score, and the score of what it would replace |
| `equippedLink`, `equippedItemID`, `slot`, `replaces` | what it replaces, the first slot taken, and every slot taken (a two-hander takes 16 and 17) |
| `equipped` | this exact item is already worn |
| `spec`, `specName` | the build judged, for example `RETRIBUTION`, `Retribution` |
| `characterScore`, `newCharacterScore` | the whole character now and with the item |
| `parts`, `unscored` | the stats that moved the score, and stats with no weight |
| `note`, `requiredLevel` | a plain warning ("Also takes off your shield"), and the level still needed |

Failure reasons: `NOT_CACHED` (the game has not loaded the item; try again in a second), `NOT_USABLE` (wrong armor or
weapon type), `NOT_EQUIPPABLE`, `NOT_READY`, `BAD_LINK`, `ERROR`.

Rules the judge follows: the slot with the weakest item is the one replaced (rings, trinkets, one-hand weapons); a
two-hander is compared with both hands; a shield tank is never told a two-hander is an upgrade; a unique item you wear
can only replace itself; items whose stats the build does not use score 0.

## Other calls

- `API.GetSpec()` returns the build code and label judged.
- `API.GetVersion()` returns the API version (1) and the Tempus version.
- `API.RegisterCallback("SCORES_CHANGED", fn)` runs after gear, talents, level, form or settings change; earlier
  results are out of date. `"SCORES_RECEIVED", fn(playerName, result)` runs for every group answer.
- `API.RequestScores(itemLinkOrList, "RAID" | "PARTY" | "GUILD" | "INSTANCE_CHAT" | "WHISPER", target, fn)` asks the
  group. `fn(playerName, result)` runs once for the player at once and once per member who answers. Members without a
  gear judge addon, or with answering switched off, do not answer: treat no answer as unknown.

## Wire format

Tempus speaks SGJ's addon message protocol (prefix `SGJ`, fields joined by `~`), so Tempus and SGJ users answer each
other. If SGJ itself is installed it answers requests, and Tempus stays quiet.

```
Request:  Q~1~<requestId>~<itemString>^<itemString>...
Answer:   A~1~<requestId>~<itemID>~<status>~<upgradePct>~<itemScore>~<equippedScore>~<slot>~<equippedItemID>~<specKey>
```

Status codes: `OK`, `NC` not cached, `NU` not usable, `NE` not equippable, `NR` not ready, `ER` error. Players can switch
answering off under Convenience > Gear scores.

## Limits

Scores use community-estimate stat weights, so treat them as a guide. They do not model hit or expertise caps, set
bonuses, gems you have not socketed, or enchants.
