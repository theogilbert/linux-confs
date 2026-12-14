[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.FY5253Quarter.is_month_start

# pandas.tseries.offsets.FY5253Quarter.is_month_start

## `FY5253Quarter.is_month_start(ts)`

Return boolean whether a timestamp occurs on the month start.

**Examples**

```python
>>> ts = pd.Timestamp(2022, 1, 1)
>>> freq = pd.offsets.Hour(5)
>>> freq.is_month_start(ts)
True
```
