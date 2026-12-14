[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.normalize

# pandas.Timestamp.normalize

## `Timestamp.normalize()`

Normalize Timestamp to midnight, preserving tz information.

**Examples**

```python
>>> ts = pd.Timestamp(2020, 3, 14, 15, 30)
>>> ts.normalize()
Timestamp('2020-03-14 00:00:00')
```
