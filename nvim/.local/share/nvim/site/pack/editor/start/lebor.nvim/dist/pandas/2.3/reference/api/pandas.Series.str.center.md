[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.str.center

# pandas.Series.str.center

## `Series.str.center(width, fillchar=' ')`

Pad left and right side of strings in the Series/Index.

Equivalent to [`str.center()`](https://docs.python.org/3/library/stdtypes.html#str.center).

**Parameters:**

**width** : int

Minimum width of resulting string; additional characters will be filled with `fillchar`.

**fillchar** : str

Additional character for filling, default is whitespace.

**Returns:**

**Series/Index of objects.**

**Examples**

For Series.str.center:

```python
>>> ser = pd.Series(['dog', 'bird', 'mouse'])
>>> ser.str.center(8, fillchar='.')
0   ..dog...
1   ..bird..
2   .mouse..
dtype: object
```

For Series.str.ljust:

```python
>>> ser = pd.Series(['dog', 'bird', 'mouse'])
>>> ser.str.ljust(8, fillchar='.')
0   dog.....
1   bird....
2   mouse...
dtype: object
```

For Series.str.rjust:

```python
>>> ser = pd.Series(['dog', 'bird', 'mouse'])
>>> ser.str.rjust(8, fillchar='.')
0   .....dog
1   ....bird
2   ...mouse
dtype: object
```
