[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.isocalendar

# pandas.Timestamp.isocalendar

## `Timestamp.isocalendar()`

Return a named tuple containing ISO year, week number, and weekday.

**Examples**

```python
>>> ts = pd.Timestamp('2023-01-01 10:00:00')
>>> ts
Timestamp('2023-01-01 10:00:00')
>>> ts.isocalendar()
datetime.IsoCalendarDate(year=2022, week=52, weekday=7)
```
