[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.BusinessMonthEnd

# pandas.tseries.offsets.BusinessMonthEnd

## `class pandas.tseries.offsets.BusinessMonthEnd`

DateOffset increments between the last business day of the month.

BusinessMonthEnd goes to the next date which is the last business day of the month.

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
>>> ts = pd.Timestamp(2022, 11, 29)
>>> ts + pd.offsets.BMonthEnd()
Timestamp('2022-11-30 00:00:00')
```

```python
>>> ts = pd.Timestamp(2022, 11, 30)
>>> ts + pd.offsets.BMonthEnd()
Timestamp('2022-12-30 00:00:00')
```

If you want to get the end of the current business month:

```python
>>> ts = pd.Timestamp(2022, 11, 30)
>>> pd.offsets.BMonthEnd().rollforward(ts)
Timestamp('2022-11-30 00:00:00')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`freqstr`](pandas.tseries.offsets.BusinessMonthEnd.freqstr.md#pandas.tseries.offsets.BusinessMonthEnd.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.BusinessMonthEnd.kwds.md#pandas.tseries.offsets.BusinessMonthEnd.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.BusinessMonthEnd.n.md#pandas.tseries.offsets.BusinessMonthEnd.n) |  |
| [`name`](pandas.tseries.offsets.BusinessMonthEnd.name.md#pandas.tseries.offsets.BusinessMonthEnd.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.BusinessMonthEnd.nanos.md#pandas.tseries.offsets.BusinessMonthEnd.nanos) |  |
| [`normalize`](pandas.tseries.offsets.BusinessMonthEnd.normalize.md#pandas.tseries.offsets.BusinessMonthEnd.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.BusinessMonthEnd.rule_code.md#pandas.tseries.offsets.BusinessMonthEnd.rule_code) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.BusinessMonthEnd.copy.md#pandas.tseries.offsets.BusinessMonthEnd.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.BusinessMonthEnd.is_anchored.md#pandas.tseries.offsets.BusinessMonthEnd.is_anchored)() | (DEPRECATED) Return boolean whether the frequency is a unit frequency (n=1). |
| [`is_month_end`](pandas.tseries.offsets.BusinessMonthEnd.is_month_end.md#pandas.tseries.offsets.BusinessMonthEnd.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.BusinessMonthEnd.is_month_start.md#pandas.tseries.offsets.BusinessMonthEnd.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.BusinessMonthEnd.is_on_offset.md#pandas.tseries.offsets.BusinessMonthEnd.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.BusinessMonthEnd.is_quarter_end.md#pandas.tseries.offsets.BusinessMonthEnd.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.BusinessMonthEnd.is_quarter_start.md#pandas.tseries.offsets.BusinessMonthEnd.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.BusinessMonthEnd.is_year_end.md#pandas.tseries.offsets.BusinessMonthEnd.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.BusinessMonthEnd.is_year_start.md#pandas.tseries.offsets.BusinessMonthEnd.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
