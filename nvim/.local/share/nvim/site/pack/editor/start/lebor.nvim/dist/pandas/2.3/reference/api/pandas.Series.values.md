[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.values

# pandas.Series.values

## `property Series.values`

Return Series as ndarray or ndarray-like depending on the dtype.

> **Warning**
>
> We recommend using [`Series.array`](pandas.Series.array.md#pandas.Series.array) or [`Series.to_numpy()`](pandas.Series.to_numpy.md#pandas.Series.to_numpy), depending on whether you need a reference to the underlying data or a NumPy array.

**Returns:**

**numpy.ndarray or ndarray-like**

> **See also**
>
> **[`Series.array`](pandas.Series.array.md#pandas.Series.array)**
>
> Reference to the underlying data.
>
> **[`Series.to_numpy`](pandas.Series.to_numpy.md#pandas.Series.to_numpy)**
>
> A NumPy array representing the underlying data.

**Examples**

```python
>>> pd.Series([1, 2, 3]).values
array([1, 2, 3])
```

```python
>>> pd.Series(list('aabc')).values
array(['a', 'a', 'b', 'c'], dtype=object)
```

```python
>>> pd.Series(list('aabc')).astype('category').values
['a', 'a', 'b', 'c']
Categories (3, object): ['a', 'b', 'c']
```

Timezone aware datetime data is converted to UTC:

```python
>>> pd.Series(pd.date_range('20130101', periods=3,
...                         tz='US/Eastern')).values
array(['2013-01-01T05:00:00.000000000',
       '2013-01-02T05:00:00.000000000',
       '2013-01-03T05:00:00.000000000'], dtype='datetime64[ns]')
```
