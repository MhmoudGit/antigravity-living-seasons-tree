# Living Seasons Tree — Live Clock-Synced Theme for Antigravity

[![Living Seasons Tree — 24-Hour Day Cycle Demo](assets/preview-day-cycle.webp)](https://github.com/MhmoudGit/antigravity-living-seasons-tree/releases/download/v1.0.0/living-seasons-day-cycle-1080p.mp4)

> **Full 24-hour cycle demo:** Download [1080p HD MP4 (16.6 MB)](https://github.com/MhmoudGit/antigravity-living-seasons-tree/releases/download/v1.0.0/living-seasons-day-cycle-1080p.mp4) · [720p Web MP4 (2.7 MB)](https://github.com/MhmoudGit/antigravity-living-seasons-tree/releases/download/v1.0.0/living-seasons-day-cycle-720p.mp4)

An **All-Day Dark Atmospheric** theme plugin for [Google Antigravity](https://antigravity.google) featuring a realistic ancient oak tree that evolves continuously with your laptop's local clock:

- **Dawn (04:30 – 06:30):** Winter frost melts as rose-gold mist rises and tender spring buds unfurl.
- **Morning (06:30 – 10:30):** Full lush emerald-green canopy with warm morning light motes on a deep forest-slate dark UI (`#0c1511`).
- **Midday & Afternoon (10:30 – 16:30):** Foliage shifts into golden amber, burnt orange, and crimson while animated oak and maple leaves detach and flutter down across a warm cedar dark UI (`#16110e`).
- **Late Autumn Dusk (16:30 – 19:00):** Thinning russet branches against twilight violet-amber as the last leaves drift away.
- **Winter Night (19:00 – 04:30):** Mostly bare frost-dusted branches with only a few sparse clinging leaves under a starry moonlit sky and gently falling snow on a deep midnight-indigo dark UI (`#0b101b`).

---

## Seasonal Preview

All 5 stages are pixel-aligned from the same tree so the trunk, branches, and hillside stay rock-solid while your background sync smoothly blends between them every 15 minutes — layered with native CSS `@keyframes` animations for falling leaves, snowfall, twinkling stars, and morning light motes.

| Spring Dawn | Full Green Morning |
| :---: | :---: |
| ![Spring Dawn](assets/stages/dawn.jpg) | ![Full Green Morning](assets/stages/morning.jpg) |

| Autumn Midday (Falling Leaves) | Late Autumn Dusk | Winter Night |
| :---: | :---: | :---: |
| ![Autumn Midday](assets/stages/autumn.jpg) | ![Late Autumn Dusk](assets/stages/dusk.jpg) | ![Winter Night](assets/stages/winter.jpg) |

---

## Quick Install

### Windows (PowerShell — 1-command install + silent 15-min auto-sync)

```powershell
irm https://raw.githubusercontent.com/MhmoudGit/antigravity-living-seasons-tree/main/install.ps1 | iex
```

Or clone first:

```powershell
git clone https://github.com/MhmoudGit/antigravity-living-seasons-tree.git
cd antigravity-living-seasons-tree
.\install.ps1
```

This copies the plugin to `%USERPROFILE%\.gemini\config\plugins\living-seasons-tree`, syncs the live theme to your local clock, and registers a silent Windows Scheduled Task (`AntigravityLivingSeasonsThemeSync`) that runs every 15 minutes and at logon (zero terminal popup). Pass `-NoSchedule` to skip the scheduled task.

### macOS & Linux

```bash
git clone https://github.com/MhmoudGit/antigravity-living-seasons-tree.git
cd antigravity-living-seasons-tree
chmod +x install.sh && ./install.sh
```

*(Install Pillow with `pip install pillow` for smooth pixel-blended animated SVGs between stages; without Pillow, the Python sync script still runs with zero dependencies using the nearest seasonal stage.)*

---

## Apply in Antigravity

1. Open **Settings → Appearance → Preset** (or open the **Living Seasons Tree** plugin under **Customizations / Plugins**).
2. Select **`Living Seasons (Live)`** (under Dark mode) and click **Apply**.
3. Open **New chat** (Home) or any conversation to see both the Home and Chat wallpapers.

Also included in the same plugin are 3 static presets if you ever want to pin a single season:
- `Living Seasons — Morning`
- `Living Seasons — Autumn`
- `Living Seasons — Winter Night`

---

## Preview Any Hour Manually

Want to see Autumn Midday (`13.5`) or Winter Night (`23.0`) right now on the Live theme?

**Windows:**
```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.gemini\config\plugins\living-seasons-tree\scripts\sync-living-tree.ps1" -Hour 13.5
```

**macOS / Linux:**
```bash
python3 ~/.gemini/config/plugins/living-seasons-tree/scripts/sync-living-tree.py --hour 13.5
```

Run the same command without `-Hour` / `--hour` to snap back to your current local clock.

---

## Uninstall

**Windows:**
```powershell
.\uninstall.ps1
```
*(Or manually: `Unregister-ScheduledTask -TaskName "AntigravityLivingSeasonsThemeSync" -Confirm:$false` and delete `%USERPROFILE%\.gemini\config\plugins\living-seasons-tree`.)*

**macOS / Linux:**
```bash
./uninstall.sh
```

## License

[MIT](LICENSE)
