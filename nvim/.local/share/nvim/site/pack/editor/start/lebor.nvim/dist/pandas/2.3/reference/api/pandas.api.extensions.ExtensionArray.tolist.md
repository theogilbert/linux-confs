[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Extensions](../extensions.md) » [pandas.api.extensions.ExtensionArray](pandas.api.extensions.ExtensionArray.md) » pandas.api.extensions.ExtensionArray.tolist

# pandas.api.extensions.ExtensionArray.tolist

## `ExtensionArray.tolist()`

Return a list of the values.

These are each a scalar type, which is a Python scalar (for str, int, float) or a pandas scalar (for Timestamp/Timedelta/Interval/Period)

**Returns:**

**list**

**Examples**

```python
>>> arr = pd.array([1, 2, 3])
>>> arr.tolist()
[1, 2, 3]
```
