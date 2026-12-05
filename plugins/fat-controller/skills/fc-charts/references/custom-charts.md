# Custom charts in an HTML page

An HTML page (fc-pages skill) can load Lightweight Charts from jsDelivr and
draw anything: candles from your own OHLC data, signal markers, several panes.
Fat Controller streams the page's Vesper channels in through `fc.subscribe`.

Page definition:

```json
{"mnemonic": "BTCSIG", "title": "BTC with signals", "kind": "html", "visibility": "org",
 "definition": {"channels": ["alice/btc-bar", "alice/tv-signals"], "html": "<see below>"}}
```

HTML (as the `html` string):

```html
<div id="c" style="height:420px"></div>
<script src="https://cdn.jsdelivr.net/npm/lightweight-charts@5.2.1/dist/lightweight-charts.standalone.production.js"></script>
<script>
  var chart = LightweightCharts.createChart(document.getElementById("c"), { autoSize: true });
  var candles = chart.addSeries(LightweightCharts.CandlestickSeries);
  var markers = LightweightCharts.createSeriesMarkers(candles, []);
  var marks = [];

  fc.onTheme(function (t) {
    chart.applyOptions({ layout: { background: { color: t.tokens["fc-bg"] }, textColor: t.tokens["fc-text-body"] } });
  });

  // alice/btc-bar publishes {"t": 1791000000, "o": .., "h": .., "l": .., "c": ..}
  fc.subscribe("alice/btc-bar", function (v) {
    var b = JSON.parse(v);
    candles.update({ time: b.t, open: b.o, high: b.h, low: b.l, close: b.c });
  });

  // alice/tv-signals publishes {"action": "buy", "price": "62150.5", "time": "..."}
  fc.subscribe("alice/tv-signals", function (v) {
    var s = JSON.parse(v);
    marks.push({ time: Math.floor(Date.parse(s.time) / 1000), position: s.action === "buy" ? "belowBar" : "aboveBar",
                 shape: s.action === "buy" ? "arrowUp" : "arrowDown", text: s.action });
    markers.setMarkers(marks);
  });
</script>
```

Notes:

- Bar times must be whole seconds and in order; a marker's time should match a
  bar's time on the chart's interval (round it down to the bar start).
- The page cannot fetch history itself (no network access from pages); publish
  the history you want as JSON to a channel, or keep a rolling window in the
  publisher.
- Use `fc.theme` tokens so the chart follows the viewer's Appearance
  settings.
- Pin library versions in the script URL.
