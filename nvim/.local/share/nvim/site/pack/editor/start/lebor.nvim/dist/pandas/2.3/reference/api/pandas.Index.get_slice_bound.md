[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.get_slice_bound

# pandas.Index.get_slice_bound

## `Index.get_slice_bound(label, side)`

Calculate slice bound that corresponds to given label.

Returns leftmost (one-past-the-rightmost if `side=='right'`) position of given label.

**Parameters:**

**label** : object

**side** : {‘left’, ‘right’}

**Returns:**

**int**

Index of label.

> **See also**
>
> **[`Index.get_loc`](pandas.Index.get_loc.md#pandas.Index.get_loc)**
>
> Get integer location, slice or boolean mask for requested label.

**Examples**

```python
>>> idx = pd.RangeIndex(5)
>>> idx.get_slice_bound(3, 'left')
3
```

```python
>>> idx.get_slice_bound(3, 'right')
4
```

If `label` is non-unique in the index, an error will be raised.

```python
>>> idx_duplicate = pd.Index(['a', 'b', 'a', 'c', 'd'])
>>> idx_duplicate.get_slice_bound('a', 'left')
Traceback (most recent call last):
KeyError: Cannot get left slice bound for non-unique label: 'a'
```
