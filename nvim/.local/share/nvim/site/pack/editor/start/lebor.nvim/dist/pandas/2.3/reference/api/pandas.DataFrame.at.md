[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.at

# pandas.DataFrame.at

## `property DataFrame.at`

Access a single value for a row/column label pair.

Similar to `loc`, in that both provide label-based lookups. Use `at` if you only need to get or set a single value in a DataFrame or Series.

**Raises:**

**KeyError**

If getting a value and ‘label’ does not exist in a DataFrame or Series.

**ValueError**

If row/column label pair is not a tuple or if any label from the pair is not a scalar for DataFrame. If label is list-like (*excluding* NamedTuple) for Series.

> **See also**
>
> **[`DataFrame.at`](#pandas.DataFrame.at)**
>
> Access a single value for a row/column pair by label.
>
> **[`DataFrame.iat`](pandas.DataFrame.iat.md#pandas.DataFrame.iat)**
>
> Access a single value for a row/column pair by integer position.
>
> **[`DataFrame.loc`](pandas.DataFrame.loc.md#pandas.DataFrame.loc)**
>
> Access a group of rows and columns by label(s).
>
> **[`DataFrame.iloc`](pandas.DataFrame.iloc.md#pandas.DataFrame.iloc)**
>
> Access a group of rows and columns by integer position(s).
>
> **[`Series.at`](pandas.Series.at.md#pandas.Series.at)**
>
> Access a single value by label.
>
> **[`Series.iat`](pandas.Series.iat.md#pandas.Series.iat)**
>
> Access a single value by integer position.
>
> **[`Series.loc`](pandas.Series.loc.md#pandas.Series.loc)**
>
> Access a group of rows by label(s).
>
> **[`Series.iloc`](pandas.Series.iloc.md#pandas.Series.iloc)**
>
> Access a group of rows by integer position(s).

**Notes**

See [Fast scalar value getting and setting](../../user_guide/indexing.md#indexing-basics-get-value) for more details.

**Examples**

```python
>>> df = pd.DataFrame([[0, 2, 3], [0, 4, 1], [10, 20, 30]],
...                   index=[4, 5, 6], columns=['A', 'B', 'C'])
>>> df
    A   B   C
4   0   2   3
5   0   4   1
6  10  20  30
```

Get value at specified row/column pair

```python
>>> df.at[4, 'B']
2
```

Set value at specified row/column pair

```python
>>> df.at[4, 'B'] = 10
>>> df.at[4, 'B']
10
```

Get value within a Series

```python
>>> df.loc[5].at['B']
4
```
