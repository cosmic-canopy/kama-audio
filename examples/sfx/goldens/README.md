# The golden

`sfx.hash` is the SHA-256 of the scene's offline render, each cue made at its scripted frame, the same on every leg
(AGENTS.audio.md decision 27). The harness reads it through `std::asset` and never writes it: a render that differs, or
has none, fails and prints `golden-hash sfx <hash>`. `tools/update-goldens.sh`, run on purpose, writes it, and the
change is reviewed in its diff.

emscripten's packager refuses an empty assets folder, so this file also keeps the folder present.
