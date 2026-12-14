[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.RangeIndex](pandas.RangeIndex.md) » pandas.RangeIndex.start

# pandas.RangeIndex.start

## `property RangeIndex.start`

The value of the *start* parameter (`0` if this was not supplied).

**Examples**

```python
>>> idx = pd.RangeIndex(5)
>>> idx.start
0
```

```python
>>> idx = pd.RangeIndex(2, -10, -3)
>>> idx.start
2
```
