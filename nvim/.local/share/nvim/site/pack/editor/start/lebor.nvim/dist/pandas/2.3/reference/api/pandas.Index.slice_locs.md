[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.slice_locs

# pandas.Index.slice_locs

## `Index.slice_locs(start=None, end=None, step=None)`

Compute slice locations for input labels.

**Parameters:**

**start** : label, default None

If None, defaults to the beginning.

**end** : label, default None

If None, defaults to the end.

**step** : int, defaults None

If None, defaults to 1.

**Returns:**

**tuple\[int, int\]**

> **See also**
>
> **[`Index.get_loc`](pandas.Index.get_loc.md#pandas.Index.get_loc)**
>
> Get location for a single label.

**Notes**

This method only works if the index is monotonic or unique.

**Examples**

```python
>>> idx = pd.Index(list('abcd'))
>>> idx.slice_locs(start='b', end='c')
(1, 3)
```
