[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.sparse.density

# pandas.Series.sparse.density

## `Series.sparse.density`

The percent of non- `fill_value` points, as decimal.

**Examples**

```python
>>> from pandas.arrays import SparseArray
>>> s = SparseArray([0, 0, 1, 1, 1], fill_value=0)
>>> s.density
0.6
```
