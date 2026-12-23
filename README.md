A top-down 2D pixel hack and slash game. Fight your way through endless waves of enemies and collect as much points as possible or work your way through the objectives in normal mode (currently still in development)! 

![Main menu](Screenshots/showcase/main_menu.gif)
![Mode select](Screenshots/showcase/2_mode_select.png)
![Fighting soldiers, archers and a knight](Screenshots/showcase/3_fight.png)
![Charging the cleave](Screenshots/showcase/4_cleave_charge.png)
![The cleave slash](Screenshots/showcase/5_cleave_slash.png)
![Game over](Screenshots/showcase/6_game_over.png)

Report bugs and  feedbacks : https://forms.gle/XZc4ZRax5QuAGDc8A

**Controls :**

WASD/Arrow keys to move

Space/Mouse left click to attack

Esc to pause or unpause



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

SFX - Pixabay, some AI-generated (sword throw, landing and drawing, shockwave, charging, arrow rain, burning house) 

Original art created using Pixquare - https://www.pixquare.art/ 

Written in GDScript and Developed with Godot Engine -https://godotengine.org/license


**Changelogs :**

Version 1.0.0.0 - Initial Release

Version 1.0.1.0 - Added touch support

**Planned Features :** 

More enemy types

Skill Moves

Credit system - spend credits from game score to power up the hero

Normal mode - A hack and slash mode with objectives and expanding maps. Currently still in development.

**Tests :**

These check the rules of the game (damage, energy, powerups, difficulty, enemy routes, cleave, touch) without opening a window. Run them after changing a script. On a Mac, in the project folder:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --import
```

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 60 res://tests/run_tests.tscn
```

The last line says how many checks failed.
