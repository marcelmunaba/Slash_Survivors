# Slash Survivors

A top-down 2D pixel hack and slash game. Leave your house, draw your sword and survive endless waves of soldiers, archers and commanders for as many points as you can.

**[Play it in the browser on itch.io](https://marcelmunaba.itch.io/slash-survivors)**

![Main menu](Screenshots/showcase/main_menu.gif)
![The hero comes out of his house and draws his sword](Screenshots/showcase/2_opening.png)
![An ambush of elite soldiers and archers](Screenshots/showcase/3_fight.png)
![The burning house at the first endless level](Screenshots/showcase/4_burning_house.png)
![Choosing an upgrade](Screenshots/showcase/5_upgrades.png)
![Game over](Screenshots/showcase/6_game_over.png)

Report bugs and feedback : https://forms.gle/XZc4ZRax5QuAGDc8A

**Features :**

- Three skill moves: cleave from the start, dash and shockwave as upgrades
- Soldiers, archers and commanders, and faster elites that come in ambushes
- Powerups for damage, speed, energy and health
- Events: ambushes, arrow rain and supply drops
- A map that changes during the run: fog, a broken fence and a burning house
- Endless levels that get harder, with a choice of three upgrades
- Keyboard and mouse or touch controls
- A "?" page in the game that explains all of it

**Controls :**

| Action | Keyboard and mouse |
| --- | --- |
| Move | WASD / Arrow keys |
| Attack | Space / Left click |
| Sprint | Hold Shift |
| Cleave | Q, then attack |
| Dash (unlocked with an upgrade) | E |
| Shockwave (unlocked with an upgrade) | R |
| Pause | Esc |

On a phone or tablet there is a joystick and a button for each action. On a computer the touch controls can be turned on in the settings.

**Under the hood :**

- Enemies find their way around obstacles and wait for a gap instead of pushing
- The web build has no threads, so the level loads in small steps while the menu keeps moving
- The numbers on the "?" page come from the game itself, so they stay right when the balance changes
- Automated tests play the game without a window, see below

**Credits :**

Developer - Marcel G. Munaba 

Level Designer - Marcel G. Munaba 

Character Designer - Marcel G. Munaba 

Font - 04b_30 (dafont.com) 

TileSet : craftpix.com, recolored for the dusk theme

I/O Sprites - Xelu Controller&Key Prompts by Thoseawesomeguys 

Color Palette : based on AAP-64 (Adigun A. Polack) 

Special thanks to kodeco for the main character inspiration

Menu music - Last Light (AI-generated)  
Battle music - Dusk Run (AI-generated) 

SFX - Pixabay, some AI-generated (sword throw and landing, shockwave, charging, arrow rain, burning house) 

Original art created using Pixquare - https://www.pixquare.art/ 

Written in GDScript and Developed with Godot Engine -https://godotengine.org/license

**Changelogs :**

Version 1.1

- New enemies: archers and elites
- Skill moves: cleave, dash and shockwave
- Sprint
- Endless levels with upgrades
- Events, and a map that changes during the run
- Opening scene at the house
- Information page
- New look for the menus, the bars and the map
- New music and sounds
- High score and retry

Version 1.0.1.1 - Improved touch support

Version 1.0.1.0 - Added touch support

Version 1.0.0.0 - Initial release

**Planned Features :**

More enemy types

A larger map

Credit system - spend credits from the game score to power up the hero

Normal mode - objectives and expanding maps

**Tests :**

These check the rules of the game (damage, energy, powerups, difficulty, enemy routes, cleave, touch) without opening a window. Run them after changing a script. On a Mac, in the project folder:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --import
```

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 60 res://tests/run_tests.tscn
```

The last line says how many checks failed.
