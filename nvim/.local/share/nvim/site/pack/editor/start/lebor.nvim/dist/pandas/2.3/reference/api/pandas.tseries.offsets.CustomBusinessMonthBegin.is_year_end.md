[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.CustomBusinessMonthBegin.is_year_end

# pandas.tseries.offsets.CustomBusinessMonthBegin.is_year_end

## `CustomBusinessMonthBegin.is_year_end(ts)`

Return boolean whether a timestamp occurs on the year end.

**Examples**

```python
>>> ts = pd.Timestamp(2022, 1, 1)
>>> freq = pd.offsets.Hour(5)
>>> freq.is_year_end(ts)
False
```
