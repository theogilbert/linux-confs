[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.ravel

# pandas.Index.ravel

## `final Index.ravel(order='C')`

Return a view on self.

**Returns:**

**Index**

> **See also**
>
> **[`numpy.ndarray.ravel`](https://numpy.org/doc/stable/reference/generated/numpy.ndarray.ravel.html#numpy.ndarray.ravel)**
>
> Return a flattened array.

**Examples**

```python
>>> s = pd.Series([1, 2, 3], index=['a', 'b', 'c'])
>>> s.index.ravel()
Index(['a', 'b', 'c'], dtype='object')
```
