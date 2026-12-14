[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.str.isnumeric

# pandas.Series.str.isnumeric

## `Series.str.isnumeric()`

Check whether all characters in each string are numeric.

This is equivalent to running the Python string method [`str.isnumeric()`](https://docs.python.org/3/library/stdtypes.html#str.isnumeric) for each element of the Series/Index. If a string has zero characters, `False` is returned for that check.

**Returns:**

**Series or Index of bool**

Series or Index of boolean values with the same length as the original Series/Index.

> **See also**
>
> **[`Series.str.isalpha`](pandas.Series.str.isalpha.md#pandas.Series.str.isalpha)**
>
> Check whether all characters are alphabetic.
>
> **[`Series.str.isnumeric`](#pandas.Series.str.isnumeric)**
>
> Check whether all characters are numeric.
>
> **[`Series.str.isalnum`](pandas.Series.str.isalnum.md#pandas.Series.str.isalnum)**
>
> Check whether all characters are alphanumeric.
>
> **[`Series.str.isdigit`](pandas.Series.str.isdigit.md#pandas.Series.str.isdigit)**
>
> Check whether all characters are digits.
>
> **[`Series.str.isdecimal`](pandas.Series.str.isdecimal.md#pandas.Series.str.isdecimal)**
>
> Check whether all characters are decimal.
>
> **[`Series.str.isspace`](pandas.Series.str.isspace.md#pandas.Series.str.isspace)**
>
> Check whether all characters are whitespace.
>
> **[`Series.str.islower`](pandas.Series.str.islower.md#pandas.Series.str.islower)**
>
> Check whether all characters are lowercase.
>
> **[`Series.str.isupper`](pandas.Series.str.isupper.md#pandas.Series.str.isupper)**
>
> Check whether all characters are uppercase.
>
> **[`Series.str.istitle`](pandas.Series.str.istitle.md#pandas.Series.str.istitle)**
>
> Check whether all characters are titlecase.

**Examples**

**Checks for Alphabetic and Numeric Characters**

```python
>>> s1 = pd.Series(['one', 'one1', '1', ''])
```

```python
>>> s1.str.isalpha()
0     True
1    False
2    False
3    False
dtype: bool
```

```python
>>> s1.str.isnumeric()
0    False
1    False
2     True
3    False
dtype: bool
```

```python
>>> s1.str.isalnum()
0     True
1     True
2     True
3    False
dtype: bool
```

Note that checks against characters mixed with any additional punctuation or whitespace will evaluate to false for an alphanumeric check.

```python
>>> s2 = pd.Series(['A B', '1.5', '3,000'])
>>> s2.str.isalnum()
0    False
1    False
2    False
dtype: bool
```

**More Detailed Checks for Numeric Characters**

There are several different but overlapping sets of numeric characters that can be checked for.

```python
>>> s3 = pd.Series(['23', '³', '⅕', ''])
```

The `s3.str.isdecimal` method checks for characters used to form numbers in base 10.

```python
>>> s3.str.isdecimal()
0     True
1    False
2    False
3    False
dtype: bool
```

The `s.str.isdigit` method is the same as `s3.str.isdecimal` but also includes special digits, like superscripted and subscripted digits in unicode.

```python
>>> s3.str.isdigit()
0     True
1     True
2    False
3    False
dtype: bool
```

The `s.str.isnumeric` method is the same as `s3.str.isdigit` but also includes other characters that can represent quantities such as unicode fractions.

```python
>>> s3.str.isnumeric()
0     True
1     True
2     True
3    False
dtype: bool
```

**Checks for Whitespace**

```python
>>> s4 = pd.Series([' ', '\t\r\n ', ''])
>>> s4.str.isspace()
0     True
1     True
2    False
dtype: bool
```

**Checks for Character Case**

```python
>>> s5 = pd.Series(['leopard', 'Golden Eagle', 'SNAKE', ''])
```

```python
>>> s5.str.islower()
0     True
1    False
2    False
3    False
dtype: bool
```

```python
>>> s5.str.isupper()
0    False
1    False
2     True
3    False
dtype: bool
```

The `s5.str.istitle` method checks for whether all words are in title case (whether only the first letter of each word is capitalized). Words are assumed to be as any sequence of non-numeric characters separated by whitespace characters.

```python
>>> s5.str.istitle()
0    False
1     True
2    False
3    False
dtype: bool
```
