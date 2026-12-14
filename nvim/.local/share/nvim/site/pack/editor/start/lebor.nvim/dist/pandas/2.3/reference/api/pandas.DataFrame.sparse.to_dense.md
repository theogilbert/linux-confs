[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.sparse.to_dense

# pandas.DataFrame.sparse.to_dense

## `DataFrame.sparse.to_dense()`

Convert a DataFrame with sparse values to dense.

**Returns:**

**DataFrame**

A DataFrame with the same values stored as dense arrays.

**Examples**

```python
>>> df = pd.DataFrame({"A": pd.arrays.SparseArray([0, 1, 0])})
>>> df.sparse.to_dense()
   A
0  0
1  1
2  0
```
