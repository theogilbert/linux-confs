[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.combine

# pandas.Timestamp.combine

## `classmethod Timestamp.combine(date, time)`

Combine date, time into datetime with same date and time fields.

**Examples**

```python
>>> from datetime import date, time
>>> pd.Timestamp.combine(date(2020, 3, 14), time(15, 30, 15))
Timestamp('2020-03-14 15:30:15')
```
