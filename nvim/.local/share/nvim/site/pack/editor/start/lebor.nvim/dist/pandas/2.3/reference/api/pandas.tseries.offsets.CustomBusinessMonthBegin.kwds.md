[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.CustomBusinessMonthBegin.kwds

# pandas.tseries.offsets.CustomBusinessMonthBegin.kwds

## `CustomBusinessMonthBegin.kwds`

Return a dict of extra parameters for the offset.

**Examples**

```python
>>> pd.DateOffset(5).kwds
{}
```

```python
>>> pd.offsets.FY5253Quarter().kwds
{'weekday': 0,
 'startingMonth': 1,
 'qtr_with_extra_week': 1,
 'variation': 'nearest'}
```
