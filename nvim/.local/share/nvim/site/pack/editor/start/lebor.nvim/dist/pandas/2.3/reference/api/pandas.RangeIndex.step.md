[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.RangeIndex](pandas.RangeIndex.md) » pandas.RangeIndex.step

# pandas.RangeIndex.step

## `property RangeIndex.step`

The value of the *step* parameter (`1` if this was not supplied).

**Examples**

```python
>>> idx = pd.RangeIndex(5)
>>> idx.step
1
```

```python
>>> idx = pd.RangeIndex(2, -10, -3)
>>> idx.step
-3
```

Even if [`pandas.RangeIndex`](pandas.RangeIndex.md#pandas.RangeIndex) is empty, `step` is still `1` if not supplied.

```python
>>> idx = pd.RangeIndex(1, 0)
>>> idx.step
1
```
