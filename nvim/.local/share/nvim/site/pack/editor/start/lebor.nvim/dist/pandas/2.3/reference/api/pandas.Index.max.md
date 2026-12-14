[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.max

# pandas.Index.max

## `Index.max(axis=None, skipna=True, *args, **kwargs)`

Return the maximum value of the Index.

**Parameters:**

**axis** : int, optional

For compatibility with NumPy. Only 0 or None are allowed.

**skipna** : bool, default True

Exclude NA/null values when showing the result.

**\*args, \*\*kwargs**

Additional arguments and keywords for compatibility with NumPy.

**Returns:**

**scalar**

Maximum value.

> **See also**
>
> **[`Index.min`](pandas.Index.min.md#pandas.Index.min)**
>
> Return the minimum value in an Index.
>
> **[`Series.max`](pandas.Series.max.md#pandas.Series.max)**
>
> Return the maximum value in a Series.
>
> **[`DataFrame.max`](pandas.DataFrame.max.md#pandas.DataFrame.max)**
>
> Return the maximum values in a DataFrame.

**Examples**

```python
>>> idx = pd.Index([3, 2, 1])
>>> idx.max()
3
```

```python
>>> idx = pd.Index(['c', 'b', 'a'])
>>> idx.max()
'c'
```

For a MultiIndex, the maximum is determined lexicographically.

```python
>>> idx = pd.MultiIndex.from_product([('a', 'b'), (2, 1)])
>>> idx.max()
('b', 2)
```
