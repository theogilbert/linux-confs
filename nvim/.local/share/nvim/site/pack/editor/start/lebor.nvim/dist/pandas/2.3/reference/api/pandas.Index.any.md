[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.any

# pandas.Index.any

## `Index.any(*args, **kwargs)`

Return whether any element is Truthy.

**Parameters:**

**\*args**

Required for compatibility with numpy.

**\*\*kwargs**

Required for compatibility with numpy.

**Returns:**

**bool or array-like (if axis is specified)**

A single element array-like may be converted to bool.

> **See also**
>
> **[`Index.all`](pandas.Index.all.md#pandas.Index.all)**
>
> Return whether all elements are True.
>
> **[`Series.all`](pandas.Series.all.md#pandas.Series.all)**
>
> Return whether all elements are True.

**Notes**

Not a Number (NaN), positive infinity and negative infinity evaluate to True because these are not equal to zero.

**Examples**

```python
>>> index = pd.Index([0, 1, 2])
>>> index.any()
True
```

```python
>>> index = pd.Index([0, 0, 0])
>>> index.any()
False
```
