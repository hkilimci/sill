**The fork on upstream main at 9dc74e8, with upstream's key row in place of its own (2026-12-28, branch `merge/upstream-main-2`).**

**How.** Made from upstream main, not from the fork's: `wake-on-lan` and `codex/ipad-menu-bar` merged in, then the fork's other work
carried over by hand, then the fork's main joined as a parent with its tree left out. So nothing of the old shortcuts comes back
through a merge that finds no conflict.

**Kept.** Menu Bar (kinds 52 and 53), Wake Mac, the Android client (`clients/`), Portrait Trackpad, Keep Screen On, Aa at 1× at the
start of a session.

**Gone, for upstream's.** The fork's key row (Copy, Paste and Select All among its keys), its Shortcuts button and panel in
landscape, the row above the keyboard there and the picture's room above it. Upstream's row is on the upright screen alone; Settings,
Bar and Keys sets it up. Sill for Mac's words are upstream's too ("iPhone or iPad", not "device"): its sentences are translated now.

**Changed on the way.**
- Portrait Trackpad and Keep Screen On are in the search of Settings and can be Favorites, as every setting there. Their
  sentences, and Menu Bar's, are in the String Catalog, in English alone.
- Keep Screen On goes through `DeviceIdleTimer`, the one place that holds auto-lock off. Before, that timer gave auto-lock back after
  its ten minutes without use, whatever the switch said.
- The tour's keys card has the key row alone while Portrait Trackpad is off.
- `clients/core`'s message samples know kinds 66 and 67. The Android client itself has neither.

**Found by the checks after the merge.** Menu Bar met three of upstream's newer rules, none of them a conflict git shows:
- Sill is never asked about itself (2026-12-27-sill-never-itself.md). Listing the menu bar items asked every running app, Sill
  among them. `MenuBarExtraReader` goes through `AppElement` and `OwnApp` now; Sill's own item is not listed.
- A Menu Bar request that does not decode is counted (`LostInputs`, undecodable).
- display-wake counts 54 kinds: both sides had raised it to 52.

**Verified.** `Tests/checks/run-all.sh`: 238 of 240 checks pass, those the finds above touched run again after their fix.
`device-files` and `device-keys` fail on this Mac, as they do on upstream main without this branch. The mutants of `own-app`
(37 of 37) are caught. The Swift files parse.

**Upstream again, at 4bb0e6e (2026-12-29).** 346 commits, ten files in conflict, each kept with both sides' work.
- Laptop Keyboard is on iPads now and stands in the trackpad's room. With Portrait Trackpad off that room comes back while the
  keyboard is up (`padStands`), and the tour's card for it is the same as with the switch on.
- The tour's keys card is upstream's new one; with Portrait Trackpad off it leaves out the trackpad's row alone.
- Menu Bar stays the fork's own: upstream has only its numbers, held for #486.
- own-field-keys knows 16 text fields: Set Up Wake-on-LAN's two are in an alert, as the three before them.
- `Tests/checks/run-all.sh`: 251 of 254 checks pass, own-field-keys run again after that. `device-files`, `device-keys` and
  `sync-notices` fail on this Mac, in the same lines as on upstream main at 4bb0e6e by itself.

**Built (2026-12-29).** `swift build -c release`, the iOS app for the Simulator in Debug and Release, and Android in debug and
release with its lint and tests (core 90, android 24; `SILL_TEST_OPENSSL` set to Homebrew's, for macOS's own LibreSSL fails two).
The build found one fault no check had: `StreamScreen` had two `body`s, the screen itself is `streamContent` again.

**Not verified.** Nothing ran on a device.
