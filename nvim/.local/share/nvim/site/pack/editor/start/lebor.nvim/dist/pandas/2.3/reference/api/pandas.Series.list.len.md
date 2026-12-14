[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.list.len

# pandas.Series.list.len

## `Series.list.len()`

Return the length of each list in the Series.

**Returns:**

**pandas.Series**

The length of each list.

**Examples**

```python
>>> import pyarrow as pa
>>> s = pd.Series(
...     [
...         [1, 2, 3],
...         [3],
...     ],
...     dtype=pd.ArrowDtype(pa.list_(
...         pa.int64()
...     ))
... )
>>> s.list.len()
0    3
1    1
dtype: int32[pyarrow]
```
