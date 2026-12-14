[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.DataFrame.sparse

# pandas.DataFrame.sparse

## `DataFrame.sparse()`

DataFrame accessor for sparse data.

**Examples**

```python
>>> df = pd.DataFrame({"a": [1, 2, 0, 0],
...                   "b": [3, 0, 0, 4]}, dtype="Sparse[int]")
>>> df.sparse.density
0.5
```
