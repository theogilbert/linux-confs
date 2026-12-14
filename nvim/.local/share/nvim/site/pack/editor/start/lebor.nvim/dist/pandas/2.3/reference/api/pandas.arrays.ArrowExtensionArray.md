[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.arrays.ArrowExtensionArray

# pandas.arrays.ArrowExtensionArray

## `class pandas.arrays.ArrowExtensionArray(values)`

Pandas ExtensionArray backed by a PyArrow ChunkedArray.

> **Warning**
>
> ArrowExtensionArray is considered experimental. The implementation and parts of the API may change without warning.

**Parameters:**

**values** : pyarrow.Array or pyarrow.ChunkedArray

**Attributes**

| **None** |  |
| --- | --- |

**Methods**

| **None** |  |
| --- | --- |

**Returns:**

**ArrowExtensionArray**

**Notes**

Most methods are implemented using [pyarrow compute functions.](https://arrow.apache.org/docs/python/api/compute.html) Some methods may either raise an exception or raise a `PerformanceWarning` if an associated compute function is not available based on the installed version of PyArrow.

Please install the latest version of PyArrow to enable the best functionality and avoid potential bugs in prior versions of PyArrow.

**Examples**

Create an ArrowExtensionArray with [`pandas.array()`](pandas.array.md#pandas.array):

```python
>>> pd.array([1, 1, None], dtype="int64[pyarrow]")
<ArrowExtensionArray>
[1, 1, <NA>]
Length: 3, dtype: int64[pyarrow]
```
