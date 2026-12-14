[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.MultiIndex.append

# pandas.MultiIndex.append

## `MultiIndex.append(other)`

Append a collection of Index options together.

**Parameters:**

**other** : Index or list/tuple of indices

**Returns:**

**Index**

The combined index.

**Examples**

```python
>>> mi = pd.MultiIndex.from_arrays([['a'], ['b']])
>>> mi
MultiIndex([('a', 'b')],
           )
>>> mi.append(mi)
MultiIndex([('a', 'b'), ('a', 'b')],
           )
```
