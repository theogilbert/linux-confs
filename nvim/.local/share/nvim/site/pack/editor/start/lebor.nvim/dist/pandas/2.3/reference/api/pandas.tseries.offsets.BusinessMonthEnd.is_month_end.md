[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.BusinessMonthEnd.is_month_end

# pandas.tseries.offsets.BusinessMonthEnd.is_month_end

## `BusinessMonthEnd.is_month_end(ts)`

Return boolean whether a timestamp occurs on the month end.

**Examples**

```python
>>> ts = pd.Timestamp(2022, 1, 1)
>>> freq = pd.offsets.Hour(5)
>>> freq.is_month_end(ts)
False
```
