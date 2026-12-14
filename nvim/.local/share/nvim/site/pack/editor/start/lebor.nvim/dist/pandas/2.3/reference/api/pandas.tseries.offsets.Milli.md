[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.Milli

# pandas.tseries.offsets.Milli

## `class pandas.tseries.offsets.Milli`

Offset `n` milliseconds.

**Parameters:**

**n** : int, default 1

The number of milliseconds represented.

> **See also**
>
> **[`DateOffset`](pandas.tseries.offsets.DateOffset.md#pandas.tseries.offsets.DateOffset)**
>
> Standard kind of date increment.

**Examples**

You can use the parameter `n` to represent a shift of n milliseconds.

```python
>>> from pandas.tseries.offsets import Milli
>>> ts = pd.Timestamp(2022, 12, 9, 15)
>>> ts
Timestamp('2022-12-09 15:00:00')
```

```python
>>> ts + Milli(n=10)
Timestamp('2022-12-09 15:00:00.010000')
```

```python
>>> ts - Milli(n=10)
Timestamp('2022-12-09 14:59:59.990000')
```

```python
>>> ts + Milli(n=-10)
Timestamp('2022-12-09 14:59:59.990000')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`delta`](pandas.tseries.offsets.Milli.delta.md#pandas.tseries.offsets.Milli.delta) |  |
| [`freqstr`](pandas.tseries.offsets.Milli.freqstr.md#pandas.tseries.offsets.Milli.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.Milli.kwds.md#pandas.tseries.offsets.Milli.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.Milli.n.md#pandas.tseries.offsets.Milli.n) |  |
| [`name`](pandas.tseries.offsets.Milli.name.md#pandas.tseries.offsets.Milli.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.Milli.nanos.md#pandas.tseries.offsets.Milli.nanos) | Return an integer of the total number of nanoseconds. |
| [`normalize`](pandas.tseries.offsets.Milli.normalize.md#pandas.tseries.offsets.Milli.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.Milli.rule_code.md#pandas.tseries.offsets.Milli.rule_code) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.Milli.copy.md#pandas.tseries.offsets.Milli.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.Milli.is_anchored.md#pandas.tseries.offsets.Milli.is_anchored)() | (DEPRECATED) Return False. |
| [`is_month_end`](pandas.tseries.offsets.Milli.is_month_end.md#pandas.tseries.offsets.Milli.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.Milli.is_month_start.md#pandas.tseries.offsets.Milli.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.Milli.is_on_offset.md#pandas.tseries.offsets.Milli.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.Milli.is_quarter_end.md#pandas.tseries.offsets.Milli.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.Milli.is_quarter_start.md#pandas.tseries.offsets.Milli.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.Milli.is_year_end.md#pandas.tseries.offsets.Milli.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.Milli.is_year_start.md#pandas.tseries.offsets.Milli.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
