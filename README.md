# Location Signposts

A modern visual HUD overlay mod for Pokémon Gen 1 (Red/Blue/Yellow) and Gen 2 (Gold/Silver/Crystal).

Displays a polished area pop-up banner when entering new routes, cities/towns, buildings, and dungeon floors with automatic **Day/Night Time-of-Day adaptation**.

## Visual Styles

You can choose from 9 generation-authentic and modern visual themes in the in-game **Mod Options** menu (`SIGNPOST STYLE`):

1. **FIRERED (Default)**: Classic FireRed / LeafGreen ivory plaque (Day) or deep twilight navy plaque with luminous neon glow (Night).
2. **EMERALD**: Gen 3 Hoenn full-bleed vibrant ribbon (Day) or moonlit twilight ribbon (Night) with top gloss highlight and gemstone studs.
3. **HEARTGOLD**: Antique Johto parchment scroll (Day) or dark mahogany moonlit scroll with glowing gold rims & rivets (Night).
4. **PLATINUM**: Gen 4 Sinnoh metallic platinum frame (Day) or dark lunar cobalt chassis with glowing cyan crystal badges (Night).
5. **BLACK & WHITE**: Gen 5 Unova modern geometric banner (Day) or carbon plate with glowing neon chevron (Night).
6. **CLASSIC GB**: Authentic 2-bit Game Boy double-frame window with stepped pixel slide (Day) or inverted 2-bit night window (Night).
7. **CLASSIC DMG**: Authentic 1989 Game Boy Dot Matrix 4-shade green palette (`#0f380f` / `#9bbc0f`) with day/night inverted pixel states.
8. **DARK SLATE**: Modern obsidian translucent glass with glowing neon category underline, left light bar, and pure glowing white text.
9. **MINIMAL**: Compact floating semi-transparent dark pill with a category status indicator dot for minimal distraction.

## Night Adaptation Settings

In the in-game **Mod Options** menu, configure `NIGHT ADAPTATION`:
- **AUTO (Default)**: Automatically adapts banner colors to the in-game Day/Night cycle in Gen 2 (04:00-09:59 Morn, 10:00-17:59 Day, 18:00-03:59 Night) or local RTC clock. Prevents bright flashbangs during night gameplay!
- **DAY ONLY**: Forces bright daylight banners at all times.
- **NIGHT ONLY**: Forces sleek dark/night editions full-time for players who prefer a dedicated dark theme.

## Features

- **Anti-Flashbang Time-of-Day Handling**: Night themes use deep twilight palettes and soft ambient glow with crisp luminous text.
- **Retro Pixel Constraints**: Classic Game Boy & DMG modes adhere to integer pixel stepping and solid monochrome/4-shade boundaries (no modern subpixel float blur).
- **Dual Generation Support**: Full support for both Gen 1 and Gen 2 map transitions, warp triggers, and overworld states.
- **Smart Filtering**:
  - Automatically deduplicates and suppresses gatehouses/rest-houses pop-up spam.
  - Multi-floor dungeons (Mt. Moon, Pokémon Tower, Silph Co, Lighthouse, Sprout Tower, etc.) announce floor changes (`1F`, `B2F`).
  - Seamless Pokecenter floor (1F <-> 2F) transitions without banner noise.
  - Suppressed during battles, text dialogs, and menus.
- **DPI-Aware & Responsive**:
  - Dynamic scaling across Desktop, Steam Deck, Mobile, and High-DPI / Retina displays.
  - Word-wrapping support for lengthy location names within the 160x144 viewport.
