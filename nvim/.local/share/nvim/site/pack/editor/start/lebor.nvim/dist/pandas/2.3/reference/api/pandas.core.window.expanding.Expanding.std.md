[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.expanding.Expanding.std

# pandas.core.window.expanding.Expanding.std

## `Expanding.std(ddof=1, numeric_only=False, engine=None, engine_kwargs=None)`

Calculate the expanding standard deviation.

**Parameters:**

**ddof** : int, default 1

Delta Degrees of Freedom. The divisor used in calculations is `N - ddof`, where `N` represents the number of elements.

**numeric_only** : bool, default False

Include only float, int, boolean columns.

*Added in version 1.5.0.*

**engine** : str, default None

- `'cython'` : Runs the operation through C-extensions from cython.
- `'numba'` : Runs the operation through JIT compiled code from numba.
- `None` : Defaults to `'cython'` or globally setting `compute.use_numba`

  *Added in version 1.4.0.*

**engine_kwargs** : dict, default None

- For `'cython'` engine, there are no accepted `engine_kwargs`
- For `'numba'` engine, the engine can accept `nopython`, `nogil` and `parallel` dictionary keys. The values must either be `True` or `False`. The default `engine_kwargs` for the `'numba'` engine is `{'nopython': True, 'nogil': False, 'parallel': False}`

  *Added in version 1.4.0.*

**Returns:**

**Series or DataFrame**

Return type is the same as the original object with `np.float64` dtype.

> **See also**
>
> **[`numpy.std`](https://numpy.org/doc/stable/reference/generated/numpy.std.html#numpy.std)**
>
> Equivalent method for NumPy array.
>
> **[`pandas.Series.expanding`](pandas.Series.expanding.md#pandas.Series.expanding)**
>
> Calling expanding with Series data.
>
> **[`pandas.DataFrame.expanding`](pandas.DataFrame.expanding.md#pandas.DataFrame.expanding)**
>
> Calling expanding with DataFrames.
>
> **[`pandas.Series.std`](pandas.Series.std.md#pandas.Series.std)**
>
> Aggregating std for Series.
>
> **[`pandas.DataFrame.std`](pandas.DataFrame.std.md#pandas.DataFrame.std)**
>
> Aggregating std for DataFrame.

**Notes**

The default `ddof` of 1 used in `Series.std()` is different than the default `ddof` of 0 in [`numpy.std()`](https://numpy.org/doc/stable/reference/generated/numpy.std.html#numpy.std).

A minimum of one period is required for the rolling calculation.

**Examples**

```python
>>> s = pd.Series([5, 5, 6, 7, 5, 5, 5])
```

```python
>>> s.expanding(3).std()
0         NaN
1         NaN
2    0.577350
3    0.957427
4    0.894427
5    0.836660
6    0.786796
dtype: float64
```
