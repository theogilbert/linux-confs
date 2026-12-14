[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.IntervalIndex.get_loc

# pandas.IntervalIndex.get_loc

## `IntervalIndex.get_loc(key)`

Get integer location, slice or boolean mask for requested label.

**Parameters:**

**key** : label

**Returns:**

**int if unique index, slice if monotonic index, else mask**

**Examples**

```python
>>> i1, i2 = pd.Interval(0, 1), pd.Interval(1, 2)
>>> index = pd.IntervalIndex([i1, i2])
>>> index.get_loc(1)
0
```

You can also supply a point inside an interval.

```python
>>> index.get_loc(1.5)
1
```

If a label is in several intervals, you get the locations of all the relevant intervals.

```python
>>> i3 = pd.Interval(0, 2)
>>> overlapping_index = pd.IntervalIndex([i1, i2, i3])
>>> overlapping_index.get_loc(0.5)
array([ True, False,  True])
```

Only exact matches will be returned if an interval is provided.

```python
>>> index.get_loc(pd.Interval(0, 1))
0
```
