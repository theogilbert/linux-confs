[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.argsort

# pandas.Index.argsort

## `Index.argsort(*args, **kwargs)`

Return the integer indices that would sort the index.

**Parameters:**

**\*args**

Passed to *numpy.ndarray.argsort*.

**\*\*kwargs**

Passed to *numpy.ndarray.argsort*.

**Returns:**

**np.ndarray\[np.intp\]**

Integer indices that would sort the index if used as an indexer.

> **See also**
>
> **[`numpy.argsort`](https://numpy.org/doc/stable/reference/generated/numpy.argsort.html#numpy.argsort)**
>
> Similar method for NumPy arrays.
>
> **[`Index.sort_values`](pandas.Index.sort_values.md#pandas.Index.sort_values)**
>
> Return sorted copy of Index.

**Examples**

```python
>>> idx = pd.Index(['b', 'a', 'd', 'c'])
>>> idx
Index(['b', 'a', 'd', 'c'], dtype='object')
```

```python
>>> order = idx.argsort()
>>> order
array([1, 0, 3, 2])
```

```python
>>> idx[order]
Index(['a', 'b', 'c', 'd'], dtype='object')
```
