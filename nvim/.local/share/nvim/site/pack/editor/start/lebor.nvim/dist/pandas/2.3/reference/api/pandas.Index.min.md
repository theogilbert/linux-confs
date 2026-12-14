[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.min

# pandas.Index.min

## `Index.min(axis=None, skipna=True, *args, **kwargs)`

Return the minimum value of the Index.

**Parameters:**

**axis** : {None}

Dummy argument for consistency with Series.

**skipna** : bool, default True

Exclude NA/null values when showing the result.

**\*args, \*\*kwargs**

Additional arguments and keywords for compatibility with NumPy.

**Returns:**

**scalar**

Minimum value.

> **See also**
>
> **[`Index.max`](pandas.Index.max.md#pandas.Index.max)**
>
> Return the maximum value of the object.
>
> **[`Series.min`](pandas.Series.min.md#pandas.Series.min)**
>
> Return the minimum value in a Series.
>
> **[`DataFrame.min`](pandas.DataFrame.min.md#pandas.DataFrame.min)**
>
> Return the minimum values in a DataFrame.

**Examples**

```python
>>> idx = pd.Index([3, 2, 1])
>>> idx.min()
1
```

```python
>>> idx = pd.Index(['c', 'b', 'a'])
>>> idx.min()
'a'
```

For a MultiIndex, the minimum is determined lexicographically.

```python
>>> idx = pd.MultiIndex.from_product([('a', 'b'), (2, 1)])
>>> idx.min()
('a', 1)
```
