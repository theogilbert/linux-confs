[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timedelta.to_numpy

# pandas.Timedelta.to_numpy

## `Timedelta.to_numpy(dtype=None, copy=False)`

Convert the Timedelta to a NumPy timedelta64.

This is an alias method for *Timedelta.to_timedelta64()*. The dtype and copy parameters are available here only for compatibility. Their values will not affect the return value.

**Returns:**

**numpy.timedelta64**

> **See also**
>
> **[`Series.to_numpy`](pandas.Series.to_numpy.md#pandas.Series.to_numpy)**
>
> Similar method for Series.

**Examples**

```python
>>> td = pd.Timedelta('3D')
>>> td
Timedelta('3 days 00:00:00')
>>> td.to_numpy()
numpy.timedelta64(259200000000000,'ns')
```
