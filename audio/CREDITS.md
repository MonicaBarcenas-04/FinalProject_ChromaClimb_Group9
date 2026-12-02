# Audio credits

Replace the generated WAV placeholders with final audio and update the author, source, and license for each file.

`AudioManager` uses Toymaker's Workshop for menu music and Following the Stream for gameplay music.

| File | Use | Author | Source | License |
|---|---|---|---|---|
| `music/menu_theme.ogg` (placeholder: `music/menu_theme.wav`) | Legacy menu placeholder; no longer used | Generated placeholder | Synthesized for Chroma-Climb | Placeholder |
| `Toymaker's Workshop` | Main Menu | To be added | Artist/source metadata not present | To be added |
| `music/gameplay_theme.ogg` (placeholder: `music/gameplay_theme.wav`) | Legacy gameplay placeholder; no longer used | Generated placeholder | Synthesized for Chroma-Climb | Placeholder |
| `Following the Stream.mp3` | Training, Floors 1–5 | To be added | Artist/source metadata not present | To be added |
| `sfx/hover.wav` | Button hover and keyboard/gamepad focus | Generated placeholder | Synthesized for Chroma-Climb | Placeholder; fill in for final sound |
| `sfx/click.wav` | Button press | Generated placeholder | Synthesized for Chroma-Climb | Placeholder; fill in for final sound |
| `sfx/back.wav` | Back, Main Menu, Cancel, and close actions | Generated placeholder | Synthesized for Chroma-Climb | Placeholder; fill in for final sound |
| `sfx/purchase.wav` | Successful purchase and equip | Generated placeholder | Synthesized for Chroma-Climb | Placeholder; fill in for final sound |

Music streams are looped by `AudioManager` at runtime. OGG replacements are also configured to loop when loaded.
