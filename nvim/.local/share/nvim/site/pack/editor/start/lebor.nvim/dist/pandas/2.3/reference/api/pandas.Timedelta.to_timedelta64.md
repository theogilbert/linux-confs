[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timedelta.to_timedelta64

# pandas.Timedelta.to_timedelta64

## `Timedelta.to_timedelta64()`

Return a numpy.timedelta64 object with ‘ns’ precision.

**Examples**

```python
>>> td = pd.Timedelta('3D')
>>> td
Timedelta('3 days 00:00:00')
>>> td.to_timedelta64()
numpy.timedelta64(259200000000000,'ns')
```
