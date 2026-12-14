[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.PeriodIndex](pandas.PeriodIndex.md) » pandas.PeriodIndex.weekofyear

# pandas.PeriodIndex.weekofyear

## `property PeriodIndex.weekofyear`

The week ordinal of the year.

**Examples**

```python
>>> idx = pd.PeriodIndex(["2023-01", "2023-02", "2023-03"], freq="M")
>>> idx.week  # It can be written `weekofyear`
Index([5, 9, 13], dtype='int64')
```
