[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Extensions](../extensions.md) » [pandas.api.extensions.ExtensionArray](pandas.api.extensions.ExtensionArray.md) » pandas.api.extensions.ExtensionArray.ravel

# pandas.api.extensions.ExtensionArray.ravel

## `ExtensionArray.ravel(order='C')`

Return a flattened view on this array.

**Parameters:**

**order** : {None, ‘C’, ‘F’, ‘A’, ‘K’}, default ‘C’

**Returns:**

**ExtensionArray**

**Notes**

- Because ExtensionArrays are 1D-only, this is a no-op.
- The “order” argument is ignored, is for compatibility with NumPy.

**Examples**

```python
>>> pd.array([1, 2, 3]).ravel()
<IntegerArray>
[1, 2, 3]
Length: 3, dtype: Int64
```
