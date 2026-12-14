[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.QuarterEnd

# pandas.tseries.offsets.QuarterEnd

## `class pandas.tseries.offsets.QuarterEnd`

DateOffset increments between Quarter end dates.

startingMonth = 1 corresponds to dates like 1/31/2007, 4/30/2007, … startingMonth = 2 corresponds to dates like 2/28/2007, 5/31/2007, … startingMonth = 3 corresponds to dates like 3/31/2007, 6/30/2007, …

**Parameters:**

**n** : int, default 1

The number of quarters represented.

**normalize** : bool, default False

Normalize start/end dates to midnight before generating date range.

**startingMonth** : int, default 3

A specific integer for the month of the year from which we start quarters.

> **See also**
>
> **[`DateOffset`](pandas.tseries.offsets.DateOffset.md#pandas.tseries.offsets.DateOffset)**
>
> Standard kind of date increment.

**Examples**

```python
>>> ts = pd.Timestamp(2022, 1, 1)
>>> ts + pd.offsets.QuarterEnd()
Timestamp('2022-03-31 00:00:00')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`freqstr`](pandas.tseries.offsets.QuarterEnd.freqstr.md#pandas.tseries.offsets.QuarterEnd.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.QuarterEnd.kwds.md#pandas.tseries.offsets.QuarterEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.QuarterEnd.n.md#pandas.tseries.offsets.QuarterEnd.n) |  |
| [`name`](pandas.tseries.offsets.QuarterEnd.name.md#pandas.tseries.offsets.QuarterEnd.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.QuarterEnd.nanos.md#pandas.tseries.offsets.QuarterEnd.nanos) |  |
| [`normalize`](pandas.tseries.offsets.QuarterEnd.normalize.md#pandas.tseries.offsets.QuarterEnd.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.QuarterEnd.rule_code.md#pandas.tseries.offsets.QuarterEnd.rule_code) |  |
| [`startingMonth`](pandas.tseries.offsets.QuarterEnd.startingMonth.md#pandas.tseries.offsets.QuarterEnd.startingMonth) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.QuarterEnd.copy.md#pandas.tseries.offsets.QuarterEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.QuarterEnd.is_anchored.md#pandas.tseries.offsets.QuarterEnd.is_anchored)() | Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.QuarterEnd.is_month_end.md#pandas.tseries.offsets.QuarterEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.QuarterEnd.is_month_start.md#pandas.tseries.offsets.QuarterEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.QuarterEnd.is_on_offset.md#pandas.tseries.offsets.QuarterEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.QuarterEnd.is_quarter_end.md#pandas.tseries.offsets.QuarterEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.QuarterEnd.is_quarter_start.md#pandas.tseries.offsets.QuarterEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.QuarterEnd.is_year_end.md#pandas.tseries.offsets.QuarterEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.QuarterEnd.is_year_start.md#pandas.tseries.offsets.QuarterEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
