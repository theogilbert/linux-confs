[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.CustomBusinessMonthBegin.is_anchored

# pandas.tseries.offsets.CustomBusinessMonthBegin.is_anchored

## `CustomBusinessMonthBegin.is_anchored()`

Return boolean whether the frequency is a unit frequency (n=1).

*Deprecated since version 2.2.0:* is_anchored is deprecated and will be removed in a future version. Use `obj.n == 1` instead.

**Examples**

```python
>>> pd.DateOffset().is_anchored()
True
>>> pd.DateOffset(2).is_anchored()
False
```
