# Bug report draft: `pbir validate` and `pbir bpa` read grouped visuals' offsets as page positions

Status: draft for the `pbir` CLI maintainers, not filed. Found on 2026-12-10 while grouping the three panels of the
Executive summary (`tools/build_report.sh`); the groups were then removed from the report.

## Environment

- `pbir` 0.9.33
- Power BI Desktop 2.159.1231.0 (Microsoft Store build), Windows 11
- A PBIR report (thick report, PBIP)

## Steps to reproduce

1. On a page of 1280 x 720, add three visuals in one panel, for example a shape at (24, 184, 400, 72) and two new cards at
   (24, 256, 400, 56) and (24, 320, 128, 56), plus a button elsewhere on the page at (24, 96, 96, 32).
2. `pbir visuals group "<Report>/<Page>.Page" --create "Panel 1"`. The group container is written at
   x 20, y 20, 200 x 200, `groupMode` ScaleMode.
3. `pbir visuals group "<Report>/<Page>.Page/<group>.Visual" --add "<member>.Visual"` for each of the three visuals.
4. Reload the report in Desktop (`pbir desktop refresh`) and capture the page.
5. Set the group to the panel's box (`pbir visuals position <group> --x 24 --y 184 --width 400 --height 192`) and each
   member to its offset from the group's corner (for example the first card to x 0, y 72). Reload and capture again.
6. Run `pbir validate "<Report>" --qa` and `pbir bpa run "<Report>"`.

## Expected

- `pbir visuals group --add` keeps each member where it is on the page, and sets the group's box to the members' bounds.
- `pbir validate --qa` and `pbir bpa run` compute a grouped member's page position as the group's corner plus the member's
  offset, so a page with no overlap on the canvas reports no overlap, and the grid check sees the page positions.

## Actual

- After step 3 the group stays at 20, 20 (200 x 200), and Desktop draws every member moved by the group's corner: members
  are drawn relative to the group's top left corner, not at their page positions. With the group moved to (24, 184) and
  the members left at their page positions, Desktop drew them 24 px right and 184 px down (panel 3 left the canvas).
- After step 5 Desktop draws the page as intended: nothing overlaps, and the three panels' left edges and callout
  baselines line up (measured on the capture).
- `pbir validate --qa` on that page: 45 pairs of `VISUAL_OVERLAP`, for example "Visuals overlap: nav_01 (actionButton) and
  p1_variance (cardVisual)". `nav_01` is at (24, 96, 96, 32) on the page and `p1_variance` is at (24, 256, 400, 56) on the
  page (offset 0, 72 in a group at 24, 184), so they do not overlap; the validator compared the offset (0, 72) with the
  button's page position. `pbir bpa run` reports one `PBIR_VISUAL_OVERLAP` for the page.
- `visuals group --list` prints a table even with `--output-format json`, so a script cannot read the generated group
  name; I found it as the visual id that was new after `--create`.

## Impact

A design standard that relies on `pbir validate --qa` reporting no overlap (grid and focus checks) cannot use grouped
visuals. Desktop draws a member at its offset from the group's corner, so I expect a group made by hand in Desktop to be
stored the same way; I did not test that.

## Workaround

Do not group visuals. Panels are aligned by their page positions alone.
