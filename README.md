# BagValue

[![CI](https://github.com/ckpei7ka/BagValue/actions/workflows/ci.yml/badge.svg)](https://github.com/ckpei7ka/BagValue/actions/workflows/ci.yml) [![Release](https://img.shields.io/github/v/release/ckpei7ka/BagValue)](https://github.com/ckpei7ka/BagValue/releases/latest)

A standalone, movable window with four numbers:

1. **Carried money** — the copper on the character right now.
2. **Vendor value** — what a vendor pays for every item in every bag (backpack, bag slots, reagent bag), stacks multiplied by their count.
3. **Auction value** — what the auctionable items in those bags are worth according to a **configurable price source**: TSM, Auctionator, Auctinator, Auctioneer, AHDB, Wowecon, the generic `GetAuctionBuyout` API, or your own Lua function.
4. **Junk value** — what a vendor pays for the items that carry a junk mark, read from the bag addon that puts the mark there (see [Junk value](#junk-value)).

Auction value only counts items the auction house would accept: soulbound items are skipped, and stacks count for their full quantity.

Built for **World of Warcraft: Forever** — client `1.60.1`, TOC `## Interface: 16001`, game type `camelot`, project ID `18`.

## Install

1. Close the game.
2. Copy the `BagValue` folder into:

   ```
   World of Warcraft\_forever_\Interface\AddOns\BagValue
   ```

3. Start the game and enable the addon in the AddOns list.

Prefer the packaged zip from [Releases](https://github.com/ckpei7ka/BagValue/releases/latest): unpack `BagValue-<version>.zip` so that the `BagValue` folder ends up directly in `Interface\AddOns`. The CurseForge/App installer places it in the same `_forever_` folder. Do not install the Retail build into `_retail_`.

## Use

- The window is a standalone frame: it shows up at login, stays open while you play, and is **not** tied to the AddOns options panel — closing the game options does not close BagValue.
- `/bagvalue` toggles the window. Drag the frame by its body to move it; the position is saved.
- Drag any of the **four corners** to resize it diagonally. The size is saved, and the rows and labels re-flow with the frame; it can shrink to 180x120, and the text size can be fitted by hand in the settings.
- The **collapse button** (top right, left of the close button) rolls the window up to a title bar and back. A collapsed window remembers its expanded size.
- The **close button** hides the window; it comes back with `/bagvalue` or at the next login. "Keep the window open (show it at login)" in the settings controls the login behaviour.
- The **settings** hold the price source, the window style (Classic, Minimal, Compact, Parchment, Arcane), the opacity slider, a text size slider (8-20 pt, or "style default") and a **Show row captions** switch. `/bagvalue source <id>`, `/bagvalue style <name>`, `/bagvalue opacity <percent>`, `/bagvalue fontsize <0|8-20>` and `/bagvalue labels [on|off]` do the same from the chat.
- The header shows the last scan as "Last price update: HH:MM:SS"; it stays visible when the window is collapsed and hides itself in a very short window. Hover the title to see the item/stack/priced/bound breakdown of the last scan plus the junk count, junk stacks and where the junk marks come from. The four rows are Money / Vendor / Auction / Junk, each with its own icon (gold coin, heap of coins, scroll, bone) so they stay distinguishable even with the captions switched off; values are flush right, captions flush left, and hovering an icon shows its name, amount and a one-line explanation. The footer keeps only the Refresh button.
- **Refresh** re-reads the bags. The window also refreshes itself on bag changes, money changes and at the merchant.
- Settings open from the game's AddOns options (`/bagvalue options`); "Reset window size and position" restores the default layout.

### Junk value

The fourth line shows what a vendor would pay for the items in the bags that carry a junk mark, in the same coin format as the other rows; how many items and stacks that is stays on the title tooltip. Forever's client has no junk API — `C_Item` and `C_Container` expose no function that reads or writes a mark, and the default bags mark nothing — so the marks always come from a bag addon. BagValue only reads them, and asks whichever addon is installed:

| Installed addon | What is asked | What counts |
| --- | --- | --- |
| EllesmereUI Bags | `EUI_CategoryManager:IsJunk(itemID, quality)` | Grey items (except quest items) plus everything marked with its Junk Marker, minus items assigned to another category. Only asked while the marker itself is enabled. |
| Dejunk | `DejunkApi:IsJunk(bag, slot)` | Dejunk's own filter: quality, user lists, TSM groups, ... |
| neither | — | Poor-quality items (grey), so the value is never misleading: the tooltip says the source fell back to quality. |

EllesmereUI Bags wins when both addons are installed, because that is the bags window whose junk coins the player actually sees. Marking or unmarking an item, or switching the Junk Marker off, rescans the window within a moment. Nothing in this path is a dependency: a missing or changed addon simply falls through to the next check.

### Price sources

| Source | Notes |
| --- | --- |
| `auto` | First detected source that has a price for the item: TSM → Auctionator → Auctinator → Auctioneer → AHDB → Wowecon → `GetAuctionBuyout` → custom function. |
| `tsm` | TradeSkillMaster `TSM_API`. Uses the cheaper of `DBMinBuyout` and `DBMarket`. Requires a TSM auction scan for your realm. |
| `auctionator` | `Auctionator.API.v1`, by item link then item ID. Requires an Auctionator scan. |
| `auctinator` | Best effort. Auctinator has no public API; BagValue probes its table/API and its saved price table. Prefer a custom function if you know the exact function. |
| `auctioneer` | `AucAdvanced.API` market-value calls. |
| `ahdb` | The `AuctionDB` (AHDB) saved price history. Experimental — use only if you rely on AHDB. |
| `wowecon` | `Wowecon.API.GetAuctionPrice_ByLink`. |
| `generic` | The global `GetAuctionBuyout(link)` API shipped by Tekkub-style price libraries. |
| `custom` | Your own global Lua function, set in settings: `fn(itemLink, itemID)` must return copper. |
| `vendor` | No auction price at all; the third number shows `—`. |

Every source is feature-detected and called through `pcall`, so a missing or changed addon can never break the window.

### Custom price function

If your auction scanner has no public API, put the name of a global function in the settings. BagValue calls:

```lua
MyScanner_GetPrice(itemLink, itemID) -- must return copper, or nil
```

No `loadstring` is used; only an already-defined global function can be called.

## Commands

| Command | What it does |
| --- | --- |
| `/bagvalue` | Show or hide the window |
| `/bagvalue collapse` | Collapse or expand the window |
| `/bagvalue reset-window` | Reset the window size, position and collapsed state |
| `/bagvalue refresh` | Rescan the bags now |
| `/bagvalue source` | List sources, `*` marks the active one |
| `/bagvalue source tsm` | Switch the price source |
| `/bagvalue style` | List window styles, `*` marks the active one |
| `/bagvalue style minimal` | Switch the window style |
| `/bagvalue opacity` | Print the current window opacity |
| `/bagvalue opacity 70` | Set the window opacity to 70% |
| `/bagvalue labels` | Print the row-caption state; `labels off` hides the words |
| `/bagvalue options` | Open the settings panel |
| `/bagvalue debug` | Toggle debug output |
| `/bagvalue reset` | Reset saved settings |
| `/bagvalue help` | Print the command list |

## Forever-specific notes

- Lua is **5.1** — no `goto`, no `//`, no bitwise operators.
- Combat values can be **secret**: all arithmetic is gated behind `issecretvalue()`; missing numbers render as `—`.
- Item data is not always loaded right after login: BagValue asks the client to load it and retries the scan a few times.
- Realm functions can return an empty string on Forever; saved data uses a fallback key.
- The addon targets the Mainline API family (`C_Container`, `C_Item`), with legacy fallbacks.
- There is no client junk API; junk marks are read from EllesmereUI Bags or Dejunk (see [Junk value](#junk-value)), with poor quality as the fallback.

See [`docs/FOREVER.md`](docs/FOREVER.md) for the platform checklist.

## Development

Requirements: Lua 5.1, Python 3.11+ (validation only), Git.

```bash
python tools/validate.py     # TOC + file + Lua 5.1 sanity checks
python tools/package.py      # build dist/BagValue-<version>.zip
```

The pipeline that generated this repository lives in `wow-addon-factory`; it also runs an independent audit (`addon-auditor`, profile `forever`) before release.

## Release

Every release is a tag: `0.2.0`, `0.2.1`, `1.0.0` (a leading `v` is accepted). The tag must equal `## Version` in `BagValue.toc`.

```bash
git tag 1.2.0
git push origin 1.2.0
```

`.github/workflows/release.yml` then:

- runs `tools/validate.py` (TOC `16001`, listed files, Lua 5.1 hazards),
- builds `dist/BagValue-<version>.zip` with `tools/package.py`,
- fails if the tag and the TOC version differ, or if the zip does not have a single `BagValue/` root with `## Interface: 16001`,
- publishes a GitHub release with the zip and its `.sha256` attached.

`.github/workflows/ci.yml` runs the same checks on every push and pull request and keeps the zip as a build artifact.

### CurseForge automatic packaging

CurseForge packages this repository itself through its repository webhook — no API token in CI and no zip upload:

1. Create the project on CurseForge and copy the project ID from *About This Project*.
2. Generate a token at <https://www.curseforge.com/account/api-tokens> (name it `Webhooks`).
3. In GitHub: **Settings → Webhooks → Add webhook**, payload URL
   `https://www.curseforge.com/api/projects/<projectID>/package?token=<token>`,
   content type `application/json`, SSL verification on, events: push.
4. Push a tag. `.pkgmeta` (`package-as: BagValue`) defines the packaged folder; dotfiles and `.pkgmeta` are dropped automatically. A tag without `alpha`/`beta` in its name is published as a Release file.

The first file of a new CurseForge project still has to pass the usual project moderation.

## License

MIT — see [LICENSE](LICENSE).
