[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Extensions](../extensions.md) » [pandas.api.extensions.ExtensionArray](pandas.api.extensions.ExtensionArray.md) » pandas.api.extensions.ExtensionArray.duplicated

# pandas.api.extensions.ExtensionArray.duplicated

## `ExtensionArray.duplicated(keep='first')`

Return boolean ndarray denoting duplicate values.

**Parameters:**

**keep** : {‘first’, ‘last’, False}, default ‘first’

- `first` : Mark duplicates as `True` except for the first occurrence.
- `last` : Mark duplicates as `True` except for the last occurrence.
- False : Mark all duplicates as `True`.

**Returns:**

**ndarray\[bool\]**

**Examples**

```python
>>> pd.array([1, 1, 2, 3, 3], dtype="Int64").duplicated()
array([False,  True, False, False,  True])
```
