[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.PeriodIndex](pandas.PeriodIndex.md) » pandas.PeriodIndex.day_of_week

# pandas.PeriodIndex.day_of_week

## `property PeriodIndex.day_of_week`

The day of the week with Monday=0, Sunday=6.

**Examples**

```python
>>> idx = pd.PeriodIndex(["2023-01-01", "2023-01-02", "2023-01-03"], freq="D")
>>> idx.weekday
Index([6, 0, 1], dtype='int64')
```
