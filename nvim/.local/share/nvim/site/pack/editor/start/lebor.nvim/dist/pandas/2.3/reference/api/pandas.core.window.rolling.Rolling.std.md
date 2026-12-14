[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.rolling.Rolling.std

# pandas.core.window.rolling.Rolling.std

## `Rolling.std(ddof=1, numeric_only=False, engine=None, engine_kwargs=None)`

Calculate the rolling standard deviation.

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
> **[`pandas.Series.rolling`](pandas.Series.rolling.md#pandas.Series.rolling)**
>
> Calling rolling with Series data.
>
> **[`pandas.DataFrame.rolling`](pandas.DataFrame.rolling.md#pandas.DataFrame.rolling)**
>
> Calling rolling with DataFrames.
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
>>> s.rolling(3).std()
0         NaN
1         NaN
2    0.577350
3    1.000000
4    1.000000
5    1.154701
6    0.000000
dtype: float64
```
