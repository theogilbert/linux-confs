[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.IntervalIndex](pandas.IntervalIndex.md) » pandas.IntervalIndex.set_closed

# pandas.IntervalIndex.set_closed

## `IntervalIndex.set_closed(*args, **kwargs)`

Return an identical IntervalArray closed on the specified side.

**Parameters:**

**closed** : {‘left’, ‘right’, ‘both’, ‘neither’}

Whether the intervals are closed on the left-side, right-side, both or neither.

**Returns:**

**IntervalArray**

**Examples**

```python
>>> index = pd.arrays.IntervalArray.from_breaks(range(4))
>>> index
<IntervalArray>
[(0, 1], (1, 2], (2, 3]]
Length: 3, dtype: interval[int64, right]
>>> index.set_closed('both')
<IntervalArray>
[[0, 1], [1, 2], [2, 3]]
Length: 3, dtype: interval[int64, both]
```
