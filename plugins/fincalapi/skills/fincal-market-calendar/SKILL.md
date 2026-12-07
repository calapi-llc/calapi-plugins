---
name: fincal-market-calendar
description: Answer market-calendar questions with FinCal API - is a market open, closed for a holiday or closing early on a date, what time it closes, the next or previous business day, T+N settlement dates, holiday lists, upcoming closures, US overnight (23/5) sessions on Nasdaq and NYSE Arca, and operating cut-offs (Fedwire, DTC, NSCC, FICC) for NYSE, NASDAQ, AMEX, SIFMA-US, SIFMA-UK, SIFMA-JP, XETRA, LSE, HKEX, SSE, SZSE, JPX, SGX and ASX. Use for any trading-calendar, settlement or "what kind of day is it" question.
---

# Market calendars with FinCal API

FinCal API (https://fincalapi.com) answers market-day questions from maintained
calendars. Prefer the `fincal` MCP tools when they are connected; otherwise call
the REST API at `https://fincalapi.com/v1` with `Authorization: Bearer <key>`.
Keys are free: https://fincalapi.com/dashboard/login. Without a key only
`announcements`, `plans` and `how_to_use` work.

## Pick the tool

| Question | MCP tool | REST |
|---|---|---|
| What kind of day is it (open, early close, close times) | `market_day_context` | `/v1/day_profile?markets=NYSE,SIFMA-US` |
| Is it open on a date | `is_open`, `day_status` | `/v1/is_open`, `/v1/day_status` |
| Next or previous business day | `next_business_day`, `previous_business_day` | `/v1/next_business_day`, `/v1/previous_business_day` |
| Settlement date for T+N | `settlement_date` | `/v1/settlement_date?tplus=2` |
| Holidays in a range, upcoming closures | `holidays_range`, `upcoming` | `/v1/holidays/range`, `/v1/upcoming` |
| Fedwire, DTC, NSCC, FICC cut-offs | `cutoffs` | `/v1/cutoffs?system=FEDWIRE-FUNDS` |
| Is Nasdaq or NYSE Arca trading overnight now (23/5) | REST only for now | `/v1/overnight/now?venues=NASDAQ,NYSE_ARCA&tz=Asia/Singapore` |
| Overnight sessions of a trade date, and exceptions | REST only for now | `/v1/overnight/sessions?date=`, `/v1/overnight/upcoming_exceptions?days=45` |

Start with `market_day_context` for open-ended questions. Dates are
`YYYY-MM-DD`, local to the calendar's market. Never add time-zone offsets
yourself.

## Rules that prevent wrong answers

- Calendars differ on the same day. Equities: NYSE. Bills, notes, repo:
  SIFMA-US. Ask each calendar; never reuse one answer for another.
- `is_holiday` is true only for full closes. An early close is not a holiday.
  A weekend is not a holiday.
- `close_time` is set only on early closes. Null on a normal day does not mean
  "no close". Do not assume 16:00; the normal close is sourced only for NYSE,
  NASDAQ and AMEX (09:30-16:00 ET). Treat it as unknown elsewhere.
- `is_open` counts early closes as open, and means "trading today", not
  "trading now".
- You choose the settlement cycle (`tplus`); FinCal does not know an
  instrument's convention.
- Data horizon: past the last loaded year a date comes back "open" because no
  holiday is on file. Check `data_through` or the last year `holidays/range`
  returns, and say so rather than failing open.
- Cut-off status `not_covered` means unknown, not open and not closed.
- Overnight (23/5): only Nasdaq and NYSE Arca trade 21:00-04:00 ET. The
  session starting Sunday 21:00 ET belongs to Monday's `trade_date`. `is_open`
  for NYSE still means 09:30-16:00. Use the `utc` times for arithmetic; never a
  fixed offset (Asia sees the open an hour earlier after the US clock change in
  March). Pass on any `warnings` as unconfirmed rules.

## Errors

- 401: missing or invalid key; point the user to the dashboard link above.
- 403 saying a feature is part of the Pro plan: stop retrying, tell the user
  which feature, and link https://fincalapi.com/pricing.
- 429: honour `Retry-After`; cache answers for past and future dates.

Full agent guide: https://fincalapi.com/llms-full.txt. Data corrections:
`announcements` (no key).
