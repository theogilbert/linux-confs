[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Extensions](../extensions.md) » [pandas.api.extensions.ExtensionArray](pandas.api.extensions.ExtensionArray.md) » pandas.api.extensions.ExtensionArray.view

# pandas.api.extensions.ExtensionArray.view

## `ExtensionArray.view(dtype=None)`

Return a view on the array.

**Parameters:**

**dtype** : str, np.dtype, or ExtensionDtype, optional

Default None.

**Returns:**

**ExtensionArray or np.ndarray**

A view on the [`ExtensionArray`](pandas.api.extensions.ExtensionArray.md#pandas.api.extensions.ExtensionArray)’s data.

**Examples**

This gives view on the underlying data of an `ExtensionArray` and is not a copy. Modifications on either the view or the original `ExtensionArray` will be reflectd on the underlying data:

```python
>>> arr = pd.array([1, 2, 3])
>>> arr2 = arr.view()
>>> arr[0] = 2
>>> arr2
<IntegerArray>
[2, 2, 3]
Length: 3, dtype: Int64
```
