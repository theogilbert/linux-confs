[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.sparse.npoints

# pandas.Series.sparse.npoints

## `Series.sparse.npoints`

The number of non- `fill_value` points.

**Examples**

```python
>>> from pandas.arrays import SparseArray
>>> s = SparseArray([0, 0, 1, 1, 1], fill_value=0)
>>> s.npoints
3
```
