[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.list.flatten

# pandas.Series.list.flatten

## `Series.list.flatten()`

Flatten list values.

**Returns:**

**pandas.Series**

The data from all lists in the series flattened.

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
>>> s.list.flatten()
0    1
1    2
2    3
3    3
dtype: int64[pyarrow]
```
