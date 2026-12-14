[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.PeriodIndex](pandas.PeriodIndex.md) » pandas.PeriodIndex.is_leap_year

# pandas.PeriodIndex.is_leap_year

## `property PeriodIndex.is_leap_year`

Logical indicating if the date belongs to a leap year.

**Examples**

```python
>>> idx = pd.PeriodIndex(["2023", "2024", "2025"], freq="Y")
>>> idx.is_leap_year
array([False,  True, False])
```
