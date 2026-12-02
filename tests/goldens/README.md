# The goldens

Each `<test>.hash` is the SHA-256 of one offline render, the same on every leg (decision 27). The tests read them through
`std::asset` and never write one: a render that differs, or has none, fails and prints `golden-hash <test> <hash>`.
`tools/update-goldens.sh`, run on purpose, writes those lines here, and the change is reviewed in its diff.

emscripten's packager refuses an empty assets folder, so this file also keeps the folder present.
