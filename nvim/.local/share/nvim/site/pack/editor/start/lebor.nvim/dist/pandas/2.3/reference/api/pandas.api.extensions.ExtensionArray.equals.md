[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Extensions](../extensions.md) » [pandas.api.extensions.ExtensionArray](pandas.api.extensions.ExtensionArray.md) » pandas.api.extensions.ExtensionArray.equals

# pandas.api.extensions.ExtensionArray.equals

## `ExtensionArray.equals(other)`

Return if another array is equivalent to this array.

Equivalent means that both arrays have the same shape and dtype, and all values compare equal. Missing values in the same location are considered equal (in contrast with normal equality).

**Parameters:**

**other** : ExtensionArray

Array to compare to this Array.

**Returns:**

**boolean**

Whether the arrays are equivalent.

**Examples**

```python
>>> arr1 = pd.array([1, 2, np.nan])
>>> arr2 = pd.array([1, 2, np.nan])
>>> arr1.equals(arr2)
True
```
