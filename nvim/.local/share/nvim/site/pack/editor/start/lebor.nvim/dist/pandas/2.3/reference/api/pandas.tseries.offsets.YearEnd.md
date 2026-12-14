[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.YearEnd

# pandas.tseries.offsets.YearEnd

## `class pandas.tseries.offsets.YearEnd`

DateOffset increments between calendar year end dates.

YearEnd goes to the next date which is the end of the year.

**Parameters:**

**n** : int, default 1

The number of years represented.

**normalize** : bool, default False

Normalize start/end dates to midnight before generating date range.

**month** : int, default 12

A specific integer for the month of the year.

> **See also**
>
> **[`DateOffset`](pandas.tseries.offsets.DateOffset.md#pandas.tseries.offsets.DateOffset)**
>
> Standard kind of date increment.

**Examples**

```python
>>> ts = pd.Timestamp(2022, 1, 1)
>>> ts + pd.offsets.YearEnd()
Timestamp('2022-12-31 00:00:00')
```

```python
>>> ts = pd.Timestamp(2022, 12, 31)
>>> ts + pd.offsets.YearEnd()
Timestamp('2023-12-31 00:00:00')
```

```python
>>> ts = pd.Timestamp(2022, 1, 1)
>>> ts + pd.offsets.YearEnd(month=2)
Timestamp('2022-02-28 00:00:00')
```

If you want to get the end of the current year:

```python
>>> ts = pd.Timestamp(2022, 12, 31)
>>> pd.offsets.YearEnd().rollforward(ts)
Timestamp('2022-12-31 00:00:00')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`freqstr`](pandas.tseries.offsets.YearEnd.freqstr.md#pandas.tseries.offsets.YearEnd.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.YearEnd.kwds.md#pandas.tseries.offsets.YearEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`month`](pandas.tseries.offsets.YearEnd.month.md#pandas.tseries.offsets.YearEnd.month) |  |
| [`n`](pandas.tseries.offsets.YearEnd.n.md#pandas.tseries.offsets.YearEnd.n) |  |
| [`name`](pandas.tseries.offsets.YearEnd.name.md#pandas.tseries.offsets.YearEnd.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.YearEnd.nanos.md#pandas.tseries.offsets.YearEnd.nanos) |  |
| [`normalize`](pandas.tseries.offsets.YearEnd.normalize.md#pandas.tseries.offsets.YearEnd.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.YearEnd.rule_code.md#pandas.tseries.offsets.YearEnd.rule_code) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.YearEnd.copy.md#pandas.tseries.offsets.YearEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.YearEnd.is_anchored.md#pandas.tseries.offsets.YearEnd.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.YearEnd.is_month_end.md#pandas.tseries.offsets.YearEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.YearEnd.is_month_start.md#pandas.tseries.offsets.YearEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.YearEnd.is_on_offset.md#pandas.tseries.offsets.YearEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.YearEnd.is_quarter_end.md#pandas.tseries.offsets.YearEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.YearEnd.is_quarter_start.md#pandas.tseries.offsets.YearEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.YearEnd.is_year_end.md#pandas.tseries.offsets.YearEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.YearEnd.is_year_start.md#pandas.tseries.offsets.YearEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
