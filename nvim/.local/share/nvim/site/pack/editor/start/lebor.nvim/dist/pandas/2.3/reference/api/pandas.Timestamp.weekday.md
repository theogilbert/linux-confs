[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.weekday

# pandas.Timestamp.weekday

## `Timestamp.weekday()`

Return the day of the week represented by the date.

Monday == 0 … Sunday == 6.

**Examples**

```python
>>> ts = pd.Timestamp('2023-01-01')
>>> ts
Timestamp('2023-01-01  00:00:00')
>>> ts.weekday()
6
```
