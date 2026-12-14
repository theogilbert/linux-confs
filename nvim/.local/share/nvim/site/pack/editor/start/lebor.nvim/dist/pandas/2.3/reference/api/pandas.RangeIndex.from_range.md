[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.RangeIndex](pandas.RangeIndex.md) » pandas.RangeIndex.from_range

# pandas.RangeIndex.from_range

## `classmethod RangeIndex.from_range(data, name=None, dtype=None)`

Create [`pandas.RangeIndex`](pandas.RangeIndex.md#pandas.RangeIndex) from a `range` object.

**Returns:**

**RangeIndex**

**Examples**

```python
>>> pd.RangeIndex.from_range(range(5))
RangeIndex(start=0, stop=5, step=1)
```

```python
>>> pd.RangeIndex.from_range(range(2, -10, -3))
RangeIndex(start=2, stop=-10, step=-3)
```
