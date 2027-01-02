# Changelog

All notable changes to **Plumbob Engine** are documented in this file.

## [0.13.8] - 2027-01-02

- Restored the classic UI font. Thai letters and marks still use the bundled Thai font.
- **Import Family** finds households in the installed game’s `UserData/Import` folder, preserves the original, and offers the same export once per profile.
- Sims who overlap on screen cast separate shadows in sunlight and around lamps.
- Career pack changes respect pack load order. The plugin API supports sessions and pack-managed neighborhoods, and managed profile writes now wait for game saves.

To update, replace only the app or the unzipped game folder. Keep the data folder listed under **Where your saves are**.

## [0.13.7] - 2027-01-02

- **Import Family** finds households in the game installation’s `UserData/Import` folder even with an existing save profile. The original file stays in place and the same export is offered once per profile.
- Sims who overlap on screen cast separate shadows. The space between them stays lit in sunlight and around lamps.
- Packs can change career pay and promotion requirements. When two packs change the same value, the later-loaded pack takes priority.
- The plugin API supports sessions and pack-managed neighborhoods. Pack-managed profile updates now wait for game saves to finish before writing.

To update, replace only the app or the unzipped game folder. Keep the data folder listed under **Where your saves are**.

## [0.13.6] - 2027-01-02

- Walk-by Sims can stop to finish a greeting before leaving.
- When the last resident moves out after getting married, their old home becomes available for another family.
- Toddlers can no longer join chess. Studio Town producers face the mixing console when seated.
- Grass stays outside indoor rooms, including in cutaway view.
- Interests opens while Fame is active. Play Options shows working season-length controls when the installed Seasons expansion runs the calendar.
- The expanded Downtown map loads when switching neighborhoods and preserves existing saved lots. It no longer needs to build The Velvet Palm to open the map.
- Thai UI text has improved spacing and vowel placement, more translated labels, and a Needs heading inside the live panel.

To update, replace only the app or the unzipped game folder. Keep the data folder listed under **Where your saves are**.

## [0.13.5] - 2027-01-01

### Police and burglars

- Fixed a chase that could leave the burglar waiting for an arrest while the officer kept trying to get closer. The arrest can now finish even if you saved during the chase.

To update, replace only the app or the unzipped game folder. Keep the data folder listed under **Where your saves are**.

## [0.13.4] - 2027-01-01

### Performance

- Fixed a slowdown that could freeze the game for several seconds while the camera stayed still, even in a house with just a few Sims.
- Busy lots like The Velvet Palm take less time to redraw when many Sims and objects move at once. Lighting and shadow settings stay the same.

To update, replace only the app or the unzipped game folder. Keep the data folder listed under **Where your saves are**.

## [0.13.3] - 2027-01-01

### Build and Buy

- Use the Recolor tool on doors and windows. Click a material to change it, or hold Shift and click to recolor the whole object. Undo works for both.
- Leveling a hillside now lets you lay flooring on the cleared ground. Land outside the buildable area stays off limits.

### Clothes and families

- Browse clothes in a grid when changing outfits at home, shopping Downtown or picking seasonal outfits. Search, preview a look and share favorites with Create a Sim.
- With Generations enabled, the age display now updates when you switch Sims while paused.

### Fixes

- Thai dialogue wraps at word boundaries without showing underscores.
- Fixed a startup error when a pack inside the game folder was scanned twice.
- Sims spend less time looking up winter outfits and finding routes through rooms.
- On Windows, the log now includes more detail when Direct3D 12 fails to display a frame.

## [0.13.2] - 2027-01-01

### Lighting and performance

- Panning across a busy nightclub is smoother, especially with lots of lamps and Sims on the dance floor.
- Soft shadows take less work to draw. You can adjust them in **Graphics Options → Light Detail** or leave the setting on **Auto**.
- Moving Sims update their shadows faster, even when several lights shine on them at once.

To update, replace only the app or the unzipped game folder. Keep the data folder listed under **Where your saves are**.

## [0.13.1] - 2027-01-01

### Nightclubs

- Take friends Downtown to **The Velvet Palm**. Dance together, enter a dance contest or pose for a picture. Keep an eye out for celebrities.
- Pick a theme for your own nightclub or let the music change each night. Look for **Lot Type** in Buy or Build Mode on a community lot.
- Downtown extends west with two vacant lots. Existing lots stay where they are. Neighborhoods that already use the new addresses or have a custom Downtown map keep their layout.

### Generations

- Choose **Teen** in Create a Sim or turn on Aging to watch children grow into teens. High school runs from 8 AM to 3 PM. Pick an elective, take a paper route or ask for a later curfew. Graduate with an A- or better to earn a §500 scholarship.
- In the last two days of high school, click your teen to accept a prom invitation. Ask a classmate to go together, practice a speech in the mirror or try on formalwear at a dresser.
- Leave between 6:30 and 8 PM to join the dance in the school gym. Meet DJ Detention, vote for prom royalty and cheer the winner on stage. Winners bring their crown home.

### Create a Sim

- Open **Heads** and choose **Hairstyles** to try a different cut while keeping the same face. The picker works with Generations turned off.

### Other changes

- Buy Mode reuses catalog pictures and looks up item details faster.
- Fixed the placement grid under 3D grass, the Old Town calendar with Seasons, custom food overrides and repeated pathfinding on vacation.
- Windows updates can replace and restore language files.
- Discord can show Plumbob Engine while you play. Sharing details about your game is optional.

## [0.12.6] - 2027-01-01

### Buy Mode

- With **CC Folder Browser** on, your custom content now stays in its usual Buy Mode categories and also appears under **Folders**.
- The **Folders** tab now has a scrolling folder list with item counts and readable names, and opens on all your custom content.

### Fixes

- Build Mode previews no longer disappear under the grass. The outline, the ghost of what you are placing and the floor brush now show on top of the lawn.

## [0.12.5] - 2026-12-31

### Fixes

- **Dogs no longer pee over and over.** Stray and family dogs could mistake an object they can’t reach for a favorite spot, so they kept trying without ever finishing. Homes you have already saved are fixed when you open them.

## [0.12.4] - 2026-12-31

### Fixes

- Enhanced Lighting no longer switches itself off when you move the view across a lot where several Sims are moving at once.

## [0.12.3] - 2026-12-31

### Performance

- **Playing is lighter on your graphics card.** The parts of the house where nothing moves are kept between frames instead of being drawn again, with or without Enhanced Lighting. Older Macs should benefit most.
- **Enhanced Lighting is lighter and smoother.** Light and shadows take less work to draw on every computer, and jagged shadow edges are now soft. If the game still runs slowly up close, light detail can drop one step further until it recovers. The house and Sims stay sharp.
- **Choose your own light detail.** Graphics options have a new Light Detail page, from 1 (Sharpest) to 6 (Softest). Auto suits most computers.
- Logs now show how long the graphics card spends on each part of the picture, so sending us your log is enough to find out what slows your game down.

### Fixes

- Wall tops, windows and room corners no longer flicker with bright lines while you zoom with Enhanced Lighting on.

## [0.12.2] - 2026-12-31

### Fixes

- **The paper girl goes home.** If something blocked the spot where she drops the paper, she could stay on the lot for good. She now leaves as usual.
- **No more upside-down face on the phone.** Friends without a saved portrait, such as some Sims you meet Downtown, now show their own face when you call or invite them.
- Star awards stay visible while a Sim carries them home, and the award message shows the whole trophy.
- Long item descriptions in the inventory wrap into a tidy box instead of running across the screen.
- On Windows, the updater keeps trying when a file is briefly in use. If an update still can't be installed, the game reopens on your current version and tells you why.

## [0.12.1] - 2026-12-31

### Performance

- **Enhanced Lighting runs faster.** Shadows from the house and its furniture are kept between frames, and only moving Sims are redrawn. Large lots, houses with many lamps and older Macs should benefit most.
- Zooming and switching lamps cause less stutter with Enhanced Lighting on.
- Carrying, placing and moving furniture relights only the area around it.

### Fixes

- Fixed the Mac download being reported as damaged by macOS. You still need to choose **Open Anyway** the first time you open it.

## [0.12.0] - 2026-12-31

### Living

- **Leftovers.** Put a group meal in the fridge before it spoils and heat up a plate later. Click the platter and choose **Put Away Leftovers**, or click the fridge and choose **Get Leftovers**.
- **Weddings.** Couples can get engaged first and marry when they are ready. Place the **Something Borrowed Wedding Arch**, face the chairs toward it, greet your guests and choose **Host Ceremony**.
- **Swimmable beaches.** Sims can wade in from the sand and swim offshore.
- **Walk to work or school.** A Sim who misses the carpool or school bus can still go on foot. Click the Sim and choose **Walk to Work** or **Walk to School**.
- **Drag the action queue.** Drag a waiting task to a new spot in the queue.
- **Longer days.** Set **Day Length** to 1.5×, 2×, 3× or 4× under **Options → Play → Household**. The clock slows down while your Sims move at their usual pace. **Needs Decay** can now go down to 0%.

### Building

- **Raise and lower wall decor.** Move the pointer up or down the wall while holding a picture, lamp or other wall decoration, then click to place it.
- Roof previews now match the roof you place. Roofs fit around upstairs rooms without poking through the walls.
- Raising and lowering terrain is faster, and shadows keep up as you drag.
- Leaving **Roof view** takes you back to the floor you were on.

### Fixes

- **Buy mode sorts by the right categories away from home.** Community lots, Downtown, Vacation Island, Studio Town and Magic Town now show their own buttons, such as Food, Shops, Outdoors and Street, as in the original game.
- When a baby arrives, the butler tends the crib from the correct side, and family visits to the baby no longer fill the action queue.
- Sims find a seat facing the TV before they settle for standing.
- Fixed Sims getting stuck in stairwells and in the Studio Town recording booth.
- Sims skip broken sinks when they wash dishes.
- Upstairs walls stay in line when a raised building stands close to another house.
- Swimmers no longer show through the edge of the pool.
- Pajamas no longer poke through the covers while Sims sleep.
- Every candle in a room gives off light, even with many lamps nearby.
- Fixed wall lamps, pictures and other wall decorations hanging too low on the outside of a house with a foundation.
- Fixed roads stopping short beyond corner lots.
- Pressing **Esc** in the Newbie house ends the tutorial, as its first message promises.
- Fixed a “Simulation Error” that could end a session on large, heavily furnished lots when the walls were cut away.

## [0.11.2] - 2026-12-30

### Create a Sim

- Open **Heads** or **Wardrobe** beside the Sim to browse a page of previews at a time. Try on a look, search by name or star your favorites to find them again later.
- Choose **Cancel** to keep your original look. Your starred favorites stay saved.

### Building and custom content

- Pick up a piece of furniture in Buy Mode and switch floors to place it upstairs or downstairs.
- Fixed wallpaper changing color when different wall patterns shared the same artwork number.
- Installed game archives with duplicate filenames now load the first matching file. Custom packs still flag duplicates.
- **Open Mods Folder** now handles paths with spaces and shows an error if the folder can’t be opened.

## [0.11.1] - 2026-12-29

### Family Recipes

- **Family Recipes is on by default.** Click the fridge to cook a plate for §10 or serve six portions for §20. Start with Garden Chili and unlock another dish at each Cooking level, up to Caramel Apple Tart at level 10.
- Serve dishes one at a time to fill a table. Click a serving dish and choose **Call Family to Dinner** to bring everyone over for food and conversation.
- Use the stove for hot meals, the brick oven for roast turkey and either the brick oven or the toaster oven for baked desserts. Each dish has its own preparation, serving art and queue icon.
- You can switch Family Recipes off under **Mods & Custom Content** on the neighborhood map.

### Generations

- With Generations enabled, choose **Try for Baby** on a partner or double bed. Watch for pacifiers over the pillows and listen for a baby's coo. Expecting Sims can take paid leave, share a kick with a partner and have twins.
- Pregnancy continues across saves. Babies keep both parents in the family tree as they grow up.
- Updated the wood, fabric, paint and metal on all eight nursery objects and the stone, cloth and gold on the Paradise Door.

### Performance and fixes

- Reduced repeated work when drawing shadows and uploading lighting maps. Improved contact shading, light through windows and snow cover around buildings.
- Fixed gaps at roof seams and upper-floor corners, and reduced shimmer on grass and sprites as the camera moves.
- Kept the lot visible while the neighborhood loads. Fixed playback of sounds with separate introductions and loops and improved support for installed character and bitmap files.

## [0.10.3] - 2026-12-29

### Lighting and weather

- With Enhanced Lighting on, grass sways in the wind and changes with the seasons. Set Terrain Detail to Medium or High to see individual blades at every zoom level in Live Mode. You can turn off **3D Grass** under **Options → Graphics → Enhanced Graphics**.
- At night, headlights sweep across the road and lawn as vehicles arrive and leave. Brake lights brighten as they slow down. With Dynamic Shadows on, Sims and objects in the beams cast shadows.
- Rain splashes on the pavement and leaves small ripples. Snow covers the grass in winter.
- Smoothed the shading on Sims’ arms and legs and fixed shadows around furniture and walls when zooming out or switching lighting back on.
- Reduced repeated drawing while paused and when placing objects. Wider views of the neighborhood load ahead of time as you zoom out.

### Around the house

- Plant flowers and shrubs under windows. Shift-drag to draw a rectangular room, including on a foundation.
- Fixed flooring showing through porch edges, gaps at cutaway corners and uneven shading where fences meet foundations.
- Cutaway walls stay put while you choose an interaction. The face in the menu follows the pointer more smoothly and turns back when you move to the center.
- Recoloring a grand piano changes the lid and bench while leaving the keys and pedals alone.

### Households and troubleshooting

- Moving a family into an empty house now finishes before the Help System prompt appears.
- Fixed Seasons intercepting age cheats intended for Generations.
- Plumbob Engine can find building files and interface text in more installation layouts. If walls or floors are missing, the game tells you which files to check.
- Clearer messages explain problems with opening lots, moving in and saving. Use **Open Logs** on an error message or press **Ctrl+Shift+L** (**Command+Shift+L** on Mac) to find the latest log.

## [0.10.2] - 2026-12-28

### Building

- Build swimming pools on level foundations. Point or drag to preview the water, deck and price before you buy. Ladders and diving boards need a level approach.
- Add steps between foundations of different heights. You can change the steps or remove them without tearing up the porch.
- Drag to draw a straight fence. You can undo the whole run at once.
- Opening a beach lot restores missing shoreline water in older saves.
- Fixed thin gaps between parts of objects that span several tiles.

### Life on the lot

- Choose **Join Conversation** to join two Sims who are talking, or **Invite to Join** to bring someone else into the conversation.
- Speech bubbles, thought bubbles and friendship symbols look sharper with Sharp Text on.
- With Generations enabled, select a Sim at home and enter `age toddler`, `age child`, `age adult` or `age elder` in the cheat console. This works while paused and with Aging off.

### Windows

- The updater checks for required graphics files before installing an update and restores the previous files if the installation fails.

## [0.10.1] - 2026-12-28

### Households and custom content

- If the carpool or school bus arrives while the Save House prompt is open, the notices now appear when you close the prompt and play resumes afterward.
- NPCs show their names in your language on the lot, in menus and in the relationships panel.
- Households can load even when the installation is missing the Superstar fame file. The game uses the default promotion requirements.
- Fixed a loading error with custom objects that use newer object definitions, including downloads that mix old and new formats.
- In Buy Mode, **F** opens the custom content browser when it’s enabled. Otherwise it still opens Floor Patterns.

### Building and scenery

- Returning to Live Mode clears Undo and Redo so an old edit can’t change the house or its budget later. Switching tools keeps your edits available.
- Aligned the Build Mode toolbar and catalog with Buy Mode.
- Neighboring houses sit clear of roads and sidewalks. Trees in the surrounding woods no longer grow through neighboring houses in autumn.
- Fixed indoor shadows changing as you lay or remove flooring in a room.
- Reduced the graphics work needed to draw grass, including with Seasons enabled.

## [0.10.0] - 2026-12-28

### A new look for the house

- Pick a finish in the Buy Mode catalog before you place an item. Point at a swatch to see how it looks.
- Use **Recolour** to change furniture you already own. Choose from 224 colors and point at the part you want to paint. Give a bed a new quilt while keeping the wood frame, or hold Shift to paint the whole piece. The eraser brings back the original finish.
- Undo and redo purchases, sales and color changes in Buy Mode. Use the curved arrows or press Ctrl+Z and Ctrl+Shift+Z. On Mac, use Command.
- Cover the tops of foundation steps with flooring or wallpaper and choose a different finish for the risers.

### Toddlers in Generations

- Choose **Toddler** in Create a Sim or watch a baby leave the bassinet as a toddler. Generations is optional. Turn on Aging to let toddlers grow into schoolchildren.
- Pick up a toddler, read together, play peekaboo or teach them their first words. Toddlers crawl until they learn to walk. Three good trips behind the Red Express Push Wagon also do the trick.
- Furnish the nursery with a crib, high chair, bath, potty chair, shape sorter, push wagon, block wagon and baby gym. Toddlers remember what they’ve learned when you save.
- Watch their thought bubbles for clues. With Free Will on, grown-ups can help with meals and diaper changes. If a toddler goes hungry for half a day, Social Services sends a warning. After a full day, a social worker takes them away.

### Around the neighborhood

- Cats and dogs can find their food and get to a freshly filled bowl. Canceling play at a pet pen frees both the Sim and the pet.
- Pets no longer count as pupils when the school bus checks who needs a ride. Turn on **Weekend Holidays** for two days off school and work every week.
- Adjust Seasons, Weather, Seasonal Festivals and Autumn Leaves separately. Turning on Enhanced Lighting also switches on the lighting it needs.
- Fixed window cutouts and sills, grass showing through paved edges, and fallen leaves appearing on walls.
- Televisions and stereos resume where they belong when you reopen a house. The buzz of flies fades as you move away.
- Free Will remembers changes made before you open a house. Fixed missing lot boundaries on older community lots.

- Fixed vacationing Sims walking in from outside the lot when the shuttle dropped them near a pedestrian entrance.
- Fixed the bus loading screen staying up after the household arrived in Old Town.
- Editing a community lot from the neighborhood map now lets you save and asks whether to save before leaving.

## [0.9.26] - 2026-12-26

### Lighting and weather

- Sunbeams carry drifting dust through windows. A light mist settles over the garden on damp mornings, and trees and shrubs sway in the wind.
- Indoor lamps cast a warm glow along window edges and sills. Fixed light leaking across outside walls and the hard lines it left on the lawn.
- Rain catches nearby light and falls in front of walls or disappears behind them. Drops keep falling at the same speed during fast-forward. Ripples are softer, and wet paving reflects windows without making grass look like a mirror.
- Fixed double outlines on moving leaves and highlights on snow-covered objects. Snow and shadows now meet more closely at the feet of Sims and around furniture.
- Turn off **Atmospheric Effects** under **Options → Graphics → Enhanced Graphics** to hide sunbeams, mist and reflections while keeping the other lighting settings.
- Large decorations that span several tiles emit one light. Fixed seams between connected puddles.

### Seasons and clothing

- Raincoats and other outfits from the fan-made Seasons expansion show their patterns again. Installed skins with creator credits now load correctly.
- Snow and fallen leaves stay in older houses after saving and reloading.
- Use Join to invite a Sim to an available group activity. The same invitation can no longer be queued twice.

### Lots and households

- Neighboring vacation lots blend into the surrounding sand, grass and snow. Fixed stray shadows on neighboring houses.
- **Call Bus to Old Town** takes the household to shops and occupied homes. Families living in Old Town can also call the bus and visit neighbors.
- The maid can clean a dirty litter box without an error.
- You can remove a pool even when Sims are elsewhere in the yard. Drag with Ctrl held down to preview the removal. Swimmers still need to get out first.
- Create a Sim plays music from your installation and gives tall hair and wide outfits more room in the preview.
- Fixed a missing texture that could leave a neighboring house invisible. High-detail houses do less work on the main thread, and zooming out reuses the surrounding terrain.
- Indoor lighting now shows more detail on Sims’ faces and clothing, especially near lamps at night.
- Legacy Collection houses in Saved Games now refresh when you load the neighborhood. Plumbob Engine leaves occupied lots and your local edits alone.

## [0.9.25] - 2026-12-26

### Generations

- When an elder dies of old age, the Grim Reaper opens a new gate flanked by two stone Reapers.

### Live, Buy and Build

- Point at a Sim or object to see whether your Sim can interact with it. The whole object lights up and stays lit while its menu is open. In Buy mode, the hand highlights objects you can pick up.
- Point at a search result to see its picture, price, description, ratings and pack.
- Objects you can’t place turn red. Large objects stay level over uneven ground.
- Wide windows stay open across all their panels when you rotate the camera.
- Corner counters fit together again when an older save resets them.

### Lighting and weather

- Dining tables cast one continuous shadow across their tiles.
- Autumn leaves fall under trees from both Buy and Build mode. Rugs no longer count as plants.
- Sims who grow up in winter get a coat that fits.

- **Enhanced Graphics is on by default again.** Enhanced Lighting, Dynamic Shadows, Ambient Occlusion and the Day / Night Cycle all start on. Any effect you have switched off stays off. To change them, open **Options → Graphics → Enhanced Graphics**.
- **Ambient Occlusion** has been rebuilt. Soft shading now gathers where surfaces meet: between pillows, under countertops, on stair treads and around the base of furniture. The dark smudges on countertops and stairs are gone.
- **Lightning lights the lot.** With Enhanced Lighting and Dynamic Shadows on, each strike throws shadows from trees, furniture, Sims and the house, from a different direction every time.
- **Snow settles on more things.** Gravestones, fences, chair backs, posts and hedges now collect snow to match the ground around them.
- With **Enhanced Lighting** on, neighboring houses now get dark at night and cast shadows like your own.
- In the evening the neighbors turn their lights on. The rooms go dark one by one until around midnight, and empty houses stay dark.
- Shading around objects is smoother, and shadows now move with the sun without the small hitch every game minute.
- Lamps and fires now warm the whole room a little at night, not just the floor beside them.
- Fixed a pale rim and a jagged edge where objects stand in snow.
- Snow now covers sidewalks and lawns evenly. Sidewalks no longer show as a paler strip, and the stripe beside snowy roads is gone.
- Fixed faint diamond-shaped marks left behind on walls and furniture as the selected Sim walked past.

## [0.9.24] - 2026-12-25

### Generations

Generations is a new add-on pack. Turn it on in **Mods & Custom Content** on the map.

- Make elders in Create a Sim, with older faces and outfits for every skin tone.
- Elders walk slower, lean a little, get up from a chair with effort, nod off when they are tired and have voices of their own.
- Elders have new things to do with the family: Bear Hug, Tall Tale, Juggling, Family Dance, Measure Height, Fix Collar, Ask About Day and Give Allowance. Couples can Serenade, Slow Dance, Reminisce and Renew Vows.
- See three generations in the family tree. Click the hourglass beside your Sim's portrait.
- Aging is off until you turn it on. Choose Short, Normal or Long under **Aging** in **Options → Play**, and Sims in the family you play grow older each day.
- With Aging on, children grow up and adults become elders. Blow out the candles of a birthday cake to celebrate on the day.
- A message with the Sim's portrait tells you when a child grows up, when an adult becomes an elder and when an elder dies of old age.
- Working Sims retire when they become elders and get a daily pension.
- When an elder dies of old age, the Grim Reaper comes to say goodbye and opens a door to paradise. The family gathers, and visits the grave in the days after.

### Packs

- Packs that add only animations now load without needing an object.

### Fixes

- Message boxes and thought bubbles now show a Sim's current face after a change of looks.
- Animations from add-on packs keep working after you travel or reload.

### License

- Plumbob Engine is now under the GNU General Public License v3 with credit terms. Modified versions must share their source, keep the credit and say what they are based on.
- The plugin SDK and example packs stay under the MIT License, and packs built only on the SDK can use any license.
- Downloads now include the license and notices.

## [0.9.23] - 2026-12-24

Thank you to [RobGlitch-s](https://github.com/RobGlitch-s) for adding the features in this release: neighbor visits, the bus to Old Town, view lighting, neighboring houses, Brazilian Portuguese and the Legacy Collection fixes.

### Visit the neighbors

- Click your own Sim at home and choose **Visit...** to call on another family. Wait at the mailbox until someone greets you, and choose **Go Home** when you are done.
- Use the phone to call the bus to Old Town. The whole household rides along, and you pick the house on the map.
- Your visit never changes the neighbors' house. Guests head home when they are starving or worn out, or when the hosts leave or go to bed.

### Buy and Build

- See your lot in daylight, at sunset or at night while you build. Click the clock or press **L**. The game's time stays the same.
- An object you are holding stays in your hand when you change floors.

### Neighborhood

- Neighboring houses now appear around your lot. Turn them off or change their detail in **Options → Graphics**.
- Bulldozing a lot also clears foundations, basements and drawn roofs, and leaves lakes in place.

### Languages and the Legacy Collection

- Plumbob Engine's own menus and messages are available in Brazilian Portuguese.
- The game follows the language you chose for The Sims Legacy Collection on Steam.
- Fixed Sims acting late or dropping actions with The Sims Legacy Collection.
- Deleting a neighborhood that exists only in your Legacy Collection saves now keeps it deleted.

### Controls

- **L** no longer loads the house. Leave without saving to go back to your last save.

## [0.9.22] - 2026-12-24

### Windows

- Fixed a likely cause of the game closing without a message on Direct3D 12, usually after zooming out or moving around a busy lot.

## [0.9.21] - 2026-12-24

### Memory use

- The game uses much less memory after drawing a neighborhood's house pictures for the first time.
- Loading a neighborhood returns unused memory to your computer when the game has grown a lot.

## [0.9.20] - 2026-12-24

### Free placement

- Hold **Alt** (**Option** on Mac) while placing or moving an object to position it freely in steps of 1/16 of a tile. Release it to return to the grid. Doors, windows, wall-mounted items and stairs stay on the grid.

### Sim editor

- Select a Sim at home and enter `edit_char` in the cheat console to change their name, biography, personality, skin tone, head or outfit. The game pauses while you edit.

### Classic cheats

- Many more original cheats work in the console, including `money`, `motives`, `sim_speed`, `all_menus`, `visitor_control`, `pet_control`, `lot_size` and `map_edit`. Type `help` for the full list.
- Turn a Sim into an adult, child, dog or cat with `transform_me`, or open their spellbook with `magic_book`.
- In a neighborhood, use `move_lots` to rearrange lots until you leave the map, or `show_zones` to outline residential and community lots.

## [0.9.19] - 2026-12-23

### Ambient sound and weather

- Lot ambience goes quiet in Buy and Build modes and returns in Live mode.
- Rain and snow sounds stop when the weather clears or you leave the lot.
- Adjusting weather volume or stereo balance no longer starts extra copies of the sound.

## [0.9.18] - 2026-12-23

### Downtown dates and shopping

- Sims retry boarding when a taxi entrance is blocked. Dates keep their outfits on arrival, and the blue diamond appears over your partner when the date starts.
- Sims face you in the outfit preview, including when you buy a gift. The clothing and pet pickers use the original blue panel again.
- Fast-food uniforms no longer appear in the formalwear selection.

### Neighborhoods and build mode

- Fences and porch railings show their proper finish on both sides, including diagonal sections and existing lots.
- Studio Town plays its original map music again.
- The Mystery Man keeps his original appearance in localized games, including German.

## [0.9.17] - 2026-12-23

### Needs decay

- Press **F5** and open **Play Options → Needs Decay** to slow your household’s needs to 75%, 50% or 25% of the original rate. The default stays at 100%.
- Your choice takes effect immediately and carries over between sessions. It includes pets and leaves visitors, work, school and recovery rates unchanged.
- Language and clock settings have their own page following Needs Decay.

## [0.9.16] - 2026-12-23

### Work and school

- Sims at work or school now get only the needs changes for their job or school day. Normal needs decay resumes when they return.
- Household portraits show a career icon or an open schoolbook in the lower-right corner while a Sim is away.

### Families and lots

- Imported families keep their names when a translated catalog contains conflicting names. The neighborhood and family screens use the saved names.
- Ceiling lamps can go in enclosed ground-floor rooms before you lay flooring. Build and Buy show how lamps light the room without changing their on/off state in Live Mode.
- With Seasons enabled, snow now reaches the roadside at the edge of a lot.

### Windows graphics

- If the graphics driver fails while displaying a frame, restart Plumbob Engine. The next automatic launch skips that driver and tries another one. A driver you select explicitly still takes priority.
- Crash logs include the failed graphics operation, frame details and available GPU and driver information, even when SDL returns a blank error.

## [0.9.15] - 2026-12-23

### Graphics

- Plumbob Engine now starts with classic lighting. Enhanced Lighting, Dynamic Shadows, Ambient Occlusion and the Day / Night Cycle start off for new and existing players so they use no extra rendering time by default.
- The Enhanced Graphics pack stays available. To turn effects back on after updating, open **Options → Graphics → Enhanced Graphics** and select **Enhanced Lighting** first. Your new choices are saved with the neighborhood.
- Outdoor lighting now follows the same daylight level as the simulation.

## [0.9.14] - 2026-12-23

### Create a Family

- Fixed an error that prevented players from creating a family when the Add a New Sim button artwork had different dimensions.

## [0.9.13] - 2026-12-23

### Build and Buy

- Automatic roofs no longer appear between stories on tall buildings. Exposed lower rooms still get their own roofs.
- Vacant winter lots in Seasonbrooke keep their snow in Build and Buy when the Seasons pack is enabled. Saved autumn leaves stay visible too.

### Sims and pets

- Adult Sims can propose marriage to a partner of the same sex. Move In remains available, and romantic interactions use the same acceptance thresholds for all couples.
- Sims can ask someone blocking a narrow path to step aside. They also retry a blocked route when walking or boarding a cab.
- Cats and dogs start in their standing pose and no longer restart their idle animation every tick. Walking looks smoother between simulation ticks.

## [0.9.12] - 2026-12-22

### Visitor hotfix

- Fixed repeated resets that could make walking stutter when visiting Sims, cats or dogs arrived on a lot with the fan-made Seasons expansion installed.
- Plumbob Engine now uses standard visitor behavior when it recognizes the Visit Lots scripts. You can keep your custom content installed. The Windows-only Visit Lots feature remains unavailable.

## [0.9.11] - 2026-12-22

### Seasonbrooke hotfix

- Fixed Seasonbrooke showing the default neighborhood background. Plumbob Engine now reads the included `neighborhoodul.bmp` in ZIP imports and existing neighborhood folders.
- To install Seasonbrooke, drag `Seasonbrooke.zip` onto the neighborhood selection screen. This creates a new neighborhood and leaves existing saves intact.

## [0.9.10] - 2026-12-22

### Build and Buy

- Added a shared catalog search for objects, floors and wall coverings. Filter by expansion, need, name or filename. Searches by need rank items by rating. Results stay open during placement.
- Use `cc` to filter for custom content and `maxis` for official bonus downloads. Filters can be combined with search terms, such as `cc chair` or `Hot Date energy`.
- Press `E` to sample an object, floor or wall covering with the eyedropper. Hold the mouse button to see the name and price, then release to select the matching catalog item.
- Doors, windows and wall decorations can now be placed on diagonal walls. Wide objects can span multiple wall sections.
- Sims can use diagonal doors on flat lots and raised foundations. If a door moves while a Sim approaches, the Sim follows the new route. Doors stay in place while a Sim crosses the threshold.

### Neighborhoods and saves

- Drag a complete `UserData` folder, an Old Town `.nhood` project (v1) or a ZIP containing either into the game window to import it as a separate save.
- Imported projects retain terrain, roads, lot sizes and zoning. Scenery can differ if external models are missing.
- On Windows and Steam Proton, the first time you open a neighborhood, the game checks for a matching Legacy Collection save. Existing Plumbob Engine saves are preserved.
- Older neighborhoods now include missing expansion visitors with names and portraits. Old Town houses are added only to unchanged vacant lots.

### Interface and settings

- Updated the neighborhood picker, Create a Family, catalogs and dialogs. The neighborhood picker groups New, Rename, Copy, Reset and Delete under **Manage**.
- Sharp UI now renders portraits at four times the resolution in the control panel, relationships and action queue.
- `Ctrl`-click a household portrait to edit the Sim’s biography.
- Added a language selector and a 24-hour clock on page 2 of **Play Options** (`F5`). The selector offers 20 language options and uses the translations in your installation. Language changes require a restart. Clock changes apply immediately.

### Graphics

- Increased the Lighting pack’s limit from 16 to 64 lamps. Zoom levels now share lighting calculations.
- Windows now tries Direct3D 12, Vulkan and Direct3D 11 in that order and remembers which fallback worked. Direct3D 11 requires feature level 11_0.
- Removed FSR Upscaling. Smooth Edges remains available under **Options → Graphics → Sprite Quality**.

### Fixes

- Deleting a household Sim with `move_objects on` resets the Sim and refills their needs. Household membership and funds stay unchanged.
- Ungreeted strays now stay outside. Strays stuck indoors leave the lot and remain in the neighborhood.
- Menus and contacts now show Sim names instead of character filenames.
- Fixed missing lenses on glasses in portraits.

### Plugins and tools

- Plugin API 7 adds support for classic windows in C# or JSON, panel portraits and custom object sounds. The UI guide and sample packs cover testing windows in UI Studio.
- Animation Studio can preview installed adult and child animations from two angles, measure hand and foot movement and record clips.

## [0.9.9] - 2026-12-13

### ⚡ Faster Everywhere

- The game opens your first lot in about half the time.
- Playing uses far less of your computer's processor and memory.
- No more stutter right after a lot appears, while placing foundations, or when you leave for the neighborhood or take the cab.
- The Lighting pack runs much smoother, close to full frame rate.

### 🛋️ Buy Mode

- The back button inside each Buy Mode category is now sharp at any screen size, matching the category icons.

### 🔧 Fixes

- Windows can go on walls along the edge of a foundation, like doors already could.
- Objects land on the raised tile under the cursor in every camera rotation.
- The picture-in-picture camera in Live Mode no longer slows down the Lighting pack.

## [0.9.8] - 2026-12-12

### 🕳️ Basements

- **Dig a basement.** Pick Basement next to the foundation tools and drag across level ground, in the yard or under the house. It comes with walls and a plain floor.
- **Getting down there.** Put a staircase on the ground floor to lead down, then step down a story to look inside.
- **Changed your mind?** Hold `Ctrl` and drag to fill it back in.

### 🏠 Roofs

- Automatic Gable Roof now wraps a bay window at the end of the house into the main roof, like the original roofs do.
- You can no longer see into a room past the end of a roof that stops beside an angled wall.

### ❄️ Winter

- Snow now settles right up to a raised house with drawn roofs, and on roof faces that point at the camera.
- Foundation steps keep their stone treads in the snow.
- With SimReMod's Seasons, snow drifts look like smooth snow banks under Enhanced Graphics.

### 🔧 Fixes

- Road lines on a lot follow the direction of the road.
- The name you type for a new pet is kept.

## [0.9.7] - 2026-12-12

- Fixed a crash on Windows right after the neighborhood loads, with the message "SDL shaders are missing".
- Dropping a fan expansion pack zip no longer keeps the file locked, and files in it that point outside the pack folder are refused.

## [0.9.6] - 2026-12-10

**Sul sul, builders!** This one is for everyone who spends more time in Build Mode than actually playing. You can now draw your own roofs, lift the whole house onto a foundation, and paint a wall without arguing with the brush first. Grab your simoleons. Let's build!

### 🏠 Draw Your Own Roofs

Maybe your house deserves better than one roof chosen for you. Open the Roof tool and drag:

- **Gable, hip, and shed roofs.** Draw them where you want them, on any floor. A preview shows the roof before you pay for it.
- **Dormers.** Click a sloped roof to raise one, then pick a window from the catalog for its front.
- **Four pitches.** Flat, shallow, medium, or steep, and each piece can have its own.
- **Roof trim.** Finish the edges in white, in a darker shade of the roof, or leave them thin like before.
- **Changed your mind?** Click a roof to select it. Press `,` or `.` to turn it and `Delete` to remove it. Or hold `Ctrl` and drag to clear several, with the ones about to go shown in red.
- **In a hurry?** Automatic Gable and Automatic Hip cover every room in one go. No Automatic Roof opens the house to the sky.

### 🧱 Foundations

Your Sims are moving up in the world. About knee high, to be exact.

- **Raise House.** Click inside any room and the whole house lifts up, with steps outside each door.
- **Draw your own.** Drag out a foundation for a porch or a new wing, even under rooms that are already built. Diagonal corners work too.
- **Low, medium, or tall.** From one small step to a proper grand entrance.
- **Foundation Steps.** Drag along the edge for a wider flight. Click the steps to turn them.
- **Any stone or siding.** Pick a finish before you build, or repaint the sides later with the wallpaper tool.

### 🎨 A Friendlier Build Mode

- **The wallpaper brush knows where it's pointing.** It leans toward the wall it is about to paint and previews the pattern first. The wall you are aiming at also stays up in cutaway view.
- **The wooden scaffolding is back.** Drag out a wall and you see the wooden frame, as in the original game.
- **Build Mode tells you why.** When something won't fit, a message explains what is in the way.

### 🧩 Fan Expansion Packs

- **Drag, drop, play.** Drop a fan-made expansion pack onto the neighborhood screen to install it. Drop a newer release to update it.
- **The Sims: Seasons by SimReMods is supported**, including its weather, rainwear, and careers. If our own **Seasons** pack is on too, the mod decides the season and weather, and ours does the drawing. Fan packs are not included, so get them from their creators.

### ✨ Sharper Icons

- Crisp new icons, drawn to match the originals, for Buy Mode categories, Sim interests, roof pitches, the camera, and the neighborhood and travel map filters.

### 🔧 Fixes

**Sims**

- Women will no longer come back from the dresser wearing the men's swimsuit, or the men's body that came with it. Sims already stuck with it are fixed as well.
- Skinny women made in Create a Family now have the right build in swimwear.

**Building**

- Floors no longer leak under walls into the next room, and the `Shift` preview now shows the tiles that will actually be filled.
- Ground-floor walls no longer poke up through the carpet upstairs.
- Wallpaper under the roof no longer has seams running through it.

**Enhanced Graphics**

- Sunlight no longer shines through solid walls that share a corner with a window.
- Corners no longer flicker when you move the camera.
- The bright line between two floors is gone.
- Upstairs roof overhangs now cast their shadow from the right floor.
- Enhanced Graphics runs faster, with exactly the same picture.

**Classic lighting**

- With Enhanced Graphics off, rooms get daylight through their windows again and change as the day goes on.

**Seasons**

- Snow now stays outside, where snow belongs.

**Interface**

- The gap in the corner of the control panel is closed.
- Buttons hidden behind the travel map no longer show tooltips or react to the mouse.
- With no packs turned on, the pop-up camera for the carpool and school bus runs more smoothly.

### 📝 Known Issues

- With Enhanced Graphics off, some rooms still look darker in the daytime than they should.
- Enhanced Graphics can still stutter while the pop-up camera is open.
- On some raised houses, the outlines that mark where you can build upstairs may sit too low.

Dag dag, and happy building!

## [0.9.5] - 2026-12-06

- Added **Smooth Edges** and **FSR Upscaling** to **Options → Graphics**. When you zoom in, objects, walls, and floors get clean, smooth outlines instead of stair-stepped pixels. Both need Anti-alias turned on.
- Fences have softer edges, and the soft shading from **Enhanced Graphics** follows the edges of Sims and objects more closely.
- TV shows on cheap and expensive TVs now play their sound at the right pitch.
- Custom content: a loose object file now replaces the matching object from the game's archives, even when the names differ or an expansion pack has its own copy. Custom careers from a loose `work.iff` are loaded too.
- Costumes and outfits that include their own head no longer show a second head.
- Visitors created by objects no longer count as family friends.
- Every neighbor now shows up correctly in pie menus that list neighbors.
- Large objects that cover several tiles no longer block themselves when you place them.
- One broken object no longer stops a saved lot from loading.
- Pie menus open faster.

## [0.9.4] - 2026-12-04

- Refined **Enhanced Graphics** soft shading and sun shadows.

## [0.9.3] - 2026-12-04

- Fixed clicking Sim portraits in the Live Mode HUD (`LiveController.PointerAndScriptView`) dispatching `selectSim` to the simulation alongside updating active client selection and camera centering, and hardened neighborhood and saved-lot IFF loading (`Neighbors`, `NeighborhoodExport`, `SavedLotObjectLoader`, `SavedLotSerialization`, `World.LifecycleAndHazards`) against duplicate `FAMs` chunks, duplicate `NBRS` slot entries, and duplicate `OBJM` object IDs.
- Fixed multi-story wallpaper previews and cutaway targeting on upper stories (`SceneExporter.WallsAndGhosts`, `SceneExporter.CutawayAndAnimation`, `LiveController.KeyboardAndCamera`, `SimulationServer`), keeping cutaway rays scoped to the active floor and preserving lower-floor walls in place while painting upper floors.
- Accelerated Build-mode wall and wallpaper hover/drag previews (`SceneExporter.LotBuilder`, `LotScene`, `LotRenderer`, `InMemorySessionAssets`) by reusing retained terrain/static meshes, cached room lighting, already-uploaded GPU textures, and unchanged off-lot surroundings (`CanReuseSurroundings`) across preview frames instead of re-reading unchanged texture pixels or rebuilding surroundings.
- Added 6-slot cached **Object Ambient Occlusion** (`AoSlotKeys`) with camera-pan scrolling, incremental dirty-box scissoring, and footprint-isolated cache invalidation (`DirtyPrintMask`) in **Enhanced Graphics** (`LightingClientPlugin`), encoded full-height vs. cut-down wall flags in architectural G-buffer masks (`LotRenderer.EnvironmentPasses`) so cut-down stubs do not cast full-height occlusion or wall-snap artifacts, and tightened **Seasons** winter scissor regions and snow surface shading across synchronized Metal, Vulkan, and Direct3D 12 shaders.

## [0.9.2] - 2026-12-02

- Added **Select a Neighborhood** (`OriginalSavesOverlay`, `SaveManager`) from a new top-banner **Choose Neighborhood** medallion, discovering all installed base neighborhoods (`Neighborhood 1` through `Neighborhood 8`, including `Neighborhood 2` with the Mashugas and Livin' Large Sim Lane houses) alongside custom towns with zoomed district previews, Sim portrait strips, resident family lists, inline rename, one-click `Copy`, sub-second `Reset` (`With Sims` / `Empty`) with automatic rolling safety backups, and per-profile `Delete`.
- Added sandboxed lot-session staging and crash-safe journaled commits (`AtomicSaveCommitter`) across home lots and away trips so exiting without saving reverts all mid-lot neighborhood, character, house, and plugin changes, and defaulted `ExportHTML` off (migrating legacy `options.json` once) for sub-second in-lot saves.
- Split **Seasons** into dedicated modular passes (`seasonAutumn`, `seasonWinter`, `snowField`, `seasonWinterResolve`) with vanilla night-tint support when **Enhanced Graphics** is off, and upgraded **Enhanced Graphics** with dedicated object ambient occlusion (`objectAo`, `objectAoFilter`), filtered sun shadows (`sunFilter`), and refined `ambient` / `radiance` passes across synchronized Metal, Vulkan, and Direct3D 12 shaders.
- Added GPU-rendered, disk-cached neighborhood lot thumbnails (`LotThumbnailGenerator`) with baked thumbnail AO, aspect-fitted 4K neighborhood backdrops with classic outer fill and native top-banner medallion spacing, sequential startup intro dialog audio playback, residential community-trolley pruning, and multi-tile `ObjectCatalog` discovery when graphics reside on sub-tiles.

## [0.9.1] - 2026-11-29

- Fixed standalone release bundles stamping `SimsPluginApi.dll` with `0.x.y.0` instead of `1.0.0.0` and hardened `PluginHost` / `ClientPluginHost` assembly resolution so bundled **Enhanced Graphics**, **Seasons**, **Smart Free Will**, and **Custom Content Browser** plugins load, render dynamic lighting/shadows and the HUD weather indicator, and respond to Options menu clicks across macOS, Windows, and Linux.
- Fixed extended lot street reconstruction (`LotSurroundings`) on corner, T-intersection, half-street, and boulevard lots (including 7 Sim Lane, Downtown, Old Town, and Studio Town): centerline-split border streets now mirror their outer lanes, grass verge, and sidewalk across corners, outgoing roads skip intersection boxes and crosswalks when sampling repeating road patterns, short road stubs synthesize full 3-tile yellow centerline dashes, and non-road perimeter sidewalks/driveway aprons no longer extrude off-lot.

## [0.9.0] - 2026-11-27

- Added multi-story architecture up to 16 floors with progressive Build-mode floor unlocking and empty-story collapse, full `Arry` save/reload persistence, multi-floor stair routing and direct upper-staircase interaction, an animated HUD story-stack selector (preserving classic 2-story controls), and two-band overhead/voxel exports.
- Added seamless extended lot surroundings (`LotSurroundings`, `SceneExporter.Scenery`) with terrain/hill boundary easing, mirrored and continued roads, and biome-matched off-lot flora integrated with **Enhanced Graphics** and **Seasons**, alongside smooth off-screen vehicle, pedestrian, and stray transit (`OffLotTransit`).
- Added in-app GitHub update checks and self-updating (`ClientUpdater`) with ETag caching, SHA-256 and archive verification, neighborhood update and progress dialogs, and atomic bundle/directory swap-and-relaunch across macOS, Windows, and Linux.
- Upgraded **Enhanced Graphics** with dedicated sun-shadow (`sunShadow`) and indirect-radiance (`radiance`) passes and static-frame convergence, expanded **Seasons** with surrounding-scenery autumn leaf rings, falling-leaf atmosphere particles, and Play Options **Season Length** and **Climate** steppers, and added native Options subpages and `About` popups across **Enhanced Graphics**, **Seasons**, and **Smart Free Will**.
- Added automatic and manual **UI Scale** controls, sharp vector Options/UI controls and icons, streaming `.far` and lazy `Downloads/` `.iff` loading, case-insensitive Linux/macOS archive and audio discovery, nested custom skin/wallpaper/floor catalog loading, saved-lot `OBJM` multi-tile and mid-interaction `PendingActionRequests` recovery, and pet animation, menu-token, and short-step routing fixes.

## [0.8.7] - 2026-11-25

- Fixed classic room and outdoor lot lighting multipliers converting sRGB tints into linear space (`LotRenderer`), preventing washed-out lighting when **Enhanced Graphics** is disabled.

## [0.8.6] - 2026-11-25

- Refined **Seasons** autumn flora classification, expanded per-lot flora stamp capacity, and added deciduous shrub leaf-drop rings with synchronized Metal, Vulkan, and Direct3D 12 trail shaders.
- Added live multi-slot GPU video and synchronized audio capture (`LiveVideoRecorder`) with optional cursor compositing, `--mute-capture`, and smooth scripted camera/clock choreography.

## [0.8.5] - 2026-11-25

- Added the dual-side Simulation and Client Plugin SDK (`ISimsPlugin` + `ISimsClientPlugin` / `ClientPluginHost`) with managed GPU render passes, audio filtering, 2D HUD widgets and toasts, declarative Options pages, declarative pack cheats, and SimAntics global hooks.
- Unified **Enhanced Graphics** and **Seasons** plugin sources under `native/Plugins/` in `PlumbobEngine.sln` with built-in SPIR-V shader reflection, `SimsSDL --build-pack` sealing, and separated core/pack Metal, Vulkan, and Direct3D 12 shaders.
- Added real-time dynamic vehicle shadows and live voxel-map updates for arriving and departing vehicles (School Bus, Carpool, and service cars), along with neighbor menu name and vector UI scroll-arrow polish.

## [0.8.0] - 2026-11-24

- Added multi-stage seasonal deciduous foliage synthesis (autumn leaf drop to winter bare branches), multi-batch snow footprint trails, and updated **Seasons** and **Enhanced Graphics** Metal, Vulkan, and Direct3D 12 shaders.
- Added zero-copy direct pack overlays (`DirectPackOverlay`) to skip filesystem content mounts when only plugin/shader packs are active, along with full stale-session directory cleanup.
- Upgraded base-game roaches stomp/spray BHAV chaining, tightened autonomy candidate filtering, ensured opt-in packs (**Smart Free Will** and **CC Folder Browser**) stay off by default across both standalone bundles and `--packs` multi-pack roots, and added `--record-manifest` video rendering.

## [0.7.1] - 2026-11-23

- Fixed active per-Sim motive deltas (such as bed comfort/energy recovery and work/school shifts) persisting across save/load, with automatic recovery for older mid-sleep and mid-shift saves.
- Enabled editing unoccupied residential lots directly in Simless Buy/Build mode from the neighborhood screen (including vacant lots with stray animals) and excluded Magic Town residential lots from standard Simoleon starter-home highlights.

## [0.7.0] - 2026-11-23

- Added the optional **Smart Free Will** pack (Plugin API v6) with full-lot Sim awareness, personality-driven autonomy, social chain reactions, wordless overhead thought bubbles, and in-game switching between Smart, Mastermind, and Classic Free Will.
- Upgraded **Enhanced Graphics** and **Seasons** with voxel-hull orthographic depth maps, contact and ambient occlusion refinements, and synchronized Metal, Vulkan, and Direct3D 12 shaders.
- Improved SimAntics interaction parity, stair/portal routing, Buy/Build placement ghosts, `Alt+Enter` fullscreen toggling, and live shader hot-reloading (`--hot-reload-shaders`).

## [0.6.1] - 2026-11-22

- Modularized engine, simulation server, scene exporter, lot renderer, and live UI controller assemblies under `PlumbobEngine.sln`, removed external MonoGame framework dependency, hardened shader/bundle verification across macOS (Metal), Windows (Direct3D 12 & Vulkan), and Linux (Vulkan), and bundled **Enhanced Graphics**, **Seasons**, and optional **CC Folder Browser** packs.
