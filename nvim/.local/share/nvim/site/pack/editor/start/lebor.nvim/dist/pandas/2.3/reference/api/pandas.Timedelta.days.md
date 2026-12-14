[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timedelta.days

# pandas.Timedelta.days

## `Timedelta.days`

Returns the days of the timedelta.

**Returns:**

**int**

**Examples**

```python
>>> td = pd.Timedelta(1, "d")
>>> td.days
1
```

```python
>>> td = pd.Timedelta('4 min 3 us 42 ns')
>>> td.days
0
```
