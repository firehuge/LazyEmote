# LazyEmote

Compact favorite-emote bar and searchable emote browser for **World of Warcraft: Forever** (1.60.1, Interface 16001).

LazyEmote fires official `DoEmote(token)` emotes on a single click. The animation, voice line, and chat text happen immediately. There is no copy-paste step.

## Commands

| Command | What it does |
| --- | --- |
| `/le`, `/lazyemote`, `/emotes` | Show the compact bar and toggle the full emote browser |
| `/le show` | Show the bar and open the browser |
| `/le hide` | Hide the bar and browser |
| `/le toggle` | Show or hide the compact bar |
| `/le lock` | Lock dragging |
| `/le unlock` | Unlock dragging |
| `/le minimap` | Show or hide the minimap button |
| `/le minimap reset` | Restore the default minimap rim position |
| `/le snap` | Snap the bar right above the LazyChat bar |
| `/le reset` | Reset position, lock, and the 10 favorite slots |
| `/le help` | Show command help |

The circular minimap button sits on the minimap rim. Left-click opens or closes the Emote Browser. Right-click shows or hides the 10-favorite compact bar. Drag the button around the rim to reposition it.

## Compact bar

The default view is a dark-navy and gold bar with ten favorite emote slots, the same 452x40 size as the LazyChat bar. Defaults are **Wave**, **Dance**, **Cheer**, **Kiss**, **Hello**, **Bow**, **Laugh**, **Clap**, **Thank**, and **Salute**.

By default the bar snaps right above the LazyChat bar and matches its width. Dragging it detaches it and saves the new position. `/le snap`, `/le reset`, or the **Snap to LC** button in the browser puts it back above LazyChat.

- Left-click a favorite to fire that emote
- Right-click a favorite, then click any emote in the browser to assign that slot
- Click **All** to open or close the full list
- Drag the bar to move it. Position, lock state, and favorites are saved in `LazyEmoteDB`

Hover a favorite to see its slot, such as `Slot 1: Wave (/wave)`.

## Emote browser

The browser anchors above or below the bar and stays on screen. It includes:

- a live search box that filters by name or slash command (`kis`, `dan`, `/wave`)
- category tabs: All, Favorites, Social, Fun & Dance, Friendly, Attitude, Actions & RP
- a scrollable grid of official `DoEmote` tokens

Left-click a tile to fire the emote. Each tile has a numbered box on its right: type **1-10** and press Enter (or click away) to pin that emote to that bar slot. If the emote is already on the bar, the two slots swap. Clear the box to unpin it; the slot is refilled with another emote. Pinned emotes show their slot number in gold and are highlighted.

`/mountspecial` uses the official `MOUNTSPECIAL` token. Follow Me uses the official `FOLLOW` token (`/followme`). Joke uses `JOKE` (`/silly`).

## Token safety

Every entry maps to a real Blizzard `EMOTE*_TOKEN` name. LazyEmote checks the running client and hides any token that client does not register, so later-expansion emotes such as High Five or Facepalm appear only when Forever exposes them.

## Install with WowUp (Auto-Updates)

1. Install [WowUp](https://wowup.io/) and select **World of Warcraft: Forever** in the game-version dropdown.
2. Open **Get Addons** and click **Install from URL**.
3. Paste the **GitHub repository URL**:

```text
https://github.com/firehuge/LazyEmote
```

4. Click **Import**, then **Install**.

Paste the repository URL exactly as shown, **not** a direct `.zip` download link. A repository URL makes WowUp use its **GitHub** provider, which checks this repo's GitHub Releases and offers updates automatically whenever a new `LazyEmote-<version>-forever.zip` release is published. A direct `.zip` link makes WowUp use its **Zip** provider, which never auto-updates.

Each release attaches one asset, `LazyEmote-<version>-forever.zip`, with the `LazyEmote/` folder at the root of the zip (same layout as AgarthaHall's releases).

## Manual install

1. Download `LazyEmote-<version>-forever.zip` from [GitHub Releases](https://github.com/firehuge/LazyEmote/releases).
2. Extract it so the folder is:

```text
World of Warcraft/_forever_/Interface/AddOns/LazyEmote/LazyEmote.toc
```

3. Enable **LazyEmote** on the character AddOns list (fully restart the game if the folder is new).

Do not use GitHub's automatic "Source code" archives; use the `LazyEmote-<version>-forever.zip` release asset.

## Maintainer: releases

- `scripts/package.sh v<version>` builds `dist/LazyEmote-<version>-forever.zip`.
- Releases are published manually for now: run `scripts/package.sh v<version>`, then `gh release create v<version> dist/LazyEmote-<version>-forever.zip`. A GitHub Actions workflow (`.github/workflows/release.yml`) that auto-releases on pushes to `main` and `v*` tags is ready but not yet committed, because it needs a token with the `workflow` scope.
