[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.SemiMonthBegin.is_quarter_end

# pandas.tseries.offsets.SemiMonthBegin.is_quarter_end

## `SemiMonthBegin.is_quarter_end(ts)`

Return boolean whether a timestamp occurs on the quarter end.

**Examples**

```python
>>> ts = pd.Timestamp(2022, 1, 1)
>>> freq = pd.offsets.Hour(5)
>>> freq.is_quarter_end(ts)
False
```
