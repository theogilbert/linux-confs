[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timedelta.as_unit

# pandas.Timedelta.as_unit

## `Timedelta.as_unit(unit, round_ok=True)`

Convert the underlying int64 representation to the given unit.

**Parameters:**

**unit** : {“ns”, “us”, “ms”, “s”}

**round_ok** : bool, default True

If False and the conversion requires rounding, raise.

**Returns:**

**Timedelta**

**Examples**

```python
>>> td = pd.Timedelta('1001ms')
>>> td
Timedelta('0 days 00:00:01.001000')
>>> td.as_unit('s')
Timedelta('0 days 00:00:01')
```
