[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.Nano

# pandas.tseries.offsets.Nano

## `class pandas.tseries.offsets.Nano`

Offset `n` nanoseconds.

**Parameters:**

**n** : int, default 1

The number of nanoseconds represented.

> **See also**
>
> **[`DateOffset`](pandas.tseries.offsets.DateOffset.md#pandas.tseries.offsets.DateOffset)**
>
> Standard kind of date increment.

**Examples**

You can use the parameter `n` to represent a shift of n nanoseconds.

```python
>>> from pandas.tseries.offsets import Nano
>>> ts = pd.Timestamp(2022, 12, 9, 15)
>>> ts
Timestamp('2022-12-09 15:00:00')
```

```python
>>> ts + Nano(n=1000)
Timestamp('2022-12-09 15:00:00.000001')
```

```python
>>> ts - Nano(n=1000)
Timestamp('2022-12-09 14:59:59.999999')
```

```python
>>> ts + Nano(n=-1000)
Timestamp('2022-12-09 14:59:59.999999')
```

**Attributes**

| `base` | Returns a copy of the calling offset object with n=1 and all other attributes equal. |
| --- | --- |
| [`delta`](pandas.tseries.offsets.Nano.delta.md#pandas.tseries.offsets.Nano.delta) |  |
| [`freqstr`](pandas.tseries.offsets.Nano.freqstr.md#pandas.tseries.offsets.Nano.freqstr) | Return a string representing the frequency. |
| [`kwds`](pandas.tseries.offsets.Nano.kwds.md#pandas.tseries.offsets.Nano.kwds) | Return a dict of extra parameters for the offset. |
| [`n`](pandas.tseries.offsets.Nano.n.md#pandas.tseries.offsets.Nano.n) |  |
| [`name`](pandas.tseries.offsets.Nano.name.md#pandas.tseries.offsets.Nano.name) | Return a string representing the base frequency. |
| [`nanos`](pandas.tseries.offsets.Nano.nanos.md#pandas.tseries.offsets.Nano.nanos) | Return an integer of the total number of nanoseconds. |
| [`normalize`](pandas.tseries.offsets.Nano.normalize.md#pandas.tseries.offsets.Nano.normalize) |  |
| [`rule_code`](pandas.tseries.offsets.Nano.rule_code.md#pandas.tseries.offsets.Nano.rule_code) |  |

**Methods**

| [`copy`](pandas.tseries.offsets.Nano.copy.md#pandas.tseries.offsets.Nano.copy)() | Return a copy of the frequency. |
| --- | --- |
| [`is_anchored`](pandas.tseries.offsets.Nano.is_anchored.md#pandas.tseries.offsets.Nano.is_anchored)() | (DEPRECATED) Return False. |
| [`is_month_end`](pandas.tseries.offsets.Nano.is_month_end.md#pandas.tseries.offsets.Nano.is_month_end)(ts) | Return boolean whether a timestamp occurs on the month end. |
| [`is_month_start`](pandas.tseries.offsets.Nano.is_month_start.md#pandas.tseries.offsets.Nano.is_month_start)(ts) | Return boolean whether a timestamp occurs on the month start. |
| [`is_on_offset`](pandas.tseries.offsets.Nano.is_on_offset.md#pandas.tseries.offsets.Nano.is_on_offset)(dt) | Return boolean whether a timestamp intersects with this frequency. |
| [`is_quarter_end`](pandas.tseries.offsets.Nano.is_quarter_end.md#pandas.tseries.offsets.Nano.is_quarter_end)(ts) | Return boolean whether a timestamp occurs on the quarter end. |
| [`is_quarter_start`](pandas.tseries.offsets.Nano.is_quarter_start.md#pandas.tseries.offsets.Nano.is_quarter_start)(ts) | Return boolean whether a timestamp occurs on the quarter start. |
| [`is_year_end`](pandas.tseries.offsets.Nano.is_year_end.md#pandas.tseries.offsets.Nano.is_year_end)(ts) | Return boolean whether a timestamp occurs on the year end. |
| [`is_year_start`](pandas.tseries.offsets.Nano.is_year_start.md#pandas.tseries.offsets.Nano.is_year_start)(ts) | Return boolean whether a timestamp occurs on the year start. |
| `rollback`(dt) | Roll provided date backward to next offset only if not on offset. |
| `rollforward`(dt) | Roll provided date forward to next offset only if not on offset. |
