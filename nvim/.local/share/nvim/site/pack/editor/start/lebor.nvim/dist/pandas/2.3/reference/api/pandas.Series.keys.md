[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.keys

# pandas.Series.keys

## `Series.keys()`

Return alias for index.

**Returns:**

**Index**

Index of the Series.

**Examples**

```python
>>> s = pd.Series([1, 2, 3], index=[0, 1, 2])
>>> s.keys()
Index([0, 1, 2], dtype='int64')
```
