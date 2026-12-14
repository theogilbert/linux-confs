[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.sparse.density

# pandas.DataFrame.sparse.density

## `DataFrame.sparse.density`

Ratio of non-sparse points to total (dense) data points.

**Examples**

```python
>>> df = pd.DataFrame({"A": pd.arrays.SparseArray([0, 1, 0, 1])})
>>> df.sparse.density
0.5
```
