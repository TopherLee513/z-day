# Campaign Opening: The Way Home

## Purpose

Open the Barcelona-inspired Ash Market campaign with a short, comic-book-like sequence. Follow Mara running back to C3, reveal the people holding the home block together, and end on the city the player will have to survive. The scene should make the settlement feel lived in before the player sees its meters and menus.

The intro is a story presentation. It does not advance simulation time, consume supplies, injure anyone, or prescribe a permanent job assignment. The first **Start patrol** plays it before the campaign begins. **Story recap** replays it from the title screen without changing the world. Loading a save skips it. When the first showing ends, the normal campaign begins at C3 and the player can select any survivor.

## The lead

**Mara** is the point-of-view character for the opening, not a chosen-one or permanent protagonist. She is a local bicycle courier who learned the neighborhood by crossing it every day: service alleys, apartment courtyards, stairwells, and the quiet streets behind the shops. When the outbreak made the main roads dangerous, that knowledge helped her get people back to C3.

Give her a recognizable silhouette: a weathered courier jacket with a faded orange panel, dark curls tied back, a compact delivery bag, and a scraped knee. She is tired and frightened, but observant. She survives by noticing a route and taking it, not by defeating a crowd of infected alone. Her design should fit the grounded, low-poly world and remain distinguishable at normal gameplay zoom.

## The opening page

Target length: **35–45 seconds**, with tap-to-advance, keyboard advance, and a visible **Skip** button. The game pans and zooms over eight panels of one portrait page, in story order. Dialogue is lettered in the speech balloons and each location is printed in its panel caption; the UI shows only a small progress marker and controls. It does not repeat the dialogue as subtitles. The world stays still, and the simulation clock starts on the first playable frame.

| Panel | Picture and camera | Caption, dialogue, and sound |
|---|---|---|
| **1. Barcelona** | Blue-hour view over the city grid and Sagrada Família skyline. | Location caption: **BARCELONA**. |
| **2. L'Eixample** | Mara runs through a narrow street, glancing behind her. | Mara: **“One more block.”** |
| **3. Carrer de Provença** | Mara spots infected through a shop window and turns toward an alley. | Mara: **“Not that way.”** |
| **4. C3 gate** | An infected presses the barricade as Mara arrives. Eli and Vic hold it while Mara helps brace it from outside. This beat happens before she enters. | Vic: **“At the gate!”** Eli: **“Hold it!”** Mara: **“On three.”** |
| **5. C3 / Ash Market** | The gate opens and Mara slips inside the refuge. | Location caption only. |
| **6. C3 courtyard** | A warm courtyard reveals the garden, water, cookfire, and the crew working in safety. | Location caption only. |
| **7. The crew** | The survivors tend wounds, brace timber, and make a meal together as they welcome Mara. | Eli: **“Mara!”** Mara: **“The avenue's gone.”** Jo: **“Sit down.”** Cal: **“It's hot.”** |
| **8. Barcelona / dawn** | Pull out over the courtyard to the city skyline and distant fires. | Location caption only. |

## Concept artwork

These images establish the visual direction. The page's dialogue and locations are lettered directly into its speech balloons and caption boxes; the intro does not overlay duplicate dialogue. Treat fine details and character continuity as concept art to review against the in-game cast before shipping.

- Story page: [INTRO_PAGE_0.png](z-project/story/INTRO_PAGE_0.png), 1024 × 1536 portrait, the same resolution as the cover. The gate defense now precedes Mara's entry and the crew welcome.
- Cover: [Z_DAY_COMIC_COVER.png](z-project/story/Z_DAY_COMIC_COVER.png), 1024 × 1536 portrait.

![Z-Day: Ash Market comic cover](z-project/story/Z_DAY_COMIC_COVER.png)

![Eight-panel campaign opening page](z-project/story/INTRO_PAGE_0.png)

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
- Letter dialogue directly in the speech balloons and keep it readable with sound muted. Provide skip and replay controls that work with touch, keyboard, and controller.

## Production checklist

- [ ] Finalize the opening illustration style and Mara's model reference.
- [x] Draw the eight panels, including a wide establishing image that can bridge into the playable camera.
- [ ] Create consistent poses and outfit sheets for Mara, Eli, Jo, Vic, Nina, and Cal.
- [x] Add full-screen camera interpolation, panel timing, skip, and replay without duplicate subtitles.
- [ ] Mix a short gate-impact cue and music transition without replacing or interrupting the existing menu/gameplay tracks.
- [ ] Verify the sequence at phone safe areas and desktop aspect ratios; verify skip and replay on touch, keyboard, and controller.
- [ ] Confirm watched, skipped, and replayed intros all start from the same saved-world state and simulation tick.
