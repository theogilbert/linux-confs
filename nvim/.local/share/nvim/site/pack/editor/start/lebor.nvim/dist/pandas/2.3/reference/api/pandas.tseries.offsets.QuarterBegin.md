[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.QuarterBegin

# pandas.tseries.offsets.QuarterBegin

## `class pandas.tseries.offsets.QuarterBegin`

DateOffset increments between Quarter start dates.

startingMonth = 1 corresponds to dates like 1/01/2007, 4/01/2007, … startingMonth = 2 corresponds to dates like 2/01/2007, 5/01/2007, … startingMonth = 3 corresponds to dates like 3/01/2007, 6/01/2007, …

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
>>> ts + pd.offsets.QuarterBegin()
Timestamp('2022-03-01 00:00:00')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`freqstr`](pandas.tseries.offsets.QuarterBegin.freqstr.md#pandas.tseries.offsets.QuarterBegin.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.QuarterBegin.kwds.md#pandas.tseries.offsets.QuarterBegin.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.QuarterBegin.n.md#pandas.tseries.offsets.QuarterBegin.n) |  |
| [`name`](pandas.tseries.offsets.QuarterBegin.name.md#pandas.tseries.offsets.QuarterBegin.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.QuarterBegin.nanos.md#pandas.tseries.offsets.QuarterBegin.nanos) |  |
| [`normalize`](pandas.tseries.offsets.QuarterBegin.normalize.md#pandas.tseries.offsets.QuarterBegin.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.QuarterBegin.rule_code.md#pandas.tseries.offsets.QuarterBegin.rule_code) |  |
| [`startingMonth`](pandas.tseries.offsets.QuarterBegin.startingMonth.md#pandas.tseries.offsets.QuarterBegin.startingMonth) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.QuarterBegin.copy.md#pandas.tseries.offsets.QuarterBegin.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.QuarterBegin.is_anchored.md#pandas.tseries.offsets.QuarterBegin.is_anchored)() | Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.QuarterBegin.is_month_end.md#pandas.tseries.offsets.QuarterBegin.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.QuarterBegin.is_month_start.md#pandas.tseries.offsets.QuarterBegin.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.QuarterBegin.is_on_offset.md#pandas.tseries.offsets.QuarterBegin.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.QuarterBegin.is_quarter_end.md#pandas.tseries.offsets.QuarterBegin.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.QuarterBegin.is_quarter_start.md#pandas.tseries.offsets.QuarterBegin.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.QuarterBegin.is_year_end.md#pandas.tseries.offsets.QuarterBegin.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.QuarterBegin.is_year_start.md#pandas.tseries.offsets.QuarterBegin.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
