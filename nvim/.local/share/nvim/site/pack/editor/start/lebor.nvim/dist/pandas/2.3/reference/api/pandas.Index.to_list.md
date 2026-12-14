[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.to_list

# pandas.Index.to_list

## `Index.to_list()`

Return a list of the values.

These are each a scalar type, which is a Python scalar (for str, int, float) or a pandas scalar (for Timestamp/Timedelta/Interval/Period)

**Returns:**

**list**

> **See also**
>
> **[`numpy.ndarray.tolist`](https://numpy.org/doc/stable/reference/generated/numpy.ndarray.tolist.html#numpy.ndarray.tolist)**
>
> Return the array as an a.ndim-levels deep nested list of Python scalars.

**Examples**

For Series

```python
>>> s = pd.Series([1, 2, 3])
>>> s.to_list()
[1, 2, 3]
```

For Index:

```python
>>> idx = pd.Index([1, 2, 3])
>>> idx
Index([1, 2, 3], dtype='int64')
```

```python
>>> idx.to_list()
[1, 2, 3]
```
