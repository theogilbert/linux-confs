[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.str.encode

# pandas.Series.str.encode

## `Series.str.encode(encoding, errors='strict')`

Encode character string in the Series/Index using indicated encoding.

Equivalent to [`str.encode()`](https://docs.python.org/3/library/stdtypes.html#str.encode).

**Parameters:**

**encoding** : str

**errors** : str, optional

**Returns:**

**Series/Index of objects**

**Examples**

```python
>>> ser = pd.Series(['cow', '123', '()'])
>>> ser.str.encode(encoding='ascii')
0     b'cow'
1     b'123'
2      b'()'
dtype: object
```
