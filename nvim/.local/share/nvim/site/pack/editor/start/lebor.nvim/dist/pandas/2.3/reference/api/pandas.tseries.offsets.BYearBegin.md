[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.BYearBegin

# pandas.tseries.offsets.BYearBegin

## `class pandas.tseries.offsets.BYearBegin`

DateOffset increments between the first business day of the year.

**Parameters:**

**n** : int, default 1

The number of years represented.

**normalize** : bool, default False

Normalize start/end dates to midnight before generating date range.

**month** : int, default 1

A specific integer for the month of the year.

> **See also**
>
> **[`DateOffset`](pandas.tseries.offsets.DateOffset.md#pandas.tseries.offsets.DateOffset)**
>
> Standard kind of date increment.

**Examples**

```python
>>> from pandas.tseries.offsets import BYearBegin
>>> ts = pd.Timestamp('2020-05-24 05:01:15')
>>> ts + BYearBegin()
Timestamp('2021-01-01 05:01:15')
>>> ts - BYearBegin()
Timestamp('2020-01-01 05:01:15')
>>> ts + BYearBegin(-1)
Timestamp('2020-01-01 05:01:15')
>>> ts + BYearBegin(2)
Timestamp('2022-01-03 05:01:15')
>>> ts + BYearBegin(month=11)
Timestamp('2020-11-02 05:01:15')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`freqstr`](pandas.tseries.offsets.BYearBegin.freqstr.md#pandas.tseries.offsets.BYearBegin.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.BYearBegin.kwds.md#pandas.tseries.offsets.BYearBegin.kwds) | Return a dict of extra parameters for the offset. |
| [`month`](pandas.tseries.offsets.BYearBegin.month.md#pandas.tseries.offsets.BYearBegin.month) |  |
| [`n`](pandas.tseries.offsets.BYearBegin.n.md#pandas.tseries.offsets.BYearBegin.n) |  |
| [`name`](pandas.tseries.offsets.BYearBegin.name.md#pandas.tseries.offsets.BYearBegin.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.BYearBegin.nanos.md#pandas.tseries.offsets.BYearBegin.nanos) |  |
| [`normalize`](pandas.tseries.offsets.BYearBegin.normalize.md#pandas.tseries.offsets.BYearBegin.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.BYearBegin.rule_code.md#pandas.tseries.offsets.BYearBegin.rule_code) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.BYearBegin.copy.md#pandas.tseries.offsets.BYearBegin.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.BYearBegin.is_anchored.md#pandas.tseries.offsets.BYearBegin.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.BYearBegin.is_month_end.md#pandas.tseries.offsets.BYearBegin.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.BYearBegin.is_month_start.md#pandas.tseries.offsets.BYearBegin.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.BYearBegin.is_on_offset.md#pandas.tseries.offsets.BYearBegin.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.BYearBegin.is_quarter_end.md#pandas.tseries.offsets.BYearBegin.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.BYearBegin.is_quarter_start.md#pandas.tseries.offsets.BYearBegin.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.BYearBegin.is_year_end.md#pandas.tseries.offsets.BYearBegin.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.BYearBegin.is_year_start.md#pandas.tseries.offsets.BYearBegin.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
