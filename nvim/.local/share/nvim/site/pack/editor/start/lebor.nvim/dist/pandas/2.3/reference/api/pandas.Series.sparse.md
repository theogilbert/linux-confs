[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.sparse

# pandas.Series.sparse

## `Series.sparse()`

Accessor for SparseSparse from other sparse matrix data types.

**Examples**

```python
>>> ser = pd.Series([0, 0, 2, 2, 2], dtype="Sparse[int]")
>>> ser.sparse.density
0.6
>>> ser.sparse.sp_values
array([2, 2, 2])
```
