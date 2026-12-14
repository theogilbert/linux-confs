[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timedelta.view

# pandas.Timedelta.view

## `Timedelta.view(dtype)`

Array view compatibility.

**Parameters:**

**dtype** : str or dtype

The dtype to view the underlying data as.

**Examples**

```python
>>> td = pd.Timedelta('3D')
>>> td
Timedelta('3 days 00:00:00')
>>> td.view(int)
259200000000000
```
