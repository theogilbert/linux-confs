[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.str.translate

# pandas.Series.str.translate

## `Series.str.translate(table)`

Map all characters in the string through the given mapping table.

Equivalent to standard [`str.translate()`](https://docs.python.org/3/library/stdtypes.html#str.translate).

**Parameters:**

**table** : dict

Table is a mapping of Unicode ordinals to Unicode ordinals, strings, or None. Unmapped characters are left untouched. Characters mapped to None are deleted. [`str.maketrans()`](https://docs.python.org/3/library/stdtypes.html#str.maketrans) is a helper function for making translation tables.

**Returns:**

**Series or Index**

**Examples**

```python
>>> ser = pd.Series(["El niño", "Françoise"])
>>> mytable = str.maketrans({'ñ': 'n', 'ç': 'c'})
>>> ser.str.translate(mytable)
0   El nino
1   Francoise
dtype: object
```
