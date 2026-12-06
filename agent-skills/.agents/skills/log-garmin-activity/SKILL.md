---
name: log-garmin-activity
description: Log a Garmin Connect activity in a Kaizen daily note from a pasted activity link or ID, optionally with exercise weights, reps, or sets. Use for kettlebell workouts, bicycle rides, and motocross/enduro rides, including a bare Garmin Connect activity URL in a training-log context.
---

# Log Garmin activity

## Fetch the activity

Accept `https://connect.garmin.com/app/activity/<id>` and `https://connect.garmin.com/modern/activity/<id>` (ignore query and fragment), or a numeric ID when the user asks to log it. Use the canonical `https://connect.garmin.com/app/activity/<id>` in new entries. Pass only the digits to the script, never execute or fetch an arbitrary URL.

Use the current Kaizen checkout, or `${KAIZEN_REPO:-$HOME/kaizen}` if invoked elsewhere. Confirm it contains `scripts/garmin-stats/pyproject.toml` before reading or writing journal entries. From that repo root, replace `ACTIVITY_ID` with the validated ID:

```bash
uv run --project scripts/garmin-stats --locked python - ACTIVITY_ID <<'PY'
import json
import sys
from garmin_stats.garmin_client import connect

activity = connect().get_activity(sys.argv[1])
summary = activity.get("summaryDTO") or {}
fields = (
    "startTimeLocal", "duration", "distance", "averageHR", "maxHR",
    "averageBikeCadence", "maxBikeCadence", "averagePower", "maxPower",
)
print(json.dumps({
    "name": activity.get("activityName"),
    "type": (activity.get("activityTypeDTO") or {}).get("typeKey"),
    "location": activity.get("locationName"),
    **{key: summary[key] for key in fields if summary.get(key) is not None},
}, indent=2))
PY
```

This reuses the Garmin Stats cached login (`~/.garminconnect`, or `GARMINTOKENS`); it does not write any journal notes. If the session is missing or expired, ask the user to run `uv run --project scripts/garmin-stats --locked garmin-stats --login` interactively and retry once they are signed in. Never read or print tokens, request credentials or MFA in chat, or run the daily-stats writer or cron wrapper. For an inaccessible activity, report the failure without inventing metrics.

## Choose the note and activity

- Use the date from `startTimeLocal`, not UTC or today's date, unless the user explicitly names a different journal date. If no local date is available, use an explicit user-supplied date or ask.
- Prefer the user's activity label, then a matching journal entry, then the Garmin name and type. Use `[[kettlebells]]` for kettlebells and `[[bicycle]]` for cycling. Garmin can record kettlebells as generic `indoor_cardio`; the supplied movements can identify it. For Garmin motocross/motorcycling, use `[[enduro]]` for enduro (the usual journal label for these rides) and `[[Motocross]]` if the user or activity context identifies track motocross. If the type and context are still ambiguous, ask one short question rather than guessing.
- Round `duration` to seconds, using `M:SS` or `H:MM:SS`; do not substitute moving or elapsed time. Garmin distance is in meters: divide by `1609.344` and format miles to two decimals. Heart rate is average / peak, in bpm. Omit absent metrics and zero distance; if only one heart-rate value exists, label it `avg` or `peak`.

## Write the training block

Search dated journal notes for the activity ID in Garmin activity links, then read `<YYYY-MM-DD>.md` in the repo root. If already logged on the target date, leave it alone unless adding supplied details or applying an explicit correction to that block. Match the ID regardless of whether an existing link uses `/app/` or `/modern/`. If the ID is already logged on a different day, do not add a second copy or move it without an explicit request.

Put the block under `### training`, reusing an unambiguously empty matching placeholder if present. Otherwise append a `####` block within the section; add `### training` before `### log` if missing, or at the end if neither section exists. Preserve other activities, daily stats, and handwritten details. For a missing daily note, create `<YYYY-MM-DD>.md` with `title: YYYY-MM-DD` and a `date` frontmatter field set to the current ISO 8601 UTC creation timestamp, then `## YYYY-MM-DD` and `### training`.

### Kettlebells

Use one session line with the supplied set count, duration, HR, and `[Garmin](…)`, in that order; omit unspecified parts. Say `rounds` only if the user describes a circuit. Then one bullet per movement:

```md
#### [[kettlebells]]

3 sets · 22:00 · HR 130 / 160 · [Garmin](https://connect.garmin.com/app/activity/ACTIVITY_ID)

- Swings — [[16 kg]] · 30 reps
- Clean to press — [[16 kg]] · 15 reps per side
- Push-ups — bodyweight · 24 reps
```

Bare rep counts are totals; no explanatory line. Only use `3 × 10` for explicitly known uniform sets, or `10, 8, 8` for explicitly known uneven sets. Do not divide totals by the set count. For changes within a movement, record each known load and its reps on one line, e.g. `Swings — [[28 kg]] · 60 reps + [[24 kg]] · 40 reps`. Keep `per side` when specified. Record known weights per movement, even if repeated. Don't assume an unspecified weight, set count, or rep count or use Garmin calorie/duration data to infer reps. A link without reps is enough to log a known kettlebell session; omit the movement list when not supplied.

### Enduro

Follow Kaizen's `templates/enduro.md`: one `#### [[enduro]]` block per ride under `### training`. Keep known event, route, stage, or day labels in the heading, using an existing event wikilink when available. Append `(incomplete)` only when the ride or recording is known to be incomplete. Give separately logged qualifiers, motos, and other stages their own blocks.

Write one summary line in this order: location, distance, duration, heart rate, activity links. Replace the placeholders below with known values and omit unknown metrics and their separators; keep the activity link. Don't use `::` fields.

```md
#### [[enduro]]

Location · Distance · Duration · HR avg / peak · [Garmin](https://connect.garmin.com/app/activity/ACTIVITY_ID)
```

When updating an existing entry, preserve its location text and wikilinks as written unless the user corrects them. For new entries, prefer the user's location to Garmin's and don't create new place links. Preserve `~` estimates and HR annotations. Use Garmin Connect for new recordings; keep historical links and their original providers.

When the user identifies multiple recordings as one combined ride, keep one block and put the links at the end in source order, separated by ` / `. Number repeated provider labels (`Garmin 1`, `Garmin 2`). Check each activity ID for duplicates. Use only known combined metrics; don't treat one recording's metrics as the total. No rep fields.

### Bicycle

Follow Kaizen's `templates/bicycle.md`: one `#### [[bicycle]]` block per ride under `### training`. Write one summary line in this order: distance, duration, heart rate, cadence, power, and the canonical `[Garmin](…)` link. Omit absent metrics and their separators; keep the link. Don't use `::` fields. Leave older entries in their existing format unless explicitly asked to reformat them.

When reported, use `Cadence 85 / 102 rpm` and `Power 180 / 420 W` (average / peak). If only one value is available, label it `avg` or `peak`, e.g. `Power avg 180 W`.

Keep a known event or route name in the heading; don't use a generic Garmin activity title or infer a route from the GPS start point. Add `#zwift` to the heading only when the ride is identified as Zwift.

### Track motocross

Use `#### [[Motocross]]`, followed by `hr::`, `distance::`, `time::`, and `url::` bullets for the known ride metrics and canonical Garmin link. Add `location::` when known, preferring a user-supplied location. Keep named events or routes if supplied; don't infer them from a GPS start point. No rep fields.

Only change the intended journal entry. Do not commit, push, run the cron wrapper, or change anything in Garmin Connect. Report the note path and whether you added, updated, or found the activity already logged.
