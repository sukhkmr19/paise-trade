# Golden snapshots

Layout regression snapshots of every screen at 1x and 2x text.

Regenerate them on the reference machine (macOS) with:

```bash
flutter test --tags golden --update-goldens
```

Notes:
- CI skips these (`--exclude-tags golden`) because pixel output depends on the host's font rasteriser.
- In headless tests, text styled by Material's theme (the AppBar title and chip labels) is drawn as placeholder blocks. This happens because the test engine does not resolve Material's default font family. On a device it renders normally.
- What these snapshots guard is layout: alignment, overflow, spacing, and the numbers. They caught a real right-alignment regression in the ticket and order rows.
