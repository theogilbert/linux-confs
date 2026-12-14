[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.arrays.BooleanArray

# pandas.arrays.BooleanArray

## `class pandas.arrays.BooleanArray(values, mask, copy=False)`

Array of boolean (True/False) data with missing values.

This is a pandas Extension array for boolean data, under the hood represented by 2 numpy arrays: a boolean array with the data and a boolean array with the mask (True indicating missing).

BooleanArray implements Kleene logic (sometimes called three-value logic) for logical operations. See [Kleene logical operations](../../user_guide/boolean.md#boolean-kleene) for more.

To construct an BooleanArray from generic array-like input, use [`pandas.array()`](pandas.array.md#pandas.array) specifying `dtype="boolean"` (see examples below).

> **Warning**
>
> BooleanArray is considered experimental. The implementation and parts of the API may change without warning.

**Parameters:**

**values** : numpy.ndarray

A 1-d boolean-dtype array with the data.

**mask** : numpy.ndarray

A 1-d boolean-dtype array indicating missing values (True indicates missing).

**copy** : bool, default False

Whether to copy the *values* and *mask* arrays.

**Attributes**

| **None** |  |
| --- | --- |

**Methods**

| **None** |  |
| --- | --- |

**Returns:**

**BooleanArray**

**Examples**

Create an BooleanArray with [`pandas.array()`](pandas.array.md#pandas.array):

```python
>>> pd.array([True, False, None], dtype="boolean")
<BooleanArray>
[True, False, <NA>]
Length: 3, dtype: boolean
```
