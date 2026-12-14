[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.MonthEnd

# pandas.tseries.offsets.MonthEnd

## `class pandas.tseries.offsets.MonthEnd`

DateOffset of one month end.

MonthEnd goes to the next date which is an end of the month.

**Parameters:**

**n** : int, default 1

The number of months represented.

**normalize** : bool, default False

Normalize start/end dates to midnight before generating date range.

> **See also**
>
> **[`DateOffset`](pandas.tseries.offsets.DateOffset.md#pandas.tseries.offsets.DateOffset)**
>
> Standard kind of date increment.

**Examples**

```python
>>> ts = pd.Timestamp(2022, 1, 30)
>>> ts + pd.offsets.MonthEnd()
Timestamp('2022-01-31 00:00:00')
```

```python
>>> ts = pd.Timestamp(2022, 1, 31)
>>> ts + pd.offsets.MonthEnd()
Timestamp('2022-02-28 00:00:00')
```

If you want to get the end of the current month:

```python
>>> ts = pd.Timestamp(2022, 1, 31)
>>> pd.offsets.MonthEnd().rollforward(ts)
Timestamp('2022-01-31 00:00:00')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`freqstr`](pandas.tseries.offsets.MonthEnd.freqstr.md#pandas.tseries.offsets.MonthEnd.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.MonthEnd.kwds.md#pandas.tseries.offsets.MonthEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.MonthEnd.n.md#pandas.tseries.offsets.MonthEnd.n) |  |
| [`name`](pandas.tseries.offsets.MonthEnd.name.md#pandas.tseries.offsets.MonthEnd.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.MonthEnd.nanos.md#pandas.tseries.offsets.MonthEnd.nanos) |  |
| [`normalize`](pandas.tseries.offsets.MonthEnd.normalize.md#pandas.tseries.offsets.MonthEnd.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.MonthEnd.rule_code.md#pandas.tseries.offsets.MonthEnd.rule_code) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.MonthEnd.copy.md#pandas.tseries.offsets.MonthEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.MonthEnd.is_anchored.md#pandas.tseries.offsets.MonthEnd.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.MonthEnd.is_month_end.md#pandas.tseries.offsets.MonthEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.MonthEnd.is_month_start.md#pandas.tseries.offsets.MonthEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.MonthEnd.is_on_offset.md#pandas.tseries.offsets.MonthEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.MonthEnd.is_quarter_end.md#pandas.tseries.offsets.MonthEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.MonthEnd.is_quarter_start.md#pandas.tseries.offsets.MonthEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.MonthEnd.is_year_end.md#pandas.tseries.offsets.MonthEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.MonthEnd.is_year_start.md#pandas.tseries.offsets.MonthEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
