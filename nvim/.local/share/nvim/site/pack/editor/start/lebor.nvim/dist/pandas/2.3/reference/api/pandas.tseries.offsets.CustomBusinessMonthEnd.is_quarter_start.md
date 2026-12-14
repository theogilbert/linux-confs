[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.CustomBusinessMonthEnd.is_quarter_start

# pandas.tseries.offsets.CustomBusinessMonthEnd.is_quarter_start

## `CustomBusinessMonthEnd.is_quarter_start(ts)`

Return boolean whether a timestamp occurs on the quarter start.

**Examples**

```python
>>> ts = pd.Timestamp(2022, 1, 1)
>>> freq = pd.offsets.Hour(5)
>>> freq.is_quarter_start(ts)
True
```
