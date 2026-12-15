# Dead Letter Exchange

Follow the north shoulder of the road east from I-20 Loop toward Perdido. At X 2752, Z 1242 the stranded mail van faces the shop. Find the key in the crate beside the van. Anyone on the team can open the mailbox for six shared scrap. The sign tracks the current objective. The cache resets after 75 seconds. Key and cooldown are session-only. Collected scrap uses the existing camp save.

The server prepares tile (21, 9) once and skips random scatter there. All 22 props come from the sanitized salvage kit and use the terrain placement helper. The shared server prompt checks distance, enabled state and health. A second guard in the stop controls which objective may pay out.

Run `lune run tests/roadside` for model footprints, road and rail separation, two reward cycles and duplicate trigger checks. In Studio verify the sign is visible from the road, test different teammates completing each step and confirm that simultaneous prompts pay once.
