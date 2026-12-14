[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.append

# pandas.Index.append

## `Index.append(other)`

Append a collection of Index options together.

**Parameters:**

**other** : Index or list/tuple of indices

**Returns:**

**Index**

**Examples**

```python
>>> idx = pd.Index([1, 2, 3])
>>> idx.append(pd.Index([4]))
Index([1, 2, 3, 4], dtype='int64')
```
