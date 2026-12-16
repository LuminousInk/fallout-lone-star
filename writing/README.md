# Script handoff

The active seven leaders use the December 14 [T3 draft](drafts/BrazosFactions.txt) with a second set of T3 cues for current benefits. Keep the draft as a reference. The display names use at most 24 characters. The six discovery pages use the supplied world bible verbatim. The identifiers Gin, Hotel and Signal remain tied to their original save slots at Mission San Saba, Wattz Distribution and Fort Phantom.

Diego assigned the creative writing to Claude in T3 using its installed avoid-ai-writing skill. Codex owns implementation, integration and QA. Keep drafting and editorial passes with Claude. For a change, provide the cue IDs, gameplay facts, timing, character limit and reveal rules. Have Claude apply the skill to its own draft before handing it back. Read the revision in context with the triggering code. Never add credential files, local session output, reference originals or provider skill files to the repository.

- Script.txt contains the current campaign, background exchanges, radio calls, terminal copy, discoveries and conditional endings.
- Factions.txt contains eight entries for each of the seven leaders. IDs are in Strength, Perception, Endurance, Charisma, Intelligence, Agility and Luck order.
- cues.json sets maximum text lengths, engine-provided prefixes or suffixes and visibility. Default visibility is server-only. Each physical line has a unique case-sensitive ID followed by one space and its text.
- Run `node scripts/manuscript.cjs` and `node tests/manuscript.cjs`. The generator splits source into DialogueText on the server and DisplayText in Shared. The build checks both. Commit both generated modules with the sources. Never edit generated text in Studio.
- All six found pages stay server-side until discovery. Only the orders can disclose the reason for the raid, following a cleared day 50 and an explicit search. The ending uses only encountered consequences.

For a shipment use `./scripts/release.ps1`. Test every new response in the wrist interface and keep the sensor data and save tests in sync with the script.

## Strawn watch

[WatchLines](../cab/WatchLines.luau) contains 28 local captions drafted with Claude Sonnet via CLI. The writing skill was unavailable for this pass. Keep faction order aligned with Pacts. Each pair is guard first and dispatcher second, four seconds per line, up to 64 characters each. The client shows at most one ordinary exchange per faction per session and one reaction per faction per overrun. The server clears the loss cue on restore or a new defense. No recorded audio is bundled.
