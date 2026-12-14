[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.SemiMonthEnd

# pandas.tseries.offsets.SemiMonthEnd

## `class pandas.tseries.offsets.SemiMonthEnd`

Two DateOffset’s per month repeating on the last day of the month & day_of_month.

**Parameters:**

**n** : int, default 1

The number of months represented.

**normalize** : bool, default False

Normalize start/end dates to midnight before generating date range.

**day_of_month** : int, {1, 3,…,27}, default 15

A specific integer for the day of the month.

**Examples**

```python
>>> ts = pd.Timestamp(2022, 1, 14)
>>> ts + pd.offsets.SemiMonthEnd()
Timestamp('2022-01-15 00:00:00')
```

```python
>>> ts = pd.Timestamp(2022, 1, 15)
>>> ts + pd.offsets.SemiMonthEnd()
Timestamp('2022-01-31 00:00:00')
```

```python
>>> ts = pd.Timestamp(2022, 1, 31)
>>> ts + pd.offsets.SemiMonthEnd()
Timestamp('2022-02-15 00:00:00')
```

If you want to get the result for the current month:

```python
>>> ts = pd.Timestamp(2022, 1, 15)
>>> pd.offsets.SemiMonthEnd().rollforward(ts)
Timestamp('2022-01-15 00:00:00')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`day_of_month`](pandas.tseries.offsets.SemiMonthEnd.day_of_month.md#pandas.tseries.offsets.SemiMonthEnd.day_of_month) |  |
| [`freqstr`](pandas.tseries.offsets.SemiMonthEnd.freqstr.md#pandas.tseries.offsets.SemiMonthEnd.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.SemiMonthEnd.kwds.md#pandas.tseries.offsets.SemiMonthEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.SemiMonthEnd.n.md#pandas.tseries.offsets.SemiMonthEnd.n) |  |
| [`name`](pandas.tseries.offsets.SemiMonthEnd.name.md#pandas.tseries.offsets.SemiMonthEnd.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.SemiMonthEnd.nanos.md#pandas.tseries.offsets.SemiMonthEnd.nanos) |  |
| [`normalize`](pandas.tseries.offsets.SemiMonthEnd.normalize.md#pandas.tseries.offsets.SemiMonthEnd.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.SemiMonthEnd.rule_code.md#pandas.tseries.offsets.SemiMonthEnd.rule_code) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.SemiMonthEnd.copy.md#pandas.tseries.offsets.SemiMonthEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.SemiMonthEnd.is_anchored.md#pandas.tseries.offsets.SemiMonthEnd.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.SemiMonthEnd.is_month_end.md#pandas.tseries.offsets.SemiMonthEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.SemiMonthEnd.is_month_start.md#pandas.tseries.offsets.SemiMonthEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.SemiMonthEnd.is_on_offset.md#pandas.tseries.offsets.SemiMonthEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.SemiMonthEnd.is_quarter_end.md#pandas.tseries.offsets.SemiMonthEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.SemiMonthEnd.is_quarter_start.md#pandas.tseries.offsets.SemiMonthEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.SemiMonthEnd.is_year_end.md#pandas.tseries.offsets.SemiMonthEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.SemiMonthEnd.is_year_start.md#pandas.tseries.offsets.SemiMonthEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
