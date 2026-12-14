[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Testing](../testing.md) » pandas.errors.InvalidColumnName

# pandas.errors.InvalidColumnName

## `exception pandas.errors.InvalidColumnName`

Warning raised by to_stata the column contains a non-valid stata name.

Because the column name is an invalid Stata variable, the name needs to be converted.

**Examples**

```python
>>> df = pd.DataFrame({"0categories": pd.Series([2, 2])})
>>> df.to_stata('test')
... # InvalidColumnName: Not all pandas column names were valid Stata variable...
```
