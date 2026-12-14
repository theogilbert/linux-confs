[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timedelta.floor

# pandas.Timedelta.floor

## `Timedelta.floor(freq)`

Return a new Timedelta floored to this resolution.

**Parameters:**

**freq** : str

Frequency string indicating the flooring resolution. It uses the same units as class constructor [`Timedelta`](pandas.Timedelta.md#pandas.Timedelta).

**Examples**

```python
>>> td = pd.Timedelta('1001ms')
>>> td
Timedelta('0 days 00:00:01.001000')
>>> td.floor('s')
Timedelta('0 days 00:00:01')
```
