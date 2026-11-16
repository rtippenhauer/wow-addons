# Tippenhauer Works — Delve Curiosities

Inside a delve, a panel lists every **Mislaid Curiosity, Sturdy Chest, Heavy Trunk and Trove**
as the game shows it on the map. Use a reveal buff and you get them all at once. The panel
also tracks who has picked up which one.

- **Unnamed objects:** sometimes the game shows a marker but won't say what it is (Deep Delve's
  purple "?"). These are listed in purple as **Unnamed object (?)**. When the game reveals the
  name, usually up close, the row takes it.
- **Labyrinth of Kindo'jan:** the game hides its curiosity markers' names, so a nameless curiosity
  marker there is listed (and shared with your group) once it has stayed in one spot for a few seconds.
  The ones that move around aren't curiosities and are dropped, and so are the markers on the
  east pile in Chamber of Rites (the mask room), which are never lootable.
- **Pickups the game never showed:** if you get a Boon with no known curiosity nearby, the addon
  adds a **Curiosity (picked up)** row where you stood, so your count stays right. It is shared with
  your group: each player gets their own copy, so the row shows them where to find theirs.
- **Dundun:** when his marker shows up, you get a big on-screen warning and the raid-warning
  sound, an orange **Dundun** row at the top of the panel, and the guide arrow switches to him and
  follows him as he moves. His "hiding" announcement also triggers the warning. The alert and the
  sound are separate settings, both on by default. To target and mark him, use Deep Delve's
  "Find and mark Dundun" key binding.
- **Valeera's Agony:** when Valeera is your companion she sometimes summons Valeera's Agony (about
  80k health, it starts a 12-second cast at once). The **Agony** button (shown in delves; shift-drag to move)
  or its key binding (Options > Keybindings > AddOns > Tippenhauer Works - Curiosities) targets it, puts a
  skull on it and casts an instant spell: Ice Lance, Fire Blast or Arcane Barrage for a mage, Holy Word:
  Chastise (Holy) or Shadow Word: Pain for a priest. Other classes get the target and skull. If no Agony is
  nearby, your target is cleared. When the game lets addons see its cast, you also get an on-screen warning.
- **Game count:** the footer also shows "(game: N)". That's the game's own count of curiosities
  you've collected this run, read from a hidden currency.
- **Party sync:** party members running this addon share finds and pickups automatically.
  The footer shows who is synced and their version. A version in red means it doesn't match yours.
- **Map pins:** the world map shows a green tick for picked up, gold for still there, grey for gone.
- **Rows:** click a row for a guide arrow to it. Shift-click opens the map. Right-click toggles
  "I got this" if the addon missed a pickup.
- **Guide arrow:** the addon's own on-screen arrow, or TomTom's if TomTom is installed. Drag the
  arrow to move it; right-click it to clear it.

The panel opens by itself when a delve starts and closes when you leave. A new list starts every
time you enter a delve; a `/reload` inside the delve keeps the current list.

| Command | What it does |
|---|---|
| `/tw curios` | Show or hide the panel |
| `/tw curios reset` | Clear this delve's list |
| `/tw curios scan` | Print every map marker the game is showing right now (for bug reports) |
| `/tw curios arrow auto` | Use TomTom's arrow if TomTom is installed, otherwise the addon's own (default) |
| `/tw curios arrow tomtom` / `own` / `both` | Choose the arrow yourself |
| `/tw curios dundun` | Point the arrow at Dundun again |
| `/tw curios alert on` / `off` | Dundun on-screen warning (on by default) |
| `/tw curios sound on` / `off` | Dundun alert sound (on by default) |
| `/tw curios agony on` / `off` | The Valeera's Agony button in delves (on by default) |
| `/tw settings` | Options → AddOns → Tippenhauer Works → Curiosities |

You can also open the panel from the Tippenhauer Works minimap button or the AddOns menu.

Requires **TippWorks-Core**. Replaces the curiosities panel from CoiledRareTracker. Your arrow
setting, panel position and the current run are copied over the first time it loads, and the
old `/crt curios` and `/crt arrow` commands still work. It syncs with party members still on
CoiledRareTracker 1.9.x.
