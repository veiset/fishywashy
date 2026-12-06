# CLAUDE.md

FishyWashy is a World of Warcraft Classic fishing addon, published on CurseForge and GitHub.

## Testing

`tests/` runs the addon outside the game, in Lua 5.1 with stand-ins for the WoW API. It needs Python and lupa (`pip install lupa`):

```sh
python tests/run.py              # every test
python tests/run.py skill window # only the files with "skill" or "window" in their name
python tests/run.py -v           # also list the tests that pass
```

Run the tests before a release, and add a test for each bug fixed and each feature added. A new test should fail without the change it's for: check that it does.

How it works:

- Each test runs in its own fresh Lua, with the addon loaded from `FishyWashy.toc` and started up as on login. Nothing a test changes reaches another test, so tests need no clean-up.
- `tests/wow_api.lua` holds the stand-ins for the game. Add to it when the addon starts using more of the API. Frames there accept any method, so a misspelt widget method isn't caught: only the game shows that.
- `tests/framework.lua` holds `test(name, fn)` and the checks: `expect_eq` (compares tables by content), `expect_near`, `expect`, `expect_match`, and `expect_text` / `expect_no_text` for what's on screen.

Tests act as the player and the game do, with the helpers in `tests/wow_api.lua`:

- The character: `EquipMainHand(FISHING_POLE)`, `SetBagCount(itemID, n)`, `ApplyBait(bonus, seconds)`, `EatFishingFood(bonus)`, and the tables `SKILL`, `BUFFS`, `BAGS`, `PLAYER`, `CVARS`, `ITEM_TOOLTIPS` and `GEAR_TOOLTIPS`.
- Fishing: `Fish({ { itemID, quantity } })` for a whole cast and catch, `Fish(nil)` for one that catches nothing, or `StartFishing()`, `StopFishing()` and `Loot(items)` for the steps.
- Time: `Wait(seconds)` runs the timers and tickers that come due, in order. `IN_COMBAT = true` for combat.
- The window: `FindText(pattern)`, `FindTexts(pattern)` and `FindButton(label)` find what's visible, as plain text without colour codes; `button:Click()` clicks. `RightClickWorld()` and `BINDINGS` are for the cast keys.
- Saved data: set `FishyWashyDB` and call `Reload()` to log in with it. After `Reload()`, take modules from `ns` again.

## Releasing

1. Run the tests (`python tests/run.py`); they must all pass.
2. Bump `## Version` in `FishyWashy.toc`: a new feature bumps the minor version, a fix the patch version.
3. Add the version's notes at the top of `CHANGELOG.md`, and replace `RELEASE_NOTES.md` with only that version's notes. CurseForge shows `RELEASE_NOTES.md` as the file's changelog.
4. Commit as `Release X.Y.Z: <what's new>`, and tag the commit `vX.Y.Z` (a lightweight tag).
5. Push the branch and the tag in one push:

   ```sh
   git push --atomic origin main vX.Y.Z
   ```

   Never push the release commit on its own first. See CurseForge packaging below.
6. Create the GitHub release, named `FishyWashy X.Y.Z`, with the release notes as its body and the addon zip attached:

   ```sh
   git archive --format=zip --prefix=FishyWashy/ -o FishyWashy-X.Y.Z.zip vX.Y.Z -- . ':!.gitattributes' ':!.gitignore' ':!.pkgmeta' ':!*.md' ':!docs' ':!tests'
   gh release create vX.Y.Z FishyWashy-X.Y.Z.zip --verify-tag --title "FishyWashy X.Y.Z" --notes-file RELEASE_NOTES.md
   ```

   The zip holds a `FishyWashy/` folder with only the addon's files, the same files `.pkgmeta` packages.

## CurseForge packaging

CurseForge packages every push to `main` as an alpha, such as `v1.1.0-2-g113e820-alpha`, and every `vX.Y.Z` tag as a release. `.pkgmeta` leaves the docs and Markdown files out of the package. CurseForge rejects a file whose content duplicates one already uploaded, which means:

- If the release commit reaches `main` before its tag, it's packaged as an alpha first, and the release built from the tag is then rejected as a duplicate. Release-channel users never get the update. This happened with 1.2.0.
- Commits that only change docs or Markdown files make alphas identical to the last build, which are rejected as duplicates. That's harmless.

If a release is rejected as a duplicate of an alpha: edit the approved alpha in CurseForge to be a Release named `vX.Y.Z` with the release notes, ask CurseForge support to approve the release, or release the next patch version.

Add new files that aren't part of the addon, like this one, to the `ignore` list in `.pkgmeta`.
