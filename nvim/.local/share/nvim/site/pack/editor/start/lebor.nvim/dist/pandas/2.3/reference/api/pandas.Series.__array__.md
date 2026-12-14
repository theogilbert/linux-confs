[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.\_\_array\_\_

# pandas.Series.\_\_array\_\_

## `Series.__array__(dtype=None, copy=None)`

Return the values as a NumPy array.

Users should not call this directly. Rather, it is invoked by [`numpy.array()`](https://numpy.org/doc/stable/reference/generated/numpy.array.html#numpy.array) and [`numpy.asarray()`](https://numpy.org/doc/stable/reference/generated/numpy.asarray.html#numpy.asarray).

**Parameters:**

**dtype** : str or numpy.dtype, optional

The dtype to use for the resulting NumPy array. By default, the dtype is inferred from the data.

**copy** : bool or None, optional

See [`numpy.asarray()`](https://numpy.org/doc/stable/reference/generated/numpy.asarray.html#numpy.asarray).

**Returns:**

**numpy.ndarray**

The values in the series converted to a [`numpy.ndarray`](https://numpy.org/doc/stable/reference/generated/numpy.ndarray.html#numpy.ndarray) with the specified *dtype*.

> **See also**
>
> **[`array`](pandas.array.md#pandas.array)**
>
> Create a new array from data.
>
> **[`Series.array`](pandas.Series.array.md#pandas.Series.array)**
>
> Zero-copy view to the array backing the Series.
>
> **[`Series.to_numpy`](pandas.Series.to_numpy.md#pandas.Series.to_numpy)**
>
> Series method for similar behavior.

**Examples**

```python
>>> ser = pd.Series([1, 2, 3])
>>> np.asarray(ser)
array([1, 2, 3])
```

For timezone-aware data, the timezones may be retained with `dtype='object'`

```python
>>> tzser = pd.Series(pd.date_range('2000', periods=2, tz="CET"))
>>> np.asarray(tzser, dtype="object")
array([Timestamp('2000-01-01 00:00:00+0100', tz='CET'),
       Timestamp('2000-01-02 00:00:00+0100', tz='CET')],
      dtype=object)
```

Or the values may be localized to UTC and the tzinfo discarded with `dtype='datetime64[ns]'`

```python
>>> np.asarray(tzser, dtype="datetime64[ns]")
array(['1999-12-31T23:00:00.000000000', ...],
      dtype='datetime64[ns]')
```
