[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.PeriodIndex](pandas.PeriodIndex.md) » pandas.PeriodIndex.second

# pandas.PeriodIndex.second

## `property PeriodIndex.second`

The second of the period.

**Examples**

```python
>>> idx = pd.PeriodIndex(["2023-01-01 10:00:30",
...                       "2023-01-01 10:00:31"], freq='s')
>>> idx.second
Index([30, 31], dtype='int64')
```
