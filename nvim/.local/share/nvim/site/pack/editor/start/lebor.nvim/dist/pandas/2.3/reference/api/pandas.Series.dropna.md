[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.dropna

# pandas.Series.dropna

## `Series.dropna(*, axis=0, inplace=False, how=None, ignore_index=False)`

Return a new Series with missing values removed.

See the [User Guide](../../user_guide/missing_data.md#missing-data) for more on which values are considered missing, and how to work with missing data.

**Parameters:**

**axis** : {0 or ‘index’}

Unused. Parameter needed for compatibility with DataFrame.

**inplace** : bool, default False

If True, do operation inplace and return None.

**how** : str, optional

Not in use. Kept for compatibility.

**ignore_index** : bool, default `False`

If `True`, the resulting axis will be labeled 0, 1, …, n - 1.

*Added in version 2.0.0.*

**Returns:**

**Series or None**

Series with NA entries dropped from it or None if `inplace=True`.

> **See also**
>
> **[`Series.isna`](pandas.Series.isna.md#pandas.Series.isna)**
>
> Indicate missing values.
>
> **[`Series.notna`](pandas.Series.notna.md#pandas.Series.notna)**
>
> Indicate existing (non-missing) values.
>
> **[`Series.fillna`](pandas.Series.fillna.md#pandas.Series.fillna)**
>
> Replace missing values.
>
> **[`DataFrame.dropna`](pandas.DataFrame.dropna.md#pandas.DataFrame.dropna)**
>
> Drop rows or columns which contain NA values.
>
> **[`Index.dropna`](pandas.Index.dropna.md#pandas.Index.dropna)**
>
> Drop missing indices.

**Examples**

```python
>>> ser = pd.Series([1., 2., np.nan])
>>> ser
0    1.0
1    2.0
2    NaN
dtype: float64
```

Drop NA values from a Series.

```python
>>> ser.dropna()
0    1.0
1    2.0
dtype: float64
```

Empty strings are not considered NA values. `None` is considered an NA value.

```python
>>> ser = pd.Series([np.nan, 2, pd.NaT, '', None, 'I stay'])
>>> ser
0       NaN
1         2
2       NaT
3
4      None
5    I stay
dtype: object
>>> ser.dropna()
1         2
3
5    I stay
dtype: object
```
