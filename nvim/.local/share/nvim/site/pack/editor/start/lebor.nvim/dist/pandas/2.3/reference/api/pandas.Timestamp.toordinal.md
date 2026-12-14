[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.toordinal

# pandas.Timestamp.toordinal

## `Timestamp.toordinal()`

Return proleptic Gregorian ordinal. January 1 of year 1 is day 1.

**Examples**

```python
>>> ts = pd.Timestamp('2023-01-01 10:00:50')
>>> ts
Timestamp('2023-01-01 10:00:50')
>>> ts.toordinal()
738521
```
