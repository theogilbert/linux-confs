[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Extensions](../extensions.md) » [pandas.api.extensions.ExtensionArray](pandas.api.extensions.ExtensionArray.md) » pandas.api.extensions.ExtensionArray.\_concat_same_type

# pandas.api.extensions.ExtensionArray.\_concat_same_type

## `classmethod ExtensionArray._concat_same_type(to_concat)`

Concatenate multiple array of this dtype.

**Parameters:**

**to_concat** : sequence of this type

**Returns:**

**ExtensionArray**

**Examples**

```python
>>> arr1 = pd.array([1, 2, 3])
>>> arr2 = pd.array([4, 5, 6])
>>> pd.arrays.IntegerArray._concat_same_type([arr1, arr2])
<IntegerArray>
[1, 2, 3, 4, 5, 6]
Length: 6, dtype: Int64
```
