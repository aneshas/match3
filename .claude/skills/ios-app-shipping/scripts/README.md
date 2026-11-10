# Scripts

Swift sources compile with Command Line Tools: `swiftc -O name.swift -o name`. Copy the
ones you use into the project's `Tools/` and adapt colors, bundle ids and paths.

| Script | Purpose |
|---|---|
| `compose-screenshot.swift` | `compose <out> <w> <h> <capture> "<caption>" [x y w h]`: a store screenshot on a gradient with a caption, opaque PNG; prints the capture's rectangle. Edit the two gradient colors, the disc colors and the text color to the app's theme. |
| `compose-banner.swift` | `banner <out> <w> <h> <capture> <image dir> [seed]`: text-free product-page header/search banner from the app's own art. Edit the image names and the logo name. |
| `preview-clean.swift` | Patches a fixed region of every frame of a recording from clean screenshots (the foldable simulator's camera disc). Edit `region`, the probe pixel and the phase rule. |
| `preview-roundmask.swift` | White rounded rectangle on black for ffmpeg `alphamerge`. |
| `make-preview-from-recording.sh` | `<recording> <out.mp4> <start s> [duration]`: the app preview from a device screen recording: trim, scale and crop to the slot (`SLOT=iphone` 886 x 1920 or `ipad` 1200 x 1600), encode to spec; `MUSIC=` swaps the audio for a loop, `CAPTION=` overlays a line of text for 4 s. This is the compliant pipeline. |
| `preview-caption.swift` | `preview-caption <out.png> <w> <h> "<text>"`: transparent PNG with a shadowed caption for the overlay (Homebrew ffmpeg has no `drawtext`). |
| `make-preview.sh` | The headless pipeline (record, clean, compose on a gradient, encode). Its output was rejected as "framing"; use it only for the recording and cleaning steps, or when a simulator of the slot's aspect ratio exists and the compose step is removed. Needs `UDID`, `BUNDLE_ID`, `APP_PATH`, `MUSIC` and ffmpeg. |
| `sheet.swift` | `sheet <dir> <n>`: contact sheet of `gj_1.png ... gj_n.png` into `sheet.png`. Rename the prefix as needed. |
| `probe.swift` | `probe <png> x y w h`: counts near-black pixels in a rectangle and reports the darkest value. |
| `px.swift` | `px <png> x y [x y ...]`: prints RGB at points, for finding trim moments and states. |
