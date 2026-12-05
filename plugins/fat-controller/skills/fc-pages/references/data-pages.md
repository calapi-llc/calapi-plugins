# Data pages

```json
{"v": 1, "blocks": [
  {"type": "text", "text": "Desk numbers, live from the overnight jobs."},
  {"type": "stat", "id": "pnl", "label": "P&L today", "value": {"vesper": "alice/pnl-today", "decimals": 0}},
  {"type": "stat", "id": "ten-year", "label": "UST 10Y", "value": {"vesper": "alice/ust-10y", "decimals": 3}},
  {"type": "kv", "id": "quote", "title": "Quote", "fields": [
    ["Last", {"vesper": "alice/demo-quote", "field": "last", "decimals": 2}],
    ["Bid", {"vesper": "alice/demo-quote", "field": "bid"}],
    ["Source", "Pricing job, every 5 min"]]},
  {"type": "table", "id": "curve", "title": "Curve", "columns": ["Tenor", "Mid", "Chg"], "rows": [
    ["2Y", {"vesper": "alice/curve", "field": "rows.0.1"}, {"vesper": "alice/curve", "field": "rows.0.2"}],
    ["10Y", {"vesper": "alice/curve", "field": "rows.1.1"}, {"vesper": "alice/curve", "field": "rows.1.2"}]]},
  {"type": "chart", "id": "ten-year-chart", "title": "10Y today", "height": 280, "window": 600,
   "series": [{"vesper": "alice/ust-10y", "label": "10Y", "style": "area", "color": "#f59e0b"}]}
]}
```

## Blocks

| type | Fields | Notes |
|---|---|---|
| `text` | `text` | Free text. |
| `stat` | `label`, `value` | One big number. Consecutive stats share a row - a tile strip. |
| `kv` | `title?`, `fields: [[label, cell], ...]` | Ordered pairs, not a dict. |
| `table` | `title?`, `columns`, `rows: [[cell, ...], ...]` | Each row as long as `columns`. |
| `chart` | `title?`, `series` (1-8), `height` (120-800, default 280), `window` (10-5000 points, default 600) | Live line/area chart. Points build up while the page is open; nothing is stored, so it starts from the latest value. |

Every block may have an `id` (letters, digits, `_`, `-`, up to 40) - its
address for programs and Excel. Unknown keys are rejected, so a typo fails
loudly.

## Cells

A cell is either a literal string or a live reference:

```json
{"vesper": "owner/channel", "field": "path.to.value", "decimals": 2}
```

- `field` (optional) is a dot path into a channel that publishes JSON text;
  numeric segments index arrays (`rows.0.1`). Missing path shows `n/a`. The
  designer suggests paths from the channel's current value.
- `decimals` (0-10, optional) fixes numeric formatting.
- Chart series also take `label`, `color` (`#rrggbb`) and `style`
  (`line` or `area`).

## Feeding a page

Anything that publishes to Vesper feeds a page: a Fat Controller job (fc-jobs
skill), a script, a range published from Excel (fc-vesper-excel skill), or a
Bloomberg stream. To show a whole table from one publish, publish JSON like
`{"rows": [["2Y", "4.12", "-0.03"], ["10Y", "4.31", "-0.01"]]}` and address
cells with `field: "rows.N.M"`.
