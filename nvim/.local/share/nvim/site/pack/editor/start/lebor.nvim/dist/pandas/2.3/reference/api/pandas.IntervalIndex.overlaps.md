[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.IntervalIndex](pandas.IntervalIndex.md) » pandas.IntervalIndex.overlaps

# pandas.IntervalIndex.overlaps

## `IntervalIndex.overlaps(*args, **kwargs)`

Check elementwise if an Interval overlaps the values in the IntervalArray.

Two intervals overlap if they share a common point, including closed endpoints. Intervals that only have an open endpoint in common do not overlap.

**Parameters:**

**other** : IntervalArray

Interval to check against for an overlap.

**Returns:**

**ndarray**

Boolean array positionally indicating where an overlap occurs.

> **See also**
>
> **[`Interval.overlaps`](pandas.Interval.overlaps.md#pandas.Interval.overlaps)**
>
> Check whether two Interval objects overlap.

**Examples**

```python
>>> data = [(0, 1), (1, 3), (2, 4)]
>>> intervals = pd.arrays.IntervalArray.from_tuples(data)
>>> intervals
<IntervalArray>
[(0, 1], (1, 3], (2, 4]]
Length: 3, dtype: interval[int64, right]
```

```python
>>> intervals.overlaps(pd.Interval(0.5, 1.5))
array([ True,  True, False])
```

Intervals that share closed endpoints overlap:

```python
>>> intervals.overlaps(pd.Interval(1, 3, closed='left'))
array([ True,  True, True])
```

Intervals that only have an open endpoint in common do not overlap:

```python
>>> intervals.overlaps(pd.Interval(1, 2, closed='right'))
array([False,  True, False])
```
