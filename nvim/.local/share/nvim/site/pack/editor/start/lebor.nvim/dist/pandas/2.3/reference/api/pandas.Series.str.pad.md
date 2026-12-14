[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.str.pad

# pandas.Series.str.pad

## `Series.str.pad(width, side='left', fillchar=' ')`

Pad strings in the Series/Index up to width.

**Parameters:**

**width** : int

Minimum width of resulting string; additional characters will be filled with character defined in *fillchar*.

**side** : {‘left’, ‘right’, ‘both’}, default ‘left’

Side from which to fill resulting string.

**fillchar** : str, default ‘ ‘

Additional character for filling, default is whitespace.

**Returns:**

**Series or Index of object**

Returns Series or Index with minimum number of char in object.

> **See also**
>
> **[`Series.str.rjust`](pandas.Series.str.rjust.md#pandas.Series.str.rjust)**
>
> Fills the left side of strings with an arbitrary character. Equivalent to `Series.str.pad(side='left')`.
>
> **[`Series.str.ljust`](pandas.Series.str.ljust.md#pandas.Series.str.ljust)**
>
> Fills the right side of strings with an arbitrary character. Equivalent to `Series.str.pad(side='right')`.
>
> **[`Series.str.center`](pandas.Series.str.center.md#pandas.Series.str.center)**
>
> Fills both sides of strings with an arbitrary character. Equivalent to `Series.str.pad(side='both')`.
>
> **[`Series.str.zfill`](pandas.Series.str.zfill.md#pandas.Series.str.zfill)**
>
> Pad strings in the Series/Index by prepending ‘0’ character. Equivalent to `Series.str.pad(side='left', fillchar='0')`.

**Examples**

```python
>>> s = pd.Series(["caribou", "tiger"])
>>> s
0    caribou
1      tiger
dtype: object
```

```python
>>> s.str.pad(width=10)
0       caribou
1         tiger
dtype: object
```

```python
>>> s.str.pad(width=10, side='right', fillchar='-')
0    caribou---
1    tiger-----
dtype: object
```

```python
>>> s.str.pad(width=10, side='both', fillchar='-')
0    -caribou--
1    --tiger---
dtype: object
```
