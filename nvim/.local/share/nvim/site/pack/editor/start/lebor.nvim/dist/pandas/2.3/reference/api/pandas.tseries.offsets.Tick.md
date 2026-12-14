[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.Tick

# pandas.tseries.offsets.Tick

## `class pandas.tseries.offsets.Tick`

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`delta`](pandas.tseries.offsets.Tick.delta.md#pandas.tseries.offsets.Tick.delta) |  |
| [`freqstr`](pandas.tseries.offsets.Tick.freqstr.md#pandas.tseries.offsets.Tick.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.Tick.kwds.md#pandas.tseries.offsets.Tick.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.Tick.n.md#pandas.tseries.offsets.Tick.n) |  |
| [`name`](pandas.tseries.offsets.Tick.name.md#pandas.tseries.offsets.Tick.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.Tick.nanos.md#pandas.tseries.offsets.Tick.nanos) | Return an integer of the total number of nanoseconds. |
| [`normalize`](pandas.tseries.offsets.Tick.normalize.md#pandas.tseries.offsets.Tick.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.Tick.rule_code.md#pandas.tseries.offsets.Tick.rule_code) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.Tick.copy.md#pandas.tseries.offsets.Tick.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.Tick.is_anchored.md#pandas.tseries.offsets.Tick.is_anchored)() | (DEPRECATED) Return False. |
| [`is_month_end`](pandas.tseries.offsets.Tick.is_month_end.md#pandas.tseries.offsets.Tick.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.Tick.is_month_start.md#pandas.tseries.offsets.Tick.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.Tick.is_on_offset.md#pandas.tseries.offsets.Tick.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.Tick.is_quarter_end.md#pandas.tseries.offsets.Tick.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.Tick.is_quarter_start.md#pandas.tseries.offsets.Tick.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.Tick.is_year_end.md#pandas.tseries.offsets.Tick.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.Tick.is_year_start.md#pandas.tseries.offsets.Tick.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
