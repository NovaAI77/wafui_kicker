# Making a character pack for Waifu Strikers

A pack is one `.zip` file that adds one new character to the game. You don't need Godot, and you don't rebuild the game.

`Make Character Pack.bat` builds the zip for you on Windows. It asks a few questions and opens normal file pickers.

## What you need

| File | Needed? | What it is |
|---|---|---|
| Player model | Yes | The character who plays on the lanes. `.fbx` or `.glb`, with a Mixamo-style rig and the textures inside the file |
| Locker room model | No | The figure in the locker room, waist-up or full body. No rig needed. Without one, the game uses the player model |
| More locker room poses | No | Up to 7 more, so 8 in total |
| 3D props | No | Up to 6 objects that sit beside the character in the locker room |
| Gallery pictures | No | One folder of `.png`, `.jpg` or `.webp` pictures |

**About the rig:** the bones must have the usual Mixamo names, such as `mixamorig:Hips`. Your existing kick, walk and celebration moves then work on the new character without any extra animation files.

## Make the pack

1. Download `Make Character Pack.bat`. On GitHub, open the file and press the **Download raw file** button.
2. Put it anywhere you like. If it sits next to the game's `.exe`, the finished pack goes straight into the game's `packs` folder.
3. Double-click it. If Windows shows a blue "protected your PC" box, press **More info**, then **Run anyway**.
4. Type the character's name, 14 letters or fewer. "Alley" is taken.
5. Pick the player model.
6. Pick the locker room model, or press **Cancel** to skip it.
7. Answer `y` or `n` for extra poses and props.
8. Pick the gallery folder, or press **Cancel** to skip it.
9. Pick the ball colors. **Cancel** keeps the color shown.
10. Choose whether the character gets their own pin colors. `n` keeps the normal pink and blue pins.
11. Choose the kind of face. `1` is normal. `2` is plain skin, so the player makes a face in the game: see [BLANK FACES.md](BLANK%20FACES.md). `3` is a light-up face: see [LED FACES.md](LED%20FACES.md).

You get a file named after the character, for example `rei.zip`.

## Add it to the game

- **If the zip is already in the `packs` folder:** restart the game.
- **If it's anywhere else:** in the game, open **SETTINGS**, press **ADD PACK** and choose the zip. The game checks it and copies it in.

To take a character out, open **SETTINGS** and press **REMOVE** next to the name. The zip goes to the Recycle Bin.

## If something goes wrong

| Message | What to do |
|---|---|
| No Mixamo-style bones found | The model has no rig, or its bones have other names. Rig it again with Mixamo-style bones |
| There is already a character called ... | Rename the zip, or remove the old pack first |
| There is no player.fbx or player.glb inside | The zip was made by hand and the player model has the wrong name. See below |
| It could not be read | Export the model again as `.glb` or `.fbx` with the textures inside |

## Making the zip by hand (Mac, Linux, or no script)

Zip these files together, using exactly these names:

```
player.fbx        needed (.glb works too)
locker.glb        the locker room model
locker2.glb       more poses, up to locker8
prop1.glb         props, up to prop6
gallery/          a folder of pictures
pack.json         name and colors
```

The zip's own name is the character's ID, so use only letters, numbers and `_`.

Example `pack.json`:

```json
{
  "name": "Rei",
  "ball": ["#0a38b3", "#030414", "#8cd9ff"],
  "pins": ["#ffffff", "#0a38b3", "#8cd9ff", "#e69e12"]
}
```

- `ball`: panels, lines, shine
- `pins`: body, panels, stripe, crown (leave this line out for the normal pins)

## Before you share or sell a pack

Only include models and pictures you have the right to use, with no real brand logos on them.
