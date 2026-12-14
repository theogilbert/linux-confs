[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Testing](../testing.md) » pandas.errors.CategoricalConversionWarning

# pandas.errors.CategoricalConversionWarning

## `exception pandas.errors.CategoricalConversionWarning`

Warning is raised when reading a partial labeled Stata file using a iterator.

**Examples**

```python
>>> from pandas.io.stata import StataReader
>>> with StataReader('dta_file', chunksize=2) as reader:
...   for i, block in enumerate(reader):
...      print(i, block)
... # CategoricalConversionWarning: One or more series with value labels...
```
