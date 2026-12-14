[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.arrays.FloatingArray

# pandas.arrays.FloatingArray

## `class pandas.arrays.FloatingArray(values, mask, copy=False)`

Array of floating (optional missing) values.

> **Warning**
>
> FloatingArray is currently experimental, and its API or internal implementation may change without warning. Especially the behaviour regarding NaN (distinct from NA missing values) is subject to change.

We represent a FloatingArray with 2 numpy arrays:

- data: contains a numpy float array of the appropriate dtype
- mask: a boolean array holding a mask on the data, True is missing

To construct an FloatingArray from generic array-like input, use [`pandas.array()`](pandas.array.md#pandas.array) with one of the float dtypes (see examples).

See [Nullable integer data type](../../user_guide/integer_na.md#integer-na) for more.

**Parameters:**

**values** : numpy.ndarray

A 1-d float-dtype array.

**mask** : numpy.ndarray

A 1-d boolean-dtype array indicating missing values.

**copy** : bool, default False

Whether to copy the *values* and *mask*.

**Attributes**

| **None** |  |
| --- | --- |

**Methods**

| **None** |  |
| --- | --- |

**Returns:**

**FloatingArray**

**Examples**

Create an FloatingArray with [`pandas.array()`](pandas.array.md#pandas.array):

```python
>>> pd.array([0.1, None, 0.3], dtype=pd.Float32Dtype())
<FloatingArray>
[0.1, <NA>, 0.3]
Length: 3, dtype: Float32
```

String aliases for the dtypes are also available. They are capitalized.

```python
>>> pd.array([0.1, None, 0.3], dtype="Float32")
<FloatingArray>
[0.1, <NA>, 0.3]
Length: 3, dtype: Float32
```
