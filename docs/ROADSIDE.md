# Dead Letter Exchange

Follow the north shoulder of the road east from I-20 Loop toward Perdido. At X 2752, Z 1242 the stranded mail van faces the shop. Find the key in the crate beside the van. Anyone on the team can open the mailbox for six shared scrap. The sign tracks the current objective. The cache resets after 75 seconds. Key and cooldown are session-only. Collected scrap uses the existing camp save.

The server prepares tile (21, 9) once and skips random scatter there. All 22 props come from the sanitized salvage kit and use the terrain placement helper. The shared server prompt checks distance, enabled state and health. A second guard in the stop controls which objective may pay out.

Run `lune run tests/roadside` for model footprints, road and rail separation, two reward cycles and duplicate trigger checks. In Studio verify the sign is visible from the road, test different teammates completing each step and confirm that simultaneous prompts pay once.

## Western road stops

Follow the road from Strawn toward San Saba. Look for the crooked West Mail sign beside a stranded van at (-1994, -854). The sorting gears are in the road-facing crate. Farther northwest, Bitter Well at (-4170, -3256) has two rusted tanks connected by a high overflow pipe. Check the filter crate between the pump and the tanks.

Each crate pays four shared scrap and takes 90 seconds to reset independently. Both pins use the existing county roads. Neither changes the save region order. Run `lune run tests/west-mail` to check the footprints and reward targets, then `lune run tests/route` for both travel directions. Live driver visibility and prompt access still need review.
