[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Extensions](../extensions.md) » [pandas.api.extensions.ExtensionArray](pandas.api.extensions.ExtensionArray.md) » pandas.api.extensions.ExtensionArray.isna

# pandas.api.extensions.ExtensionArray.isna

## `ExtensionArray.isna()`

A 1-D array indicating if each value is missing.

**Returns:**

**numpy.ndarray or pandas.api.extensions.ExtensionArray**

In most cases, this should return a NumPy ndarray. For exceptional cases like `SparseArray`, where returning an ndarray would be expensive, an ExtensionArray may be returned.

**Notes**

If returning an ExtensionArray, then

- `na_values._is_boolean` should be True
- *na_values* should implement [`ExtensionArray._reduce()`](pandas.api.extensions.ExtensionArray._reduce.md#pandas.api.extensions.ExtensionArray._reduce)
- `na_values.any` and `na_values.all` should be implemented

**Examples**

```python
>>> arr = pd.array([1, 2, np.nan, np.nan])
>>> arr.isna()
array([False, False,  True,  True])
```
