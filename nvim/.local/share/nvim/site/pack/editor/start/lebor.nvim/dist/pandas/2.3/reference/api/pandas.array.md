[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.array

# pandas.array

## `pandas.array(data, dtype=None, copy=True)`

Create an array.

**Parameters:**

**data** : Sequence of objects

The scalars inside *data* should be instances of the scalar type for *dtype*. It’s expected that *data* represents a 1-dimensional array of data.

When *data* is an Index or Series, the underlying array will be extracted from *data*.

**dtype** : str, np.dtype, or ExtensionDtype, optional

The dtype to use for the array. This may be a NumPy dtype or an extension type registered with pandas using [`pandas.api.extensions.register_extension_dtype()`](pandas.api.extensions.register_extension_dtype.md#pandas.api.extensions.register_extension_dtype).

If not specified, there are two possibilities:

1. When *data* is a [`Series`](pandas.Series.md#pandas.Series), [`Index`](pandas.Index.md#pandas.Index), or `ExtensionArray`, the *dtype* will be taken from the data.
2. Otherwise, pandas will attempt to infer the *dtype* from the data.

Note that when *data* is a NumPy array, `data.dtype` is *not* used for inferring the array type. This is because NumPy cannot represent all the types of data that can be held in extension arrays.

Currently, pandas will infer an extension dtype for sequences of

| Scalar Type | Array Type |
| --- | --- |
| [`pandas.Interval`](pandas.Interval.md#pandas.Interval) | [`pandas.arrays.IntervalArray`](pandas.arrays.IntervalArray.md#pandas.arrays.IntervalArray) |
| [`pandas.Period`](pandas.Period.md#pandas.Period) | [`pandas.arrays.PeriodArray`](pandas.arrays.PeriodArray.md#pandas.arrays.PeriodArray) |
| [`datetime.datetime`](https://docs.python.org/3/library/datetime.html#datetime.datetime) | [`pandas.arrays.DatetimeArray`](pandas.arrays.DatetimeArray.md#pandas.arrays.DatetimeArray) |
| [`datetime.timedelta`](https://docs.python.org/3/library/datetime.html#datetime.timedelta) | [`pandas.arrays.TimedeltaArray`](pandas.arrays.TimedeltaArray.md#pandas.arrays.TimedeltaArray) |
| [`int`](https://docs.python.org/3/library/functions.html#int) | [`pandas.arrays.IntegerArray`](pandas.arrays.IntegerArray.md#pandas.arrays.IntegerArray) |
| [`float`](https://docs.python.org/3/library/functions.html#float) | [`pandas.arrays.FloatingArray`](pandas.arrays.FloatingArray.md#pandas.arrays.FloatingArray) |
| [`str`](https://docs.python.org/3/library/stdtypes.html#str) | [`pandas.arrays.StringArray`](pandas.arrays.StringArray.md#pandas.arrays.StringArray) or [`pandas.arrays.ArrowStringArray`](pandas.arrays.ArrowStringArray.md#pandas.arrays.ArrowStringArray) |
| [`bool`](https://docs.python.org/3/library/functions.html#bool) | [`pandas.arrays.BooleanArray`](pandas.arrays.BooleanArray.md#pandas.arrays.BooleanArray) |

The ExtensionArray created when the scalar type is [`str`](https://docs.python.org/3/library/stdtypes.html#str) is determined by `pd.options.mode.string_storage` if the dtype is not explicitly given.

For all other cases, NumPy’s usual inference rules will be used.

**copy** : bool, default True

Whether to copy the data, even if not necessary. Depending on the type of *data*, creating the new array may require copying data, even if `copy=False`.

**Returns:**

**ExtensionArray**

The newly created array.

**Raises:**

**ValueError**

When *data* is not 1-dimensional.

> **See also**
>
> **[`numpy.array`](https://numpy.org/doc/stable/reference/generated/numpy.array.html#numpy.array)**
>
> Construct a NumPy array.
>
> **[`Series`](pandas.Series.md#pandas.Series)**
>
> Construct a pandas Series.
>
> **[`Index`](pandas.Index.md#pandas.Index)**
>
> Construct a pandas Index.
>
> **[`arrays.NumpyExtensionArray`](pandas.arrays.NumpyExtensionArray.md#pandas.arrays.NumpyExtensionArray)**
>
> ExtensionArray wrapping a NumPy array.
>
> **[`Series.array`](pandas.Series.array.md#pandas.Series.array)**
>
> Extract the array stored within a Series.

**Notes**

Omitting the *dtype* argument means pandas will attempt to infer the best array type from the values in the data. As new array types are added by pandas and 3rd party libraries, the “best” array type may change. We recommend specifying *dtype* to ensure that

1. the correct array type for the data is returned
2. the returned array type doesn’t change as new extension types are added by pandas and third-party libraries

Additionally, if the underlying memory representation of the returned array matters, we recommend specifying the *dtype* as a concrete object rather than a string alias or allowing it to be inferred. For example, a future version of pandas or a 3rd-party library may include a dedicated ExtensionArray for string data. In this event, the following would no longer return a [`arrays.NumpyExtensionArray`](pandas.arrays.NumpyExtensionArray.md#pandas.arrays.NumpyExtensionArray) backed by a NumPy array.

```python
>>> pd.array(['a', 'b'], dtype=str)
<NumpyExtensionArray>
['a', 'b']
Length: 2, dtype: str32
```

This would instead return the new ExtensionArray dedicated for string data. If you really need the new array to be backed by a NumPy array, specify that in the dtype.

```python
>>> pd.array(['a', 'b'], dtype=np.dtype("<U1"))
<NumpyExtensionArray>
['a', 'b']
Length: 2, dtype: str32
```

Finally, Pandas has arrays that mostly overlap with NumPy

> - [`arrays.DatetimeArray`](pandas.arrays.DatetimeArray.md#pandas.arrays.DatetimeArray)
> - [`arrays.TimedeltaArray`](pandas.arrays.TimedeltaArray.md#pandas.arrays.TimedeltaArray)

When data with a `datetime64[ns]` or `timedelta64[ns]` dtype is passed, pandas will always return a `DatetimeArray` or `TimedeltaArray` rather than a `NumpyExtensionArray`. This is for symmetry with the case of timezone-aware data, which NumPy does not natively support.

```python
>>> pd.array(['2015', '2016'], dtype='datetime64[ns]')
<DatetimeArray>
['2015-01-01 00:00:00', '2016-01-01 00:00:00']
Length: 2, dtype: datetime64[ns]
```

```python
>>> pd.array(["1h", "2h"], dtype='timedelta64[ns]')
<TimedeltaArray>
['0 days 01:00:00', '0 days 02:00:00']
Length: 2, dtype: timedelta64[ns]
```

**Examples**

If a dtype is not specified, pandas will infer the best dtype from the values. See the description of *dtype* for the types pandas infers for.

```python
>>> pd.array([1, 2])
<IntegerArray>
[1, 2]
Length: 2, dtype: Int64
```

```python
>>> pd.array([1, 2, np.nan])
<IntegerArray>
[1, 2, <NA>]
Length: 3, dtype: Int64
```

```python
>>> pd.array([1.1, 2.2])
<FloatingArray>
[1.1, 2.2]
Length: 2, dtype: Float64
```

```python
>>> pd.array(["a", None, "c"])
<StringArray>
['a', <NA>, 'c']
Length: 3, dtype: string
```

```python
>>> with pd.option_context("string_storage", "pyarrow"):
...     arr = pd.array(["a", None, "c"])
...
>>> arr
<ArrowStringArray>
['a', <NA>, 'c']
Length: 3, dtype: string
```

```python
>>> pd.array([pd.Period('2000', freq="D"), pd.Period("2000", freq="D")])
<PeriodArray>
['2000-01-01', '2000-01-01']
Length: 2, dtype: period[D]
```

You can use the string alias for *dtype*

```python
>>> pd.array(['a', 'b', 'a'], dtype='category')
['a', 'b', 'a']
Categories (2, object): ['a', 'b']
```

Or specify the actual dtype

```python
>>> pd.array(['a', 'b', 'a'],
...          dtype=pd.CategoricalDtype(['a', 'b', 'c'], ordered=True))
['a', 'b', 'a']
Categories (3, object): ['a' < 'b' < 'c']
```

If pandas does not infer a dedicated extension type a [`arrays.NumpyExtensionArray`](pandas.arrays.NumpyExtensionArray.md#pandas.arrays.NumpyExtensionArray) is returned.

```python
>>> pd.array([1 + 1j, 3 + 2j])
<NumpyExtensionArray>
[(1+1j), (3+2j)]
Length: 2, dtype: complex128
```

As mentioned in the “Notes” section, new extension types may be added in the future (by pandas or 3rd party libraries), causing the return value to no longer be a [`arrays.NumpyExtensionArray`](pandas.arrays.NumpyExtensionArray.md#pandas.arrays.NumpyExtensionArray). Specify the *dtype* as a NumPy dtype if you need to ensure there’s no future change in behavior.

```python
>>> pd.array([1, 2], dtype=np.dtype("int32"))
<NumpyExtensionArray>
[1, 2]
Length: 2, dtype: int32
```

*data* must be 1-dimensional. A ValueError is raised when the input has the wrong dimensionality.

```python
>>> pd.array(1)
Traceback (most recent call last):
  ...
ValueError: Cannot pass scalar '1' to 'pandas.array'.
```
