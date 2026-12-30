# Making a light-up (LED) face character

The game finds a smooth, plain black face on your model and puts a 32 x 32 sheet of lights on it. The face blinks, looks around, scrolls words and reacts to the game by itself. You only make the model.

## 1. Make the picture

Paste this into your image maker, and change the hair, outfit and colors to what you want:

```
Full body character sheet of an original adult soccer player, front view, A-pose, arms slightly away from the body, fingers apart, legs apart. The face is a completely smooth, plain, solid black glossy oval panel with no eyes, no nose, no mouth, no markings and no reflections. The black panel is fully visible, not covered by hair, and has a clear edge of light skin or light hair all the way around it. White hair with bright blue tips in a high ponytail, black headphones that do not touch the face panel, black and blue soccer jersey and shorts with thin blue trim, blue knee socks, black and white soccer shoes. No logos, no brand marks, no stripes on the shoulders or legs, no text. Clean stylized cartoon 3D game character, flat even lighting, plain light gray background.
```

For the locker room model, use the same words but swap the first sentence for: `Realistic waist-up figure of the same original adult soccer player, one hand on the hip, facing straight forward.`

What makes the face work:

- **Plain black.** Darker than `#282828` everywhere, with no shine painted on.
- **Smooth.** No nose, eye sockets or lips.
- **Facing forward**, with nothing in front of it.
- **Not touching other black parts.** Black hair, a black hood or a black collar joined to the face can confuse it. Leave a rim of another color.

## 2. Turn it into a 3D model

1. Make the model from the picture in Meshy, with textures on.
2. Look at the face. If it has bumps or painted shine, make it again. It is quicker than fixing it.
3. Rig the player model with Mixamo-style bones. The locker room model needs no rig.
4. Export with the textures inside the file. Use 4K textures or smaller. 8K is very heavy.

## 3. Make the pack

Run `Make Character Pack.bat`. Everything up to step 5 is the same as any character. Then:

| It asks | What to answer |
|---|---|
| Is the face plain black, for the lights to go on? | `y` |
| Face lights / Hearts and cheeks / Star eyes | Pick the light colors. **Cancel** keeps the one shown |
| Should one color on the clothes or hair glow too? | `y`, then pick that color as it looks on the model. It glows, and changes with the mood |
| Do you have your own face pictures? | `n`, unless you made some (see below) |

In the game: **SETTINGS**, **ADD PACK**, choose the zip. The game needs patch 27 or newer.

## Your own faces (optional)

Draw a picture 32 x 32 pixels, on black. Black means the light is off. Save it as a `.png` with one of these names, and it replaces that mood:

| Name | When it shows |
|---|---|
| `face_calm.png` | Locker room, most of the time |
| `face_happy.png` | Good shots, and when the character is chosen |
| `face_wink.png` | Perfect kicks |
| `face_cat.png` | After the final score |
| `face_music.png` | Dancing |
| `face_love.png`, `face_stars.png` | Strikes and 100 point holes |
| `face_ready.png`, `face_focus.png` | Aiming, and holding for power |
| `face_kick.png`, `face_watch.png` | Kicking, and watching the ball |
| `face_sad.png` | A miss |
| `face_ouch.png`, `face_dizzy.png` | Knocked over |
| `face_sleepy.png` | The quiet pond maps |

Put them in one folder and pick that folder when the pack maker asks.

**Finer glow:** instead of one color, add `glow_player.png` and `glow_locker.png` to the same folder. Each is a copy of the model's color texture painted black, with white where it should glow and gray for a softer glow.

## If something looks wrong

| What you see | What to do |
|---|---|
| The face stays blank | The black is too light, or it has bumps. Darken the face in the texture to pure black |
| The lights are on the shirt or hair | Black clothes or hair join onto the face. Give the face a rim of another color |
| The face sits crooked on the locker room model | Add `"face_fit": [0, 0, 1, 0]` to `pack.json` inside the zip: move right, move up, size, tilt in degrees. Try `0.1` steps for the first two |
| The wrong parts glow | Pick the color again, straight from the model's texture |

The matching part of `pack.json`, if you make the zip by hand:

```json
{
  "name": "Spark",
  "ball": ["#1552d8", "#05070f", "#7fe3ff"],
  "face": "led",
  "face_colors": ["#4fd0ff", "#ff3d8b", "#ffb726"],
  "glow": "#1552d8"
}
```

`"face": "none"` turns the lights off for a character with a black mask that should stay a mask.
