[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.isoweekday

# pandas.Timestamp.isoweekday

## `Timestamp.isoweekday()`

Return the day of the week represented by the date.

Monday == 1 … Sunday == 7.

**Examples**

```python
>>> ts = pd.Timestamp('2023-01-01 10:00:00')
>>> ts
Timestamp('2023-01-01 10:00:00')
>>> ts.isoweekday()
7
```
