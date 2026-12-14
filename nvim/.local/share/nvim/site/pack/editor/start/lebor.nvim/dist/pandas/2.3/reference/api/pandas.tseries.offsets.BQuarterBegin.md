[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.BQuarterBegin

# pandas.tseries.offsets.BQuarterBegin

## `class pandas.tseries.offsets.BQuarterBegin`

DateOffset increments between the first business day of each Quarter.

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
>>> from pandas.tseries.offsets import BQuarterBegin
>>> ts = pd.Timestamp('2020-05-24 05:01:15')
>>> ts + BQuarterBegin()
Timestamp('2020-06-01 05:01:15')
>>> ts + BQuarterBegin(2)
Timestamp('2020-09-01 05:01:15')
>>> ts + BQuarterBegin(startingMonth=2)
Timestamp('2020-08-03 05:01:15')
>>> ts + BQuarterBegin(-1)
Timestamp('2020-03-02 05:01:15')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`freqstr`](pandas.tseries.offsets.BQuarterBegin.freqstr.md#pandas.tseries.offsets.BQuarterBegin.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.BQuarterBegin.kwds.md#pandas.tseries.offsets.BQuarterBegin.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.BQuarterBegin.n.md#pandas.tseries.offsets.BQuarterBegin.n) |  |
| [`name`](pandas.tseries.offsets.BQuarterBegin.name.md#pandas.tseries.offsets.BQuarterBegin.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.BQuarterBegin.nanos.md#pandas.tseries.offsets.BQuarterBegin.nanos) |  |
| [`normalize`](pandas.tseries.offsets.BQuarterBegin.normalize.md#pandas.tseries.offsets.BQuarterBegin.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.BQuarterBegin.rule_code.md#pandas.tseries.offsets.BQuarterBegin.rule_code) |  |
| [`startingMonth`](pandas.tseries.offsets.BQuarterBegin.startingMonth.md#pandas.tseries.offsets.BQuarterBegin.startingMonth) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.BQuarterBegin.copy.md#pandas.tseries.offsets.BQuarterBegin.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.BQuarterBegin.is_anchored.md#pandas.tseries.offsets.BQuarterBegin.is_anchored)() | Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.BQuarterBegin.is_month_end.md#pandas.tseries.offsets.BQuarterBegin.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.BQuarterBegin.is_month_start.md#pandas.tseries.offsets.BQuarterBegin.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.BQuarterBegin.is_on_offset.md#pandas.tseries.offsets.BQuarterBegin.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.BQuarterBegin.is_quarter_end.md#pandas.tseries.offsets.BQuarterBegin.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.BQuarterBegin.is_quarter_start.md#pandas.tseries.offsets.BQuarterBegin.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.BQuarterBegin.is_year_end.md#pandas.tseries.offsets.BQuarterBegin.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.BQuarterBegin.is_year_start.md#pandas.tseries.offsets.BQuarterBegin.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
