[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.TimedeltaIndex](pandas.TimedeltaIndex.md) » pandas.TimedeltaIndex.seconds

# pandas.TimedeltaIndex.seconds

## `property TimedeltaIndex.seconds`

Number of seconds (>= 0 and less than 1 day) for each element.

**Examples**

For Series:

```python
>>> ser = pd.Series(pd.to_timedelta([1, 2, 3], unit='s'))
>>> ser
0   0 days 00:00:01
1   0 days 00:00:02
2   0 days 00:00:03
dtype: timedelta64[ns]
>>> ser.dt.seconds
0    1
1    2
2    3
dtype: int32
```

For TimedeltaIndex:

```python
>>> tdelta_idx = pd.to_timedelta([1, 2, 3], unit='s')
>>> tdelta_idx
TimedeltaIndex(['0 days 00:00:01', '0 days 00:00:02', '0 days 00:00:03'],
               dtype='timedelta64[ns]', freq=None)
>>> tdelta_idx.seconds
Index([1, 2, 3], dtype='int32')
```
