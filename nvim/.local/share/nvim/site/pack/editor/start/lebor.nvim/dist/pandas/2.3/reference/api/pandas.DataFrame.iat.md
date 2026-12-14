[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.iat

# pandas.DataFrame.iat

## `property DataFrame.iat`

Access a single value for a row/column pair by integer position.

Similar to `iloc`, in that both provide integer-based lookups. Use `iat` if you only need to get or set a single value in a DataFrame or Series.

**Raises:**

**IndexError**

When integer position is out of bounds.

> **See also**
>
> **[`DataFrame.at`](pandas.DataFrame.at.md#pandas.DataFrame.at)**
>
> Access a single value for a row/column label pair.
>
> **[`DataFrame.loc`](pandas.DataFrame.loc.md#pandas.DataFrame.loc)**
>
> Access a group of rows and columns by label(s).
>
> **[`DataFrame.iloc`](pandas.DataFrame.iloc.md#pandas.DataFrame.iloc)**
>
> Access a group of rows and columns by integer position(s).

**Examples**

```python
>>> df = pd.DataFrame([[0, 2, 3], [0, 4, 1], [10, 20, 30]],
...                   columns=['A', 'B', 'C'])
>>> df
    A   B   C
0   0   2   3
1   0   4   1
2  10  20  30
```

Get value at specified row/column pair

```python
>>> df.iat[1, 2]
1
```

Set value at specified row/column pair

```python
>>> df.iat[1, 2] = 10
>>> df.iat[1, 2]
10
```

Get value within a series

```python
>>> df.loc[0].iat[1]
2
```
