[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.str.capitalize

# pandas.Series.str.capitalize

## `Series.str.capitalize()`

Convert strings in the Series/Index to be capitalized.

Equivalent to [`str.capitalize()`](https://docs.python.org/3/library/stdtypes.html#str.capitalize).

**Returns:**

**Series or Index of object**

> **See also**
>
> **[`Series.str.lower`](pandas.Series.str.lower.md#pandas.Series.str.lower)**
>
> Converts all characters to lowercase.
>
> **[`Series.str.upper`](pandas.Series.str.upper.md#pandas.Series.str.upper)**
>
> Converts all characters to uppercase.
>
> **[`Series.str.title`](pandas.Series.str.title.md#pandas.Series.str.title)**
>
> Converts first character of each word to uppercase and remaining to lowercase.
>
> **[`Series.str.capitalize`](#pandas.Series.str.capitalize)**
>
> Converts first character to uppercase and remaining to lowercase.
>
> **[`Series.str.swapcase`](pandas.Series.str.swapcase.md#pandas.Series.str.swapcase)**
>
> Converts uppercase to lowercase and lowercase to uppercase.
>
> **[`Series.str.casefold`](pandas.Series.str.casefold.md#pandas.Series.str.casefold)**
>
> Removes all case distinctions in the string.

**Examples**

```python
>>> s = pd.Series(['lower', 'CAPITALS', 'this is a sentence', 'SwApCaSe'])
>>> s
0                 lower
1              CAPITALS
2    this is a sentence
3              SwApCaSe
dtype: object
```

```python
>>> s.str.lower()
0                 lower
1              capitals
2    this is a sentence
3              swapcase
dtype: object
```

```python
>>> s.str.upper()
0                 LOWER
1              CAPITALS
2    THIS IS A SENTENCE
3              SWAPCASE
dtype: object
```

```python
>>> s.str.title()
0                 Lower
1              Capitals
2    This Is A Sentence
3              Swapcase
dtype: object
```

```python
>>> s.str.capitalize()
0                 Lower
1              Capitals
2    This is a sentence
3              Swapcase
dtype: object
```

```python
>>> s.str.swapcase()
0                 LOWER
1              capitals
2    THIS IS A SENTENCE
3              sWaPcAsE
dtype: object
```
