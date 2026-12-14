[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.insert

# pandas.Index.insert

## `Index.insert(loc, item)`

Make new Index inserting new item at location.

Follows Python numpy.insert semantics for negative values.

**Parameters:**

**loc** : int

**item** : object

**Returns:**

**Index**

**Examples**

```python
>>> idx = pd.Index(['a', 'b', 'c'])
>>> idx.insert(1, 'x')
Index(['a', 'x', 'b', 'c'], dtype='object')
```
