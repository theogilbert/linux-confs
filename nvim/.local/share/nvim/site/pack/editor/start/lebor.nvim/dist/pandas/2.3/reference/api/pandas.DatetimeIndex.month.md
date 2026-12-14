[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.DatetimeIndex](pandas.DatetimeIndex.md) » pandas.DatetimeIndex.month

# pandas.DatetimeIndex.month

## `property DatetimeIndex.month`

The month as January=1, December=12.

**Examples**

```python
>>> datetime_series = pd.Series(
...     pd.date_range("2000-01-01", periods=3, freq="ME")
... )
>>> datetime_series
0   2000-01-31
1   2000-02-29
2   2000-03-31
dtype: datetime64[ns]
>>> datetime_series.dt.month
0    1
1    2
2    3
dtype: int32
```
