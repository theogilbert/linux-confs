[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.WeekOfMonth.copy

# pandas.tseries.offsets.WeekOfMonth.copy

## `WeekOfMonth.copy()`

Return a copy of the frequency.

**Examples**

```python
>>> freq = pd.DateOffset(1)
>>> freq_copy = freq.copy()
>>> freq is freq_copy
False
```
