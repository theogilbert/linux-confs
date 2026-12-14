[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.str.match

# pandas.Series.str.match

## `Series.str.match(pat, case=True, flags=0, na=<no_default>)`

Determine if each string starts with a match of a regular expression.

**Parameters:**

**pat** : str or compiled regex

Character sequence or regular expression.

**case** : bool, default True

If True, case sensitive.

**flags** : int, default 0 (no flags)

Regex module flags, e.g. re.IGNORECASE.

**na** : scalar, optional

Fill value for missing values. The default depends on dtype of the array. For object-dtype, `numpy.nan` is used. For the nullable `StringDtype`, `pandas.NA` is used. For the `"str"` dtype, `False` is used.

**Returns:**

**Series/Index/array of boolean values**

> **See also**
>
> **[`fullmatch`](pandas.Series.str.fullmatch.md#pandas.Series.str.fullmatch)**
>
> Stricter matching that requires the entire string to match.
>
> **[`contains`](pandas.Series.str.contains.md#pandas.Series.str.contains)**
>
> Analogous, but less strict, relying on re.search instead of re.match.
>
> **[`extract`](pandas.Series.str.extract.md#pandas.Series.str.extract)**
>
> Extract matched groups.

**Examples**

```python
>>> ser = pd.Series(["horse", "eagle", "donkey"])
>>> ser.str.match("e")
0   False
1   True
2   False
dtype: bool
```
