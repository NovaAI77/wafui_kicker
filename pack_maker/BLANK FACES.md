# Making a "make your own face" character

This is a character with plain skin where the face should be. In the locker room, press **FACE** and give them one. The face blinks, looks around and reacts to the game.

`blank.zip` is a ready-made one to start with. Add it with **SETTINGS**, **ADD PACK**. The game needs patch 29 or newer.

## Make a face in the game

1. In the locker room, press **FACE**. If you're on another character, it goes to your blank one.
2. Use the four tabs: **EYES**, **FACE** (with skin color), **MAKEUP** and **EXTRAS** (glasses and face paint). **RANDOM** gives you ideas.
3. Press **TRY MOODS** to see happy, sad, star eyes and the rest. Each character keeps four **SAVED FACES**. The one you leave on is the one that plays.
4. Press **DONE**. The face is saved, and used on the lanes too.

## Make your own blank character

### 1. Make the picture

Paste this into your image maker, and change the hair, outfit and colors:

```
Full body character sheet of an original adult soccer player, front view, A-pose, arms slightly away from the body, fingers apart, legs apart. The face is completely blank: smooth, plain, even skin like a mannequin, with no eyes, no eyebrows, no nose, no mouth, no lines and no shading, blending smoothly into the forehead, cheeks, ears and neck. The whole face is visible, with the hair pulled back so nothing covers it. Short brown hair, green and white soccer jersey, white shorts, green knee socks, black soccer shoes. No logos, no brand marks, no stripes on the shoulders or legs, no text. Clean stylized cartoon 3D game character, flat even lighting, plain light gray background.
```

What makes it work:

- **One even skin color** across the whole face.
- **Smooth.** No nose bump, eye sockets or lips. The game draws those.
- **Hair, hat and glasses in a different color** from the skin, and not over the face.

### 2. Turn it into a 3D model

Make it in Meshy with textures on, then rig it with Mixamo-style bones, the same as any player model. You only need the player model. It is used in the locker room as well, so the face is the same everywhere.

### 3. Make the pack

Run `Make Character Pack.bat`. When it asks about the face, answer `2` for plain skin.

**To ship a character with a face already made:** make the face in the game, press **COPY**, and paste what it gives you into `pack.json` inside the zip:

```json
{
  "name": "Earl",
  "ball": ["#2f9a62", "#1a120b", "#fff0c8"],
  "face": "blank",
  "look": {"eyes": 5, "brows": 3, "hair": 4, "mouth": 3, "beard": 4}
}
```

Players can still change it. Their own version wins.

## If something looks wrong

| What you see | What to do |
|---|---|
| FACE goes to a different character | The pack was not made with plain skin chosen. `pack.json` needs `"face": "blank"` |
| The face is on the hat, hair or shirt | Add the skin color to `pack.json`, for example `"skin": "#fddfd4"`. Pick it from the model's texture |
| The face is too high, low or wide | Use **UP / DOWN**, **SIZE** and **APART** |
| Old eyes or a mouth show through | They are painted on the model. Paint over them with the skin color in the texture |
