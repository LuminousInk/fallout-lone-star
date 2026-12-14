# Script handoff

The December 14 Brazos update starts with the T3 draft in [drafts/BrazosFactions.txt](drafts/BrazosFactions.txt). The release validator checks the draft against the active cue schema, but the generator still ships only Factions.txt. Activate each faction after its location, voice, actual perks, character rig and map pins agree. Check the 24-character public name limit in context, particularly the abbreviated Sinkhole label. Keep the existing generated text in sync when integrating.

Diego assigned the creative writing to Claude in T3 using its installed avoid-ai-writing skill. Codex owns implementation, integration and QA. Keep drafting and editorial passes with Claude. For a change, provide the cue IDs, gameplay facts, timing, character limit and reveal rules. Have Claude apply the skill to its own draft before handing it back. Read the revision in context with the triggering code. Never add credential files, local session output, reference originals or provider skill files to the repository.

- Script.txt contains the current campaign, background exchanges, radio calls, terminal copy, discoveries and conditional endings.
- Factions.txt contains eight entries for each of the seven leaders. IDs are in Strength, Perception, Endurance, Charisma, Intelligence, Agility and Luck order.
- cues.json sets maximum text lengths, engine-provided prefixes or suffixes and visibility. Default visibility is server-only. Each physical line has a unique case-sensitive ID followed by one space and its text.
- Run `node scripts/manuscript.cjs` and `node tests/manuscript.cjs`. The generator splits source into DialogueText on the server and DisplayText in Shared. The build checks both. Commit both generated modules with the sources. Never edit generated text in Studio.
- All six found pages stay server-side until discovery. Only the orders can disclose the reason for the raid, following a cleared day 50 and an explicit search. The ending uses only encountered consequences.

For a shipment use `./scripts/release.ps1`. Test every new response in the wrist interface and keep the sensor data and save tests in sync with the script.
