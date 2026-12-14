[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.str.partition

# pandas.Series.str.partition

## `Series.str.partition(sep=' ', expand=True)`

Split the string at the first occurrence of *sep*.

This method splits the string at the first occurrence of *sep*, and returns 3 elements containing the part before the separator, the separator itself, and the part after the separator. If the separator is not found, return 3 elements containing the string itself, followed by two empty strings.

**Parameters:**

**sep** : str, default whitespace

String to split on.

**expand** : bool, default True

If True, return DataFrame/MultiIndex expanding dimensionality. If False, return Series/Index.

**Returns:**

**DataFrame/MultiIndex or Series/Index of objects**

> **See also**
>
> **[`rpartition`](pandas.Series.str.rpartition.md#pandas.Series.str.rpartition)**
>
> Split the string at the last occurrence of *sep*.
>
> **[`Series.str.split`](pandas.Series.str.split.md#pandas.Series.str.split)**
>
> Split strings around given separators.
>
> **[`str.partition`](https://docs.python.org/3/library/stdtypes.html#str.partition)**
>
> Standard library version.

**Examples**

```python
>>> s = pd.Series(['Linda van der Berg', 'George Pitt-Rivers'])
>>> s
0    Linda van der Berg
1    George Pitt-Rivers
dtype: object
```

```python
>>> s.str.partition()
        0  1             2
0   Linda     van der Berg
1  George      Pitt-Rivers
```

To partition by the last space instead of the first one:

```python
>>> s.str.rpartition()
               0  1            2
0  Linda van der            Berg
1         George     Pitt-Rivers
```

To partition by something different than a space:

```python
>>> s.str.partition('-')
                    0  1       2
0  Linda van der Berg
1         George Pitt  -  Rivers
```

To return a Series containing tuples instead of a DataFrame:

```python
>>> s.str.partition('-', expand=False)
0    (Linda van der Berg, , )
1    (George Pitt, -, Rivers)
dtype: object
```

Also available on indices:

```python
>>> idx = pd.Index(['X 123', 'Y 999'])
>>> idx
Index(['X 123', 'Y 999'], dtype='object')
```

Which will create a MultiIndex:

```python
>>> idx.str.partition()
MultiIndex([('X', ' ', '123'),
            ('Y', ' ', '999')],
           )
```

Or an index with tuples with `expand=False`:

```python
>>> idx.str.partition(expand=False)
Index([('X', ' ', '123'), ('Y', ' ', '999')], dtype='object')
```
