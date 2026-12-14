[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Extensions](../extensions.md) » [pandas.api.extensions.ExtensionArray](pandas.api.extensions.ExtensionArray.md) » pandas.api.extensions.ExtensionArray.dropna

# pandas.api.extensions.ExtensionArray.dropna

## `ExtensionArray.dropna()`

Return ExtensionArray without NA values.

**Returns:**

**Examples**

```python
>>> pd.array([1, 2, np.nan]).dropna()
<IntegerArray>
[1, 2]
Length: 2, dtype: Int64
```
