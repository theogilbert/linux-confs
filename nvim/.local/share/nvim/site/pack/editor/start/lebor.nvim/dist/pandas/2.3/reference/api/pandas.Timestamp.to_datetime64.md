[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.to_datetime64

# pandas.Timestamp.to_datetime64

## `Timestamp.to_datetime64()`

Return a numpy.datetime64 object with same precision.

**Examples**

```python
>>> ts = pd.Timestamp(year=2023, month=1, day=1,
...                   hour=10, second=15)
>>> ts
Timestamp('2023-01-01 10:00:15')
>>> ts.to_datetime64()
numpy.datetime64('2023-01-01T10:00:15.000000')
```
