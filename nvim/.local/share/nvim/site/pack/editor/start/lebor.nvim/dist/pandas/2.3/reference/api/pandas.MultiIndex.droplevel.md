[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.MultiIndex](pandas.MultiIndex.md) » pandas.MultiIndex.droplevel

# pandas.MultiIndex.droplevel

## `MultiIndex.droplevel(level=0)`

Return index with requested level(s) removed.

If resulting index has only 1 level left, the result will be of Index type, not MultiIndex. The original index is not modified inplace.

**Parameters:**

**level** : int, str, or list-like, default 0

If a string is given, must be the name of a level If list-like, elements must be names or indexes of levels.

**Returns:**

**Index or MultiIndex**

**Examples**

```python
>>> mi = pd.MultiIndex.from_arrays(
... [[1, 2], [3, 4], [5, 6]], names=['x', 'y', 'z'])
>>> mi
MultiIndex([(1, 3, 5),
            (2, 4, 6)],
           names=['x', 'y', 'z'])
```

```python
>>> mi.droplevel()
MultiIndex([(3, 5),
            (4, 6)],
           names=['y', 'z'])
```

```python
>>> mi.droplevel(2)
MultiIndex([(1, 3),
            (2, 4)],
           names=['x', 'y'])
```

```python
>>> mi.droplevel('z')
MultiIndex([(1, 3),
            (2, 4)],
           names=['x', 'y'])
```

```python
>>> mi.droplevel(['x', 'y'])
Index([5, 6], dtype='int64', name='z')
```
