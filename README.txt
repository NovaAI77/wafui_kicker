Waifu Strikers - Godot 4.6.1 project

1. Unzip, then in Godot's Project Manager choose Import and pick project.godot.
2. The first open takes a few minutes while Godot imports the models.
3. Press F5 to play. boot.gd starts the game and loads patches; version.txt is the version number.

main.gd        the whole game
characters/    playable models and animations
cards/         locker room models
props/         the bowling pin
posters/ tex/ ui/ snd/ fonts/   art, sound and fonts

Run from the editor, the packs and models folders are in the game's user folder
(Project > Open User Data Folder).

To add your own character, see pack_maker/README.md.

skee.gd        the skee-ball rig and its rules        cage.gd   the net over the lane
ball_physics.gd  every number about the ball        portrait.gd  locker-room light and materials
led_face.gd    light-up faces for character packs (see pack_maker/LED FACES.md)
own_face.gd    the MAKE A FACE screen, for characters with plain skin (see pack_maker/BLANK FACES.md)
