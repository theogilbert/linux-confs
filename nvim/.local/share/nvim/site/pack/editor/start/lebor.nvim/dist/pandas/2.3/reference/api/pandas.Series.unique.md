[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.unique

# pandas.Series.unique

## `Series.unique()`

Return unique values of Series object.

Uniques are returned in order of appearance. Hash table-based unique, therefore does NOT sort.

**Returns:**

**ndarray or ExtensionArray**

The unique values returned as a NumPy array. See Notes.

> **See also**
>
> **[`Series.drop_duplicates`](pandas.Series.drop_duplicates.md#pandas.Series.drop_duplicates)**
>
> Return Series with duplicate values removed.
>
> **[`unique`](pandas.unique.md#pandas.unique)**
>
> Top-level unique method for any 1-d array-like object.
>
> **[`Index.unique`](pandas.Index.unique.md#pandas.Index.unique)**
>
> Return Index with unique values from an Index object.

**Notes**

Returns the unique values as a NumPy array. In case of an extension-array backed Series, a new [`ExtensionArray`](pandas.api.extensions.ExtensionArray.md#pandas.api.extensions.ExtensionArray) of that type with just the unique values is returned. This includes

> - Categorical
> - Period
> - Datetime with Timezone
> - Datetime without Timezone
> - Timedelta
> - Interval
> - Sparse
> - IntegerNA

See Examples section.

**Examples**

```python
>>> pd.Series([2, 1, 3, 3], name='A').unique()
array([2, 1, 3])
```

```python
>>> pd.Series([pd.Timestamp('2016-01-01') for _ in range(3)]).unique()
<DatetimeArray>
['2016-01-01 00:00:00']
Length: 1, dtype: datetime64[ns]
```

```python
>>> pd.Series([pd.Timestamp('2016-01-01', tz='US/Eastern')
...            for _ in range(3)]).unique()
<DatetimeArray>
['2016-01-01 00:00:00-05:00']
Length: 1, dtype: datetime64[ns, US/Eastern]
```

An Categorical will return categories in the order of appearance and with the same dtype.

```python
>>> pd.Series(pd.Categorical(list('baabc'))).unique()
['b', 'a', 'c']
Categories (3, object): ['a', 'b', 'c']
>>> pd.Series(pd.Categorical(list('baabc'), categories=list('abc'),
...                          ordered=True)).unique()
['b', 'a', 'c']
Categories (3, object): ['a' < 'b' < 'c']
```
