[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timedelta.round

# pandas.Timedelta.round

## `Timedelta.round(freq)`

Round the Timedelta to the specified resolution.

**Parameters:**

**freq** : str

Frequency string indicating the rounding resolution. It uses the same units as class constructor [`Timedelta`](pandas.Timedelta.md#pandas.Timedelta).

**Returns:**

**a new Timedelta rounded to the given resolution of *freq***

**Raises:**

**ValueError if the freq cannot be converted**

**Examples**

```python
>>> td = pd.Timedelta('1001ms')
>>> td
Timedelta('0 days 00:00:01.001000')
>>> td.round('s')
Timedelta('0 days 00:00:01')
```
