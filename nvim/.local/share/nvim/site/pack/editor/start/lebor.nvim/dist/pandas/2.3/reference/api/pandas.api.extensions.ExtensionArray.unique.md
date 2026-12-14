[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Extensions](../extensions.md) » [pandas.api.extensions.ExtensionArray](pandas.api.extensions.ExtensionArray.md) » pandas.api.extensions.ExtensionArray.unique

# pandas.api.extensions.ExtensionArray.unique

## `ExtensionArray.unique()`

Compute the ExtensionArray of unique values.

**Returns:**

**pandas.api.extensions.ExtensionArray**

**Examples**

```python
>>> arr = pd.array([1, 2, 3, 1, 2, 3])
>>> arr.unique()
<IntegerArray>
[1, 2, 3]
Length: 3, dtype: Int64
```
