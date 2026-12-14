[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.str.normalize

# pandas.Series.str.normalize

## `Series.str.normalize(form)`

Return the Unicode normal form for the strings in the Series/Index.

For more information on the forms, see the [`unicodedata.normalize()`](https://docs.python.org/3/library/unicodedata.html#unicodedata.normalize).

**Parameters:**

**form** : {‘NFC’, ‘NFKC’, ‘NFD’, ‘NFKD’}

Unicode form.

**Returns:**

**Series/Index of objects**

**Examples**

```python
>>> ser = pd.Series(['ñ'])
>>> ser.str.normalize('NFC') == ser.str.normalize('NFD')
0   False
dtype: bool
```
