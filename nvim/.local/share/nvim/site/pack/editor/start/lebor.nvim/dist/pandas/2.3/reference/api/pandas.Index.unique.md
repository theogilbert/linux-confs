[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.unique

# pandas.Index.unique

## `Index.unique(level=None)`

Return unique values in the index.

Unique values are returned in order of appearance, this does NOT sort.

**Parameters:**

**level** : int or hashable, optional

Only return values from specified level (for MultiIndex). If int, gets the level by integer position, else by level name.

**Returns:**

**Index**

> **See also**
>
> **[`unique`](pandas.unique.md#pandas.unique)**
>
> Numpy array of unique values in that column.
>
> **[`Series.unique`](pandas.Series.unique.md#pandas.Series.unique)**
>
> Return unique values of Series object.

**Examples**

```python
>>> idx = pd.Index([1, 1, 2, 3, 3])
>>> idx.unique()
Index([1, 2, 3], dtype='int64')
```
