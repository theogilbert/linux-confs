[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.RangeIndex](pandas.RangeIndex.md) » pandas.RangeIndex.stop

# pandas.RangeIndex.stop

## `property RangeIndex.stop`

The value of the *stop* parameter.

**Examples**

```python
>>> idx = pd.RangeIndex(5)
>>> idx.stop
5
```

```python
>>> idx = pd.RangeIndex(2, -10, -3)
>>> idx.stop
-10
```
