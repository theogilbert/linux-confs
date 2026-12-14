[pandas 2.3.3 documentation](../index.md) » [User Guide](index.md) » Working with text data

# Working with text data

## Text data types

There are two ways to store text data in pandas:

1. `object` -dtype NumPy array.
2. [`StringDtype`](../reference/api/pandas.StringDtype.md#pandas.StringDtype) extension type.

We recommend using [`StringDtype`](../reference/api/pandas.StringDtype.md#pandas.StringDtype) to store text data.

Prior to pandas 1.0, `object` dtype was the only option. This was unfortunate for many reasons:

1. You can accidentally store a *mixture* of strings and non-strings in an `object` dtype array. It’s better to have a dedicated dtype.
2. `object` dtype breaks dtype-specific operations like [`DataFrame.select_dtypes()`](../reference/api/pandas.DataFrame.select_dtypes.md#pandas.DataFrame.select_dtypes). There isn’t a clear way to select *just* text while excluding non-text but still object-dtype columns.
3. When reading code, the contents of an `object` dtype array is less clear than `'string'`.

Currently, the performance of `object` dtype arrays of strings and [`arrays.StringArray`](../reference/api/pandas.arrays.StringArray.md#pandas.arrays.StringArray) are about the same. We expect future enhancements to significantly increase the performance and lower the memory overhead of [`StringArray`](../reference/api/pandas.arrays.StringArray.md#pandas.arrays.StringArray).

> **Warning**
>
> `StringArray` is currently considered experimental. The implementation and parts of the API may change without warning.

For backwards-compatibility, `object` dtype remains the default type we infer a list of strings to

```python
In [1]: pd.Series(["a", "b", "c"])
Out[1]:
0    a
1    b
2    c
dtype: object
```

To explicitly request `string` dtype, specify the `dtype`

```python
In [2]: pd.Series(["a", "b", "c"], dtype="string")
Out[2]:
0    a
1    b
2    c
dtype: string

In [3]: pd.Series(["a", "b", "c"], dtype=pd.StringDtype())
Out[3]:
0    a
1    b
2    c
dtype: string
```

Or `astype` after the `Series` or `DataFrame` is created

```python
In [4]: s = pd.Series(["a", "b", "c"])

In [5]: s
Out[5]:
0    a
1    b
2    c
dtype: object

In [6]: s.astype("string")
Out[6]:
0    a
1    b
2    c
dtype: string
```

You can also use [`StringDtype`](../reference/api/pandas.StringDtype.md#pandas.StringDtype)/`"string"` as the dtype on non-string data and it will be converted to `string` dtype:

```python
In [7]: s = pd.Series(["a", 2, np.nan], dtype="string")

In [8]: s
Out[8]:
0       a
1       2
2    <NA>
dtype: string

In [9]: type(s[1])
Out[9]: str
```

or convert from existing pandas data:

```python
In [10]: s1 = pd.Series([1, 2, np.nan], dtype="Int64")

In [11]: s1
Out[11]:
0       1
1       2
2    <NA>
dtype: Int64

In [12]: s2 = s1.astype("string")

In [13]: s2
Out[13]:
0       1
1       2
2    <NA>
dtype: string

In [14]: type(s2[0])
Out[14]: str
```

### Behavior differences

These are places where the behavior of `StringDtype` objects differ from `object` dtype

12. For `StringDtype`, [string accessor methods](../reference/series.md#api-series-str) that return **numeric** output will always return a nullable integer dtype, rather than either int or float dtype, depending on the presence of NA values. Methods returning **boolean** output will return a nullable boolean dtype.

    ```python
    In [15]: s = pd.Series(["a", None, "b"], dtype="string")

    In [16]: s
    Out[16]:
    0       a
    1    <NA>
    2       b
    dtype: string

    In [17]: s.str.count("a")
    Out[17]:
    0       1
    1    <NA>
    2       0
    dtype: Int64

    In [18]: s.dropna().str.count("a")
    Out[18]:
    0    1
    2    0
    dtype: Int64
    ```

    Both outputs are `Int64` dtype. Compare that with object-dtype

    ```python
    In [19]: s2 = pd.Series(["a", None, "b"], dtype="object")

    In [20]: s2.str.count("a")
    Out[20]:
    0    1.0
    1    NaN
    2    0.0
    dtype: float64

    In [21]: s2.dropna().str.count("a")
    Out[21]:
    0    1
    2    0
    dtype: int64
    ```

    When NA values are present, the output dtype is float64. Similarly for methods returning boolean values.

    ```python
    In [22]: s.str.isdigit()
    Out[22]:
    0    False
    1     <NA>
    2    False
    dtype: boolean

    In [23]: s.str.match("a")
    Out[23]:
    0     True
    1     <NA>
    2    False
    dtype: boolean
    ```

2. Some string methods, like [`Series.str.decode()`](../reference/api/pandas.Series.str.decode.md#pandas.Series.str.decode) are not available on `StringArray` because `StringArray` only holds strings, not bytes.
3. In comparison operations, [`arrays.StringArray`](../reference/api/pandas.arrays.StringArray.md#pandas.arrays.StringArray) and `Series` backed by a `StringArray` will return an object with [`BooleanDtype`](../reference/api/pandas.BooleanDtype.md#pandas.BooleanDtype), rather than a `bool` dtype object. Missing values in a `StringArray` will propagate in comparison operations, rather than always comparing unequal like `numpy.nan`.

Everything else that follows in the rest of this document applies equally to `string` and `object` dtype.

## String methods

Series and Index are equipped with a set of string processing methods that make it easy to operate on each element of the array. Perhaps most importantly, these methods exclude missing/NA values automatically. These are accessed via the `str` attribute and generally have names matching the equivalent (scalar) built-in string methods:

```python
In [24]: s = pd.Series(
   ....:     ["A", "B", "C", "Aaba", "Baca", np.nan, "CABA", "dog", "cat"], dtype="string"
   ....: )
   ....:

In [25]: s.str.lower()
Out[25]:
0       a
1       b
2       c
3    aaba
4    baca
5    <NA>
6    caba
7     dog
8     cat
dtype: string

In [26]: s.str.upper()
Out[26]:
0       A
1       B
2       C
3    AABA
4    BACA
5    <NA>
6    CABA
7     DOG
8     CAT
dtype: string

In [27]: s.str.len()
Out[27]:
0       1
1       1
2       1
3       4
4       4
5    <NA>
6       4
7       3
8       3
dtype: Int64
```

```python
In [28]: idx = pd.Index([" jack", "jill ", " jesse ", "frank"])

In [29]: idx.str.strip()
Out[29]: Index(['jack', 'jill', 'jesse', 'frank'], dtype='object')

In [30]: idx.str.lstrip()
Out[30]: Index(['jack', 'jill ', 'jesse ', 'frank'], dtype='object')

In [31]: idx.str.rstrip()
Out[31]: Index([' jack', 'jill', ' jesse', 'frank'], dtype='object')
```

The string methods on Index are especially useful for cleaning up or transforming DataFrame columns. For instance, you may have columns with leading or trailing whitespace:

```python
In [32]: df = pd.DataFrame(
   ....:     np.random.randn(3, 2), columns=[" Column A ", " Column B "], index=range(3)
   ....: )
   ....:

In [33]: df
Out[33]:
   Column A   Column B
0   0.469112  -0.282863
1  -1.509059  -1.135632
2   1.212112  -0.173215
```

Since `df.columns` is an Index object, we can use the `.str` accessor

```python
In [34]: df.columns.str.strip()
Out[34]: Index(['Column A', 'Column B'], dtype='object')

In [35]: df.columns.str.lower()
Out[35]: Index([' column a ', ' column b '], dtype='object')
```

These string methods can then be used to clean up the columns as needed. Here we are removing leading and trailing whitespaces, lower casing all names, and replacing any remaining whitespaces with underscores:

```python
In [36]: df.columns = df.columns.str.strip().str.lower().str.replace(" ", "_")

In [37]: df
Out[37]:
   column_a  column_b
0  0.469112 -0.282863
1 -1.509059 -1.135632
2  1.212112 -0.173215
```

> **Note**
>
> If you have a `Series` where lots of elements are repeated (i.e. the number of unique elements in the `Series` is a lot smaller than the length of the `Series`), it can be faster to convert the original `Series` to one of type `category` and then use `.str.<method>` or `.dt.<property>` on that. The performance difference comes from the fact that, for `Series` of type `category`, the string operations are done on the `.categories` and not on each element of the `Series`.
>
> Please note that a `Series` of type `category` with string `.categories` has some limitations in comparison to `Series` of type string (e.g. you can’t add strings to each other: `s + " " + s` won’t work if `s` is a `Series` of type `category`). Also, `.str` methods which operate on elements of type `list` are not available on such a `Series`.

> **Warning**
>
> The type of the Series is inferred and the allowed types (i.e. strings).
>
> Generally speaking, the `.str` accessor is intended to work only on strings. With very few exceptions, other uses are not supported, and may be disabled at a later point.

## Splitting and replacing strings

Methods like `split` return a Series of lists:

```python
In [38]: s2 = pd.Series(["a_b_c", "c_d_e", np.nan, "f_g_h"], dtype="string")

In [39]: s2.str.split("_")
Out[39]:
0    [a, b, c]
1    [c, d, e]
2         <NA>
3    [f, g, h]
dtype: object
```

Elements in the split lists can be accessed using `get` or `[]` notation:

```python
In [40]: s2.str.split("_").str.get(1)
Out[40]:
0       b
1       d
2    <NA>
3       g
dtype: object

In [41]: s2.str.split("_").str[1]
Out[41]:
0       b
1       d
2    <NA>
3       g
dtype: object
```

It is easy to expand this to return a DataFrame using `expand`.

```python
In [42]: s2.str.split("_", expand=True)
Out[42]:
      0     1     2
0     a     b     c
1     c     d     e
2  <NA>  <NA>  <NA>
3     f     g     h
```

When original `Series` has [`StringDtype`](../reference/api/pandas.StringDtype.md#pandas.StringDtype), the output columns will all be [`StringDtype`](../reference/api/pandas.StringDtype.md#pandas.StringDtype) as well.

It is also possible to limit the number of splits:

```python
In [43]: s2.str.split("_", expand=True, n=1)
Out[43]:
      0     1
0     a   b_c
1     c   d_e
2  <NA>  <NA>
3     f   g_h
```

`rsplit` is similar to `split` except it works in the reverse direction, i.e., from the end of the string to the beginning of the string:

```python
In [44]: s2.str.rsplit("_", expand=True, n=1)
Out[44]:
      0     1
0   a_b     c
1   c_d     e
2  <NA>  <NA>
3   f_g     h
```

`replace` optionally uses [regular expressions](https://docs.python.org/3/library/re.html):

```python
In [45]: s3 = pd.Series(
   ....:     ["A", "B", "C", "Aaba", "Baca", "", np.nan, "CABA", "dog", "cat"],
   ....:     dtype="string",
   ....: )
   ....:

In [46]: s3
Out[46]:
0       A
1       B
2       C
3    Aaba
4    Baca
5
6    <NA>
7    CABA
8     dog
9     cat
dtype: string

In [47]: s3.str.replace("^.a|dog", "XX-XX ", case=False, regex=True)
Out[47]:
0           A
1           B
2           C
3    XX-XX ba
4    XX-XX ca
5
6        <NA>
7    XX-XX BA
8      XX-XX
9     XX-XX t
dtype: string
```

*Changed in version 2.0.*

Single character pattern with `regex=True` will also be treated as regular expressions:

```python
In [48]: s4 = pd.Series(["a.b", ".", "b", np.nan, ""], dtype="string")

In [49]: s4
Out[49]:
0     a.b
1       .
2       b
3    <NA>
4
dtype: string

In [50]: s4.str.replace(".", "a", regex=True)
Out[50]:
0     aaa
1       a
2       a
3    <NA>
4
dtype: string
```

If you want literal replacement of a string (equivalent to [`str.replace()`](https://docs.python.org/3/library/stdtypes.html#str.replace)), you can set the optional `regex` parameter to `False`, rather than escaping each character. In this case both `pat` and `repl` must be strings:

```python
In [51]: dollars = pd.Series(["12", "-$10", "$10,000"], dtype="string")

# These lines are equivalent
In [52]: dollars.str.replace(r"-\$", "-", regex=True)
Out[52]:
0         12
1        -10
2    $10,000
dtype: string

In [53]: dollars.str.replace("-$", "-", regex=False)
Out[53]:
0         12
1        -10
2    $10,000
dtype: string
```

The `replace` method can also take a callable as replacement. It is called on every `pat` using [`re.sub()`](https://docs.python.org/3/library/re.html#re.sub). The callable should expect one positional argument (a regex object) and return a string.

```python
# Reverse every lowercase alphabetic word
In [54]: pat = r"[a-z]+"

In [55]: def repl(m):
   ....:     return m.group(0)[::-1]
   ....:

In [56]: pd.Series(["foo 123", "bar baz", np.nan], dtype="string").str.replace(
   ....:     pat, repl, regex=True
   ....: )
   ....:
Out[56]:
0    oof 123
1    rab zab
2       <NA>
dtype: string

# Using regex groups
In [57]: pat = r"(?P<one>\w+) (?P<two>\w+) (?P<three>\w+)"

In [58]: def repl(m):
   ....:     return m.group("two").swapcase()
   ....:

In [59]: pd.Series(["Foo Bar Baz", np.nan], dtype="string").str.replace(
   ....:     pat, repl, regex=True
   ....: )
   ....:
Out[59]:
0     bAR
1    <NA>
dtype: string
```

The `replace` method also accepts a compiled regular expression object from [`re.compile()`](https://docs.python.org/3/library/re.html#re.compile) as a pattern. All flags should be included in the compiled regular expression object.

```python
In [60]: import re

In [61]: regex_pat = re.compile(r"^.a|dog", flags=re.IGNORECASE)

In [62]: s3.str.replace(regex_pat, "XX-XX ", regex=True)
Out[62]:
0           A
1           B
2           C
3    XX-XX ba
4    XX-XX ca
5
6        <NA>
7    XX-XX BA
8      XX-XX
9     XX-XX t
dtype: string
```

Including a `flags` argument when calling `replace` with a compiled regular expression object will raise a `ValueError`.

```python
In [63]: s3.str.replace(regex_pat, 'XX-XX ', flags=re.IGNORECASE)
---------------------------------------------------------------------------
ValueError: case and flags cannot be set when pat is a compiled regex
```

`removeprefix` and `removesuffix` have the same effect as `str.removeprefix` and `str.removesuffix` added in Python 3.9 <[https://docs.python.org/3/library/stdtypes.html#str.removeprefix](https://docs.python.org/3/library/stdtypes.html#str.removeprefix)>\`\_\_:

*Added in version 1.4.0.*

```python
In [64]: s = pd.Series(["str_foo", "str_bar", "no_prefix"])

In [65]: s.str.removeprefix("str_")
Out[65]:
0          foo
1          bar
2    no_prefix
dtype: object

In [66]: s = pd.Series(["foo_str", "bar_str", "no_suffix"])

In [67]: s.str.removesuffix("_str")
Out[67]:
0          foo
1          bar
2    no_suffix
dtype: object
```

## Concatenation

There are several ways to concatenate a `Series` or `Index`, either with itself or others, all based on [`cat()`](../reference/api/pandas.Series.str.cat.md#pandas.Series.str.cat), resp. `Index.str.cat`.

### Concatenating a single Series into a string

The content of a `Series` (or `Index`) can be concatenated:

```python
In [68]: s = pd.Series(["a", "b", "c", "d"], dtype="string")

In [69]: s.str.cat(sep=",")
Out[69]: 'a,b,c,d'
```

If not specified, the keyword `sep` for the separator defaults to the empty string, `sep=''`:

```python
In [70]: s.str.cat()
Out[70]: 'abcd'
```

By default, missing values are ignored. Using `na_rep`, they can be given a representation:

```python
In [71]: t = pd.Series(["a", "b", np.nan, "d"], dtype="string")

In [72]: t.str.cat(sep=",")
Out[72]: 'a,b,d'

In [73]: t.str.cat(sep=",", na_rep="-")
Out[73]: 'a,b,-,d'
```

### Concatenating a Series and something list-like into a Series

The first argument to [`cat()`](../reference/api/pandas.Series.str.cat.md#pandas.Series.str.cat) can be a list-like object, provided that it matches the length of the calling `Series` (or `Index`).

```python
In [74]: s.str.cat(["A", "B", "C", "D"])
Out[74]:
0    aA
1    bB
2    cC
3    dD
dtype: string
```

Missing values on either side will result in missing values in the result as well, *unless* `na_rep` is specified:

```python
In [75]: s.str.cat(t)
Out[75]:
0      aa
1      bb
2    <NA>
3      dd
dtype: string

In [76]: s.str.cat(t, na_rep="-")
Out[76]:
0    aa
1    bb
2    c-
3    dd
dtype: string
```

### Concatenating a Series and something array-like into a Series

The parameter `others` can also be two-dimensional. In this case, the number or rows must match the lengths of the calling `Series` (or `Index`).

```python
In [77]: d = pd.concat([t, s], axis=1)

In [78]: s
Out[78]:
0    a
1    b
2    c
3    d
dtype: string

In [79]: d
Out[79]:
      0  1
0     a  a
1     b  b
2  <NA>  c
3     d  d

In [80]: s.str.cat(d, na_rep="-")
Out[80]:
0    aaa
1    bbb
2    c-c
3    ddd
dtype: string
```

### Concatenating a Series and an indexed object into a Series, with alignment

For concatenation with a `Series` or `DataFrame`, it is possible to align the indexes before concatenation by setting the `join`-keyword.

```python
In [81]: u = pd.Series(["b", "d", "a", "c"], index=[1, 3, 0, 2], dtype="string")

In [82]: s
Out[82]:
0    a
1    b
2    c
3    d
dtype: string

In [83]: u
Out[83]:
1    b
3    d
0    a
2    c
dtype: string

In [84]: s.str.cat(u)
Out[84]:
0    aa
1    bb
2    cc
3    dd
dtype: string

In [85]: s.str.cat(u, join="left")
Out[85]:
0    aa
1    bb
2    cc
3    dd
dtype: string
```

The usual options are available for `join` (one of `'left', 'outer', 'inner', 'right'`). In particular, alignment also means that the different lengths do not need to coincide anymore.

```python
In [86]: v = pd.Series(["z", "a", "b", "d", "e"], index=[-1, 0, 1, 3, 4], dtype="string")

In [87]: s
Out[87]:
0    a
1    b
2    c
3    d
dtype: string

In [88]: v
Out[88]:
-1    z
 0    a
 1    b
 3    d
 4    e
dtype: string

In [89]: s.str.cat(v, join="left", na_rep="-")
Out[89]:
0    aa
1    bb
2    c-
3    dd
dtype: string

In [90]: s.str.cat(v, join="outer", na_rep="-")
Out[90]:
-1    -z
 0    aa
 1    bb
 2    c-
 3    dd
 4    -e
dtype: string
```

The same alignment can be used when `others` is a `DataFrame`:

```python
In [91]: f = d.loc[[3, 2, 1, 0], :]

In [92]: s
Out[92]:
0    a
1    b
2    c
3    d
dtype: string

In [93]: f
Out[93]:
      0  1
3     d  d
2  <NA>  c
1     b  b
0     a  a

In [94]: s.str.cat(f, join="left", na_rep="-")
Out[94]:
0    aaa
1    bbb
2    c-c
3    ddd
dtype: string
```

### Concatenating a Series and many objects into a Series

Several array-like items (specifically: `Series`, `Index`, and 1-dimensional variants of `np.ndarray`) can be combined in a list-like container (including iterators, `dict`-views, etc.).

```python
In [95]: s
Out[95]:
0    a
1    b
2    c
3    d
dtype: string

In [96]: u
Out[96]:
1    b
3    d
0    a
2    c
dtype: string

In [97]: s.str.cat([u, u.to_numpy()], join="left")
Out[97]:
0    aab
1    bbd
2    cca
3    ddc
dtype: string
```

All elements without an index (e.g. `np.ndarray`) within the passed list-like must match in length to the calling `Series` (or `Index`), but `Series` and `Index` may have arbitrary length (as long as alignment is not disabled with `join=None`):

```python
In [98]: v
Out[98]:
-1    z
 0    a
 1    b
 3    d
 4    e
dtype: string

In [99]: s.str.cat([v, u, u.to_numpy()], join="outer", na_rep="-")
Out[99]:
-1    -z--
0     aaab
1     bbbd
2     c-ca
3     dddc
4     -e--
dtype: string
```

If using `join='right'` on a list-like of `others` that contains different indexes, the union of these indexes will be used as the basis for the final concatenation:

```python
In [100]: u.loc[[3]]
Out[100]:
3    d
dtype: string

In [101]: v.loc[[-1, 0]]
Out[101]:
-1    z
 0    a
dtype: string

In [102]: s.str.cat([u.loc[[3]], v.loc[[-1, 0]]], join="right", na_rep="-")
Out[102]:
 3    dd-
-1    --z
 0    a-a
dtype: string
```

## Indexing with `.str`

You can use `[]` notation to directly index by position locations. If you index past the end of the string, the result will be a `NaN`.

```python
In [103]: s = pd.Series(
   .....:     ["A", "B", "C", "Aaba", "Baca", np.nan, "CABA", "dog", "cat"], dtype="string"
   .....: )
   .....:

In [104]: s.str[0]
Out[104]:
0       A
1       B
2       C
3       A
4       B
5    <NA>
6       C
7       d
8       c
dtype: string

In [105]: s.str[1]
Out[105]:
0    <NA>
1    <NA>
2    <NA>
3       a
4       a
5    <NA>
6       A
7       o
8       a
dtype: string
```

## Extracting substrings

### Extract first match in each subject (extract)

The `extract` method accepts a [regular expression](https://docs.python.org/3/library/re.html) with at least one capture group.

Extracting a regular expression with more than one group returns a DataFrame with one column per group.

```python
In [106]: pd.Series(
   .....:     ["a1", "b2", "c3"],
   .....:     dtype="string",
   .....: ).str.extract(r"([ab])(\d)", expand=False)
   .....:
Out[106]:
      0     1
0     a     1
1     b     2
2  <NA>  <NA>
```

Elements that do not match return a row filled with `NaN`. Thus, a Series of messy strings can be “converted” into a like-indexed Series or DataFrame of cleaned-up or more useful strings, without necessitating `get()` to access tuples or `re.match` objects. The dtype of the result is always object, even if no match is found and the result only contains `NaN`.

Named groups like

```python
In [107]: pd.Series(["a1", "b2", "c3"], dtype="string").str.extract(
   .....:     r"(?P<letter>[ab])(?P<digit>\d)", expand=False
   .....: )
   .....:
Out[107]:
  letter digit
0      a     1
1      b     2
2   <NA>  <NA>
```

and optional groups like

```python
In [108]: pd.Series(
   .....:     ["a1", "b2", "3"],
   .....:     dtype="string",
   .....: ).str.extract(r"([ab])?(\d)", expand=False)
   .....:
Out[108]:
      0  1
0     a  1
1     b  2
2  <NA>  3
```

can also be used. Note that any capture group names in the regular expression will be used for column names; otherwise capture group numbers will be used.

Extracting a regular expression with one group returns a `DataFrame` with one column if `expand=True`.

```python
In [109]: pd.Series(["a1", "b2", "c3"], dtype="string").str.extract(r"[ab](\d)", expand=True)
Out[109]:
      0
0     1
1     2
2  <NA>
```

It returns a Series if `expand=False`.

```python
In [110]: pd.Series(["a1", "b2", "c3"], dtype="string").str.extract(r"[ab](\d)", expand=False)
Out[110]:
0       1
1       2
2    <NA>
dtype: string
```

Calling on an `Index` with a regex with exactly one capture group returns a `DataFrame` with one column if `expand=True`.

```python
In [111]: s = pd.Series(["a1", "b2", "c3"], ["A11", "B22", "C33"], dtype="string")

In [112]: s
Out[112]:
A11    a1
B22    b2
C33    c3
dtype: string

In [113]: s.index.str.extract("(?P<letter>[a-zA-Z])", expand=True)
Out[113]:
  letter
0      A
1      B
2      C
```

It returns an `Index` if `expand=False`.

```python
In [114]: s.index.str.extract("(?P<letter>[a-zA-Z])", expand=False)
Out[114]: Index(['A', 'B', 'C'], dtype='object', name='letter')
```

Calling on an `Index` with a regex with more than one capture group returns a `DataFrame` if `expand=True`.

```python
In [115]: s.index.str.extract("(?P<letter>[a-zA-Z])([0-9]+)", expand=True)
Out[115]:
  letter   1
0      A  11
1      B  22
2      C  33
```

It raises `ValueError` if `expand=False`.

```python
In [116]: s.index.str.extract("(?P<letter>[a-zA-Z])([0-9]+)", expand=False)
---------------------------------------------------------------------------
ValueError                                Traceback (most recent call last)
Cell In[116], line 1
----> 1 s.index.str.extract("(?P<letter>[a-zA-Z])([0-9]+)", expand=False)

File ~/work/pandas/pandas/pandas/core/strings/accessor.py:140, in forbid_nonstring_types.<locals>._forbid_nonstring_types.<locals>.wrapper(self, *args, **kwargs)
    135     msg = (
    136         f"Cannot use .str.{func_name} with values of "
    137         f"inferred dtype '{self._inferred_dtype}'."
    138     )
    139     raise TypeError(msg)
--> 140 return func(self, *args, **kwargs)

File ~/work/pandas/pandas/pandas/core/strings/accessor.py:2771, in StringMethods.extract(self, pat, flags, expand)
   2768     raise ValueError("pattern contains no capture groups")
   2770 if not expand and regex.groups > 1 and isinstance(self._data, ABCIndex):
-> 2771     raise ValueError("only one regex group is supported with Index")
   2773 obj = self._data
   2774 result_dtype = _result_dtype(obj)

ValueError: only one regex group is supported with Index
```

The table below summarizes the behavior of `extract(expand=False)` (input subject in first column, number of groups in regex in first row)

|  | 1 group | >1 group |
| --- | --- | --- |
| Index | Index | ValueError |
| Series | Series | DataFrame |

### Extract all matches in each subject (extractall)

Unlike `extract` (which returns only the first match),

```python
In [117]: s = pd.Series(["a1a2", "b1", "c1"], index=["A", "B", "C"], dtype="string")

In [118]: s
Out[118]:
A    a1a2
B      b1
C      c1
dtype: string

In [119]: two_groups = "(?P<letter>[a-z])(?P<digit>[0-9])"

In [120]: s.str.extract(two_groups, expand=True)
Out[120]:
  letter digit
A      a     1
B      b     1
C      c     1
```

the `extractall` method returns every match. The result of `extractall` is always a `DataFrame` with a `MultiIndex` on its rows. The last level of the `MultiIndex` is named `match` and indicates the order in the subject.

```python
In [121]: s.str.extractall(two_groups)
Out[121]:
        letter digit
  match
A 0          a     1
  1          a     2
B 0          b     1
C 0          c     1
```

When each subject string in the Series has exactly one match,

```python
In [122]: s = pd.Series(["a3", "b3", "c2"], dtype="string")

In [123]: s
Out[123]:
0    a3
1    b3
2    c2
dtype: string
```

then `extractall(pat).xs(0, level='match')` gives the same result as `extract(pat)`.

```python
In [124]: extract_result = s.str.extract(two_groups, expand=True)

In [125]: extract_result
Out[125]:
  letter digit
0      a     3
1      b     3
2      c     2

In [126]: extractall_result = s.str.extractall(two_groups)

In [127]: extractall_result
Out[127]:
        letter digit
  match
0 0          a     3
1 0          b     3
2 0          c     2

In [128]: extractall_result.xs(0, level="match")
Out[128]:
  letter digit
0      a     3
1      b     3
2      c     2
```

`Index` also supports `.str.extractall`. It returns a `DataFrame` which has the same result as a `Series.str.extractall` with a default index (starts from 0).

```python
In [129]: pd.Index(["a1a2", "b1", "c1"]).str.extractall(two_groups)
Out[129]:
        letter digit
  match
0 0          a     1
  1          a     2
1 0          b     1
2 0          c     1

In [130]: pd.Series(["a1a2", "b1", "c1"], dtype="string").str.extractall(two_groups)
Out[130]:
        letter digit
  match
0 0          a     1
  1          a     2
1 0          b     1
2 0          c     1
```

## Testing for strings that match or contain a pattern

You can check whether elements contain a pattern:

```python
In [131]: pattern = r"[0-9][a-z]"

In [132]: pd.Series(
   .....:     ["1", "2", "3a", "3b", "03c", "4dx"],
   .....:     dtype="string",
   .....: ).str.contains(pattern)
   .....:
Out[132]:
0    False
1    False
2     True
3     True
4     True
5     True
dtype: boolean
```

Or whether elements match a pattern:

```python
In [133]: pd.Series(
   .....:     ["1", "2", "3a", "3b", "03c", "4dx"],
   .....:     dtype="string",
   .....: ).str.match(pattern)
   .....:
Out[133]:
0    False
1    False
2     True
3     True
4    False
5     True
dtype: boolean
```

```python
In [134]: pd.Series(
   .....:     ["1", "2", "3a", "3b", "03c", "4dx"],
   .....:     dtype="string",
   .....: ).str.fullmatch(pattern)
   .....:
Out[134]:
0    False
1    False
2     True
3     True
4    False
5    False
dtype: boolean
```

> **Note**
>
> The distinction between `match`, `fullmatch`, and `contains` is strictness: `fullmatch` tests whether the entire string matches the regular expression; `match` tests whether there is a match of the regular expression that begins at the first character of the string; and `contains` tests whether there is a match of the regular expression at any position within the string.
>
> The corresponding functions in the `re` package for these three match modes are [re.fullmatch](https://docs.python.org/3/library/re.html#re.fullmatch), [re.match](https://docs.python.org/3/library/re.html#re.match), and [re.search](https://docs.python.org/3/library/re.html#re.search), respectively.

Methods like `match`, `fullmatch`, `contains`, `startswith`, and `endswith` take an extra `na` argument so missing values can be considered True or False:

```python
In [135]: s4 = pd.Series(
   .....:     ["A", "B", "C", "Aaba", "Baca", np.nan, "CABA", "dog", "cat"], dtype="string"
   .....: )
   .....:

In [136]: s4.str.contains("A", na=False)
Out[136]:
0     True
1    False
2    False
3     True
4    False
5    False
6     True
7    False
8    False
dtype: boolean
```

## Creating indicator variables

You can extract dummy variables from string columns. For example if they are separated by a `'|'`:

```python
In [137]: s = pd.Series(["a", "a|b", np.nan, "a|c"], dtype="string")

In [138]: s.str.get_dummies(sep="|")
Out[138]:
   a  b  c
0  1  0  0
1  1  1  0
2  0  0  0
3  1  0  1
```

String `Index` also supports `get_dummies` which returns a `MultiIndex`.

```python
In [139]: idx = pd.Index(["a", "a|b", np.nan, "a|c"])

In [140]: idx.str.get_dummies(sep="|")
Out[140]:
MultiIndex([(1, 0, 0),
            (1, 1, 0),
            (0, 0, 0),
            (1, 0, 1)],
           names=['a', 'b', 'c'])
```

See also [`get_dummies()`](../reference/api/pandas.get_dummies.md#pandas.get_dummies).

## Method summary

| Method | Description |
| --- | --- |
| [`cat()`](../reference/api/pandas.Series.str.cat.md#pandas.Series.str.cat) | Concatenate strings |
| [`split()`](../reference/api/pandas.Series.str.split.md#pandas.Series.str.split) | Split strings on delimiter |
| [`rsplit()`](../reference/api/pandas.Series.str.rsplit.md#pandas.Series.str.rsplit) | Split strings on delimiter working from the end of the string |
| [`get()`](../reference/api/pandas.Series.str.get.md#pandas.Series.str.get) | Index into each element (retrieve i-th element) |
| [`join()`](../reference/api/pandas.Series.str.join.md#pandas.Series.str.join) | Join strings in each element of the Series with passed separator |
| [`get_dummies()`](../reference/api/pandas.Series.str.get_dummies.md#pandas.Series.str.get_dummies) | Split strings on the delimiter returning DataFrame of dummy variables |
| [`contains()`](../reference/api/pandas.Series.str.contains.md#pandas.Series.str.contains) | Return boolean array if each string contains pattern/regex |
| [`replace()`](../reference/api/pandas.Series.str.replace.md#pandas.Series.str.replace) | Replace occurrences of pattern/regex/string with some other string or the return value of a callable given the occurrence |
| [`removeprefix()`](../reference/api/pandas.Series.str.removeprefix.md#pandas.Series.str.removeprefix) | Remove prefix from string i.e. only remove if string starts with prefix. |
| [`removesuffix()`](../reference/api/pandas.Series.str.removesuffix.md#pandas.Series.str.removesuffix) | Remove suffix from string i.e. only remove if string ends with suffix. |
| [`repeat()`](../reference/api/pandas.Series.str.repeat.md#pandas.Series.str.repeat) | Duplicate values (`s.str.repeat(3)` equivalent to `x * 3`) |
| [`pad()`](../reference/api/pandas.Series.str.pad.md#pandas.Series.str.pad) | Add whitespace to the sides of strings |
| [`center()`](../reference/api/pandas.Series.str.center.md#pandas.Series.str.center) | Equivalent to `str.center` |
| [`ljust()`](../reference/api/pandas.Series.str.ljust.md#pandas.Series.str.ljust) | Equivalent to `str.ljust` |
| [`rjust()`](../reference/api/pandas.Series.str.rjust.md#pandas.Series.str.rjust) | Equivalent to `str.rjust` |
| [`zfill()`](../reference/api/pandas.Series.str.zfill.md#pandas.Series.str.zfill) | Equivalent to `str.zfill` |
| [`wrap()`](../reference/api/pandas.Series.str.wrap.md#pandas.Series.str.wrap) | Split long strings into lines with length less than a given width |
| [`slice()`](../reference/api/pandas.Series.str.slice.md#pandas.Series.str.slice) | Slice each string in the Series |
| [`slice_replace()`](../reference/api/pandas.Series.str.slice_replace.md#pandas.Series.str.slice_replace) | Replace slice in each string with passed value |
| [`count()`](../reference/api/pandas.Series.str.count.md#pandas.Series.str.count) | Count occurrences of pattern |
| [`startswith()`](../reference/api/pandas.Series.str.startswith.md#pandas.Series.str.startswith) | Equivalent to `str.startswith(pat)` for each element |
| [`endswith()`](../reference/api/pandas.Series.str.endswith.md#pandas.Series.str.endswith) | Equivalent to `str.endswith(pat)` for each element |
| [`findall()`](../reference/api/pandas.Series.str.findall.md#pandas.Series.str.findall) | Compute list of all occurrences of pattern/regex for each string |
| [`match()`](../reference/api/pandas.Series.str.match.md#pandas.Series.str.match) | Call `re.match` on each element returning matched groups as list |
| [`extract()`](../reference/api/pandas.Series.str.extract.md#pandas.Series.str.extract) | Call `re.search` on each element returning DataFrame with one row for each element and one column for each regex capture group |
| [`extractall()`](../reference/api/pandas.Series.str.extractall.md#pandas.Series.str.extractall) | Call `re.findall` on each element returning DataFrame with one row for each match and one column for each regex capture group |
| [`len()`](../reference/api/pandas.Series.str.len.md#pandas.Series.str.len) | Compute string lengths |
| [`strip()`](../reference/api/pandas.Series.str.strip.md#pandas.Series.str.strip) | Equivalent to `str.strip` |
| [`rstrip()`](../reference/api/pandas.Series.str.rstrip.md#pandas.Series.str.rstrip) | Equivalent to `str.rstrip` |
| [`lstrip()`](../reference/api/pandas.Series.str.lstrip.md#pandas.Series.str.lstrip) | Equivalent to `str.lstrip` |
| [`partition()`](../reference/api/pandas.Series.str.partition.md#pandas.Series.str.partition) | Equivalent to `str.partition` |
| [`rpartition()`](../reference/api/pandas.Series.str.rpartition.md#pandas.Series.str.rpartition) | Equivalent to `str.rpartition` |
| [`lower()`](../reference/api/pandas.Series.str.lower.md#pandas.Series.str.lower) | Equivalent to `str.lower` |
| [`casefold()`](../reference/api/pandas.Series.str.casefold.md#pandas.Series.str.casefold) | Equivalent to `str.casefold` |
| [`upper()`](../reference/api/pandas.Series.str.upper.md#pandas.Series.str.upper) | Equivalent to `str.upper` |
| [`find()`](../reference/api/pandas.Series.str.find.md#pandas.Series.str.find) | Equivalent to `str.find` |
| [`rfind()`](../reference/api/pandas.Series.str.rfind.md#pandas.Series.str.rfind) | Equivalent to `str.rfind` |
| [`index()`](../reference/api/pandas.Series.str.index.md#pandas.Series.str.index) | Equivalent to `str.index` |
| [`rindex()`](../reference/api/pandas.Series.str.rindex.md#pandas.Series.str.rindex) | Equivalent to `str.rindex` |
| [`capitalize()`](../reference/api/pandas.Series.str.capitalize.md#pandas.Series.str.capitalize) | Equivalent to `str.capitalize` |
| [`swapcase()`](../reference/api/pandas.Series.str.swapcase.md#pandas.Series.str.swapcase) | Equivalent to `str.swapcase` |
| [`normalize()`](../reference/api/pandas.Series.str.normalize.md#pandas.Series.str.normalize) | Return Unicode normal form. Equivalent to `unicodedata.normalize` |
| [`translate()`](../reference/api/pandas.Series.str.translate.md#pandas.Series.str.translate) | Equivalent to `str.translate` |
| [`isalnum()`](../reference/api/pandas.Series.str.isalnum.md#pandas.Series.str.isalnum) | Equivalent to `str.isalnum` |
| [`isalpha()`](../reference/api/pandas.Series.str.isalpha.md#pandas.Series.str.isalpha) | Equivalent to `str.isalpha` |
| [`isdigit()`](../reference/api/pandas.Series.str.isdigit.md#pandas.Series.str.isdigit) | Equivalent to `str.isdigit` |
| [`isspace()`](../reference/api/pandas.Series.str.isspace.md#pandas.Series.str.isspace) | Equivalent to `str.isspace` |
| [`islower()`](../reference/api/pandas.Series.str.islower.md#pandas.Series.str.islower) | Equivalent to `str.islower` |
| [`isupper()`](../reference/api/pandas.Series.str.isupper.md#pandas.Series.str.isupper) | Equivalent to `str.isupper` |
| [`istitle()`](../reference/api/pandas.Series.str.istitle.md#pandas.Series.str.istitle) | Equivalent to `str.istitle` |
| [`isnumeric()`](../reference/api/pandas.Series.str.isnumeric.md#pandas.Series.str.isnumeric) | Equivalent to `str.isnumeric` |
| [`isdecimal()`](../reference/api/pandas.Series.str.isdecimal.md#pandas.Series.str.isdecimal) | Equivalent to `str.isdecimal` |
