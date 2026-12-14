[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.Minute

# pandas.tseries.offsets.Minute

## `class pandas.tseries.offsets.Minute`

Offset `n` minutes.

**Parameters:**

**n** : int, default 1

The number of minutes represented.

> **See also**
>
> **[`DateOffset`](pandas.tseries.offsets.DateOffset.md#pandas.tseries.offsets.DateOffset)**
>
> Standard kind of date increment.

**Examples**

You can use the parameter `n` to represent a shift of n minutes.

```python
>>> from pandas.tseries.offsets import Minute
>>> ts = pd.Timestamp(2022, 12, 9, 15)
>>> ts
Timestamp('2022-12-09 15:00:00')
```

```python
>>> ts + Minute(n=10)
Timestamp('2022-12-09 15:10:00')
>>> ts - Minute(n=10)
Timestamp('2022-12-09 14:50:00')
```

```python
>>> ts + Minute(n=-10)
Timestamp('2022-12-09 14:50:00')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`delta`](pandas.tseries.offsets.Minute.delta.md#pandas.tseries.offsets.Minute.delta) |  |
| [`freqstr`](pandas.tseries.offsets.Minute.freqstr.md#pandas.tseries.offsets.Minute.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.Minute.kwds.md#pandas.tseries.offsets.Minute.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.Minute.n.md#pandas.tseries.offsets.Minute.n) |  |
| [`name`](pandas.tseries.offsets.Minute.name.md#pandas.tseries.offsets.Minute.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.Minute.nanos.md#pandas.tseries.offsets.Minute.nanos) | Return an integer of the total number of nanoseconds. |
| [`normalize`](pandas.tseries.offsets.Minute.normalize.md#pandas.tseries.offsets.Minute.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.Minute.rule_code.md#pandas.tseries.offsets.Minute.rule_code) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.Minute.copy.md#pandas.tseries.offsets.Minute.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.Minute.is_anchored.md#pandas.tseries.offsets.Minute.is_anchored)() | (DEPRECATED) Return False. |
| [`is_month_end`](pandas.tseries.offsets.Minute.is_month_end.md#pandas.tseries.offsets.Minute.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.Minute.is_month_start.md#pandas.tseries.offsets.Minute.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.Minute.is_on_offset.md#pandas.tseries.offsets.Minute.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.Minute.is_quarter_end.md#pandas.tseries.offsets.Minute.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.Minute.is_quarter_start.md#pandas.tseries.offsets.Minute.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.Minute.is_year_end.md#pandas.tseries.offsets.Minute.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.Minute.is_year_start.md#pandas.tseries.offsets.Minute.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
