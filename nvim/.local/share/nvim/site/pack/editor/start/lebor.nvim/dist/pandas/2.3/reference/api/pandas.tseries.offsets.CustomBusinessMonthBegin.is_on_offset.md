[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.CustomBusinessMonthBegin.is_on_offset

# pandas.tseries.offsets.CustomBusinessMonthBegin.is_on_offset

## `CustomBusinessMonthBegin.is_on_offset(dt)`

Return boolean whether a timestamp intersects with this frequency.

**Parameters:**

**dt** : datetime.datetime

Timestamp to check intersections with frequency.

**Examples**

```python
>>> ts = pd.Timestamp(2022, 1, 1)
>>> freq = pd.offsets.Day(1)
>>> freq.is_on_offset(ts)
True
```

```python
>>> ts = pd.Timestamp(2022, 8, 6)
>>> ts.day_name()
'Saturday'
>>> freq = pd.offsets.BusinessDay(1)
>>> freq.is_on_offset(ts)
False
```
