# Campaign Opening: The Way Home

## Purpose

Open the Barcelona-inspired Ash Market campaign with a short, comic-book-like sequence. Follow Mara running back to C3, reveal the people holding the home block together, and end on the city the player will have to survive. The scene should make the settlement feel lived in before the player sees its meters and menus.

The intro is a story presentation. It does not advance simulation time, consume supplies, injure anyone, or prescribe a permanent job assignment. The first **Start patrol** plays it before the campaign begins. **Story recap** replays it from the title screen without changing the world. Loading a save skips it. When the first showing ends, the normal campaign begins at C3 and the player can select any survivor.

## The lead

**Mara** is the point-of-view character for the opening, not a chosen-one or permanent protagonist. She is a local bicycle courier who learned the neighborhood by crossing it every day: service alleys, apartment courtyards, stairwells, and the quiet streets behind the shops. When the outbreak made the main roads dangerous, that knowledge helped her get people back to C3.

Give her a recognizable silhouette: a weathered courier jacket with a faded orange panel, dark curls tied back, a compact delivery bag, and a scraped knee. She is tired and frightened, but observant. She survives by noticing a route and taking it, not by defeating a crowd of infected alone. Her design should fit the grounded, low-poly world and remain distinguishable at normal gameplay zoom.

## The opening page

Target length: **35–45 seconds**, with tap-to-advance, keyboard advance, and a visible **Skip** button. The game pans and zooms over the seven panels of one portrait page, in story order. Captions and dialogue are subtitled in a high-contrast lower band; the header names the location and panel. The world stays still, and the simulation clock starts on the first playable frame.

| Panel | Picture and camera | Caption, dialogue, and sound |
|---|---|---|
| **1. The grid** | A high view over the Barcelona-inspired blocks at blue hour. Apartment windows are dark. A traffic light blinks over an empty intersection; smoke hangs low beyond the rooftops. Slowly descend toward street level. | Caption: **“When the lights went out, the city didn't go quiet. It stopped pretending everything was fine.”** Sound: distant siren, wind, then the soft rattle of a loose sign. |
| **2. The run** | Find Mara moving fast through a narrow side street, one hand holding her bag closed. She glances over her shoulder. Behind her, infected drift out from a bus stop and turn at a sudden crash offscreen. Track beside her like a long horizontal comic panel. | Mara, under her breath: **“Come on. Just one more block.”** Sound: shoes on pavement, strained breathing, a short distant impact. |
| **3. A bad crossing** | Mara reaches a cross street. An infected shape passes behind frosted glass at the corner shop. She waits, watches its shadow cross the wall, then slips through a delivery passage instead of fighting. Push in on her hand finding the gate latch. | Caption: **“The streets she knew were still there. The safe ones weren't.”** Sound: metal latch, held breath, footsteps fading behind her. |
| **4. C3** | The passage opens into the home courtyard. The camera reveals C3 as a modest residential block being turned into a refuge: a half-built gate, a cookfire under a vent, water containers, and a small garden that needs tending. Warm light against the cool street. | Eli, at the barricade: **“Mara!”** Mara: **“The avenue's gone. We need another way out.”** Sound: hammering stops; a pot simmers. |
| **5. The people inside** | Pan across the crew in linked comic panels: Jo bandages a forearm beside a lamp; Eli tests a timber brace; Nina sorts a small pile of food; Cal stirs a thin meal; Vic watches the street from a stair landing. Let each face and action read clearly before moving on. These are snapshots of capable people, not fixed job assignments. | Jo: **“Sit down before you fall down.”** Cal, looking into the pot: **“It's not much. It's hot.”** Sound: cloth tearing, a tool scrape, a quiet spoon against a pot. |
| **6. The gate** | A noise from the street. Everyone looks toward the same entrance. A hand presses against the far side of the gate; the brace shifts but holds. Eli and Mara shoulder it back into place while Vic calls down from the landing. No heroic gunfire: the crew uses leverage, tools, and each other. | Vic: **“Something's at the gate!”** Eli: **“Then help me finish it!”** Mara: **“On three.”** Sound: one heavy impact, timber creak, then the group pushing together. |
| **7. The city ahead** | The gate settles. The camera rises above the courtyard, past roof gardens and chimneys, to reveal several blocks: dark homes, lit shops, distant infected, and other small fires that might belong to survivors. Slowly pull back until the view matches the playable world camera. Fade in the HUD only after the image settles. | Caption: **“No one could make the city safe tonight. They could make this block safer.”** Title: **“Z-DAY — ASH MARKET”** Prompt: **“The gate will need work by morning. Choose who goes out.”** Sound: the score rises, then hands off smoothly to the gameplay track. |

## Concept artwork

These images establish the visual direction. The page keeps its caption boxes and speech balloons clear; the opening overlays the final dialogue as subtitles so it stays legible at phone scale. Treat fine details and character continuity as concept art to review against the in-game cast before shipping.

- Story page: [INTRO_PAGE_0.png](z-project/story/INTRO_PAGE_0.png), 1024 × 1536 portrait, the same resolution as the cover.
- Cover: [Z_DAY_COMIC_COVER.png](z-project/story/Z_DAY_COMIC_COVER.png), 1024 × 1536 portrait.

![Z-Day: Ash Market comic cover](z-project/story/Z_DAY_COMIC_COVER.png)

![Seven-panel campaign opening page](z-project/story/INTRO_PAGE_0.png)

## Hand-off to play

Start the campaign at C3 with the six-person crew in or around their home block, consistent with the current scenario setup. The intro does not force Mara as the selected or controlled character. Show all six survivor portraits immediately; tapping another portrait or survivor switches selection to that person.

Use one brief, dismissible prompt: **“Tap a survivor to inspect them. Tap the street to give selected survivors a destination.”** A second prompt can point to **Home Block** and **Road Crew** later, after the player has looked around. Avoid covering the city view with a dialogue wall.

The intro should be replayable from **New World** or **Story Recap**, but never replay automatically over a loaded save. A player who skips it should land at the exact same initial simulation state as someone who watched it.

## Future story pages

Keep the intro as a fixed prologue, then let later comic pages respond to campaign events instead of pausing the simulation at arbitrary times. Candidate beats include the first rescue, first successful supply run, first siege at the home gate, first harvest, first territory expansion, and first diplomatic meeting. Each page should use the actual survivors and faction state involved; the player's choices and simulation outcome remain authoritative.

Present later pages as short, skippable event cards or an optional **Story Recap** panel. Queue them during combat or another modal interaction and show them when the player is safe, rather than taking control away at a dangerous moment. A future page definition can list its trigger, repeat rule, cast requirements, panels, captions, and optional player choice so new story beats do not need to alter core simulation rules.

## Art and motion notes

- Make the panel sequence read on a landscape phone first: large silhouettes, short captions, generous safe margins, and no essential detail in the screen corners.
- Use warm amber only for the home courtyard. Keep street panels in blue-gray and infected silhouettes muted until they move; the contrast makes C3 feel like a place people are actively protecting.
- Keep character clothing, hair, skin tone, and carried tools consistent from panel to panel and with their in-game models. Draw the starting crew as individuals rather than six identical survivors.
- Use comic gutters, inked shadows, and a small amount of paper grain as framing. Keep the game world itself readable and avoid a heavy filter over gameplay.
- Favor slow camera drifts and short holds. Reserve the only abrupt camera move for the impact at the gate. No flashing lights or rapid cuts.
- Dialogue is subtitled. Keep the sequence understandable with sound muted, and provide skip and replay controls that work with touch, keyboard, and controller.

## Production checklist

- [ ] Finalize the opening illustration style and Mara's model reference.
- [ ] Draw the seven panels, including a wide establishing image that can bridge into the playable camera.
- [ ] Create consistent poses and outfit sheets for Mara, Eli, Jo, Vic, Nina, and Cal.
- [x] Add camera interpolation, panel timing, captions, subtitles, skip, and replay.
- [ ] Mix a short gate-impact cue and music transition without replacing or interrupting the existing menu/gameplay tracks.
- [ ] Verify the sequence at phone safe areas and desktop aspect ratios; verify skip and replay on touch, keyboard, and controller.
- [ ] Confirm watched, skipped, and replayed intros all start from the same saved-world state and simulation tick.
