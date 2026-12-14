[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Testing](../testing.md) » pandas.errors.ValueLabelTypeMismatch

# pandas.errors.ValueLabelTypeMismatch

## `exception pandas.errors.ValueLabelTypeMismatch`

Warning raised by to_stata on a category column that contains non-string values.

**Examples**

```python
>>> df = pd.DataFrame({"categories": pd.Series(["a", 2], dtype="category")})
>>> df.to_stata('test')
... # ValueLabelTypeMismatch: Stata value labels (pandas categories) must be str...
```
