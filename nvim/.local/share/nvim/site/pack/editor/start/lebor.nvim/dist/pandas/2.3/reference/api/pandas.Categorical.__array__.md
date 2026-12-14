[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » [pandas.Categorical](pandas.Categorical.md) » pandas.Categorical.\_\_array\_\_

# pandas.Categorical.\_\_array\_\_

## `Categorical.__array__(dtype=None, copy=None)`

The numpy array interface.

Users should not call this directly. Rather, it is invoked by [`numpy.array()`](https://numpy.org/doc/stable/reference/generated/numpy.array.html#numpy.array) and [`numpy.asarray()`](https://numpy.org/doc/stable/reference/generated/numpy.asarray.html#numpy.asarray).

**Parameters:**

**dtype** : np.dtype or None

Specifies the the dtype for the array.

**copy** : bool or None, optional

See [`numpy.asarray()`](https://numpy.org/doc/stable/reference/generated/numpy.asarray.html#numpy.asarray).

**Returns:**

**numpy.array**

A numpy array of either the specified dtype or, if dtype==None (default), the same dtype as categorical.categories.dtype.

**Examples**

```python
>>> cat = pd.Categorical(['a', 'b'], ordered=True)
```

The following calls `cat.__array__`

```python
>>> np.asarray(cat)
array(['a', 'b'], dtype=object)
```
