[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.rolling.Rolling.median

# pandas.core.window.rolling.Rolling.median

## `Rolling.median(numeric_only=False, engine=None, engine_kwargs=None)`

Calculate the rolling median.

**Parameters:**

**numeric_only** : bool, default False

Include only float, int, boolean columns.

*Added in version 1.5.0.*

**engine** : str, default None

- `'cython'` : Runs the operation through C-extensions from cython.
- `'numba'` : Runs the operation through JIT compiled code from numba.
- `None` : Defaults to `'cython'` or globally setting `compute.use_numba`

  *Added in version 1.3.0.*

**engine_kwargs** : dict, default None

- For `'cython'` engine, there are no accepted `engine_kwargs`
- For `'numba'` engine, the engine can accept `nopython`, `nogil` and `parallel` dictionary keys. The values must either be `True` or `False`. The default `engine_kwargs` for the `'numba'` engine is `{'nopython': True, 'nogil': False, 'parallel': False}`

  *Added in version 1.3.0.*

**Returns:**

**Series or DataFrame**

Return type is the same as the original object with `np.float64` dtype.

> **See also**
>
> **[`pandas.Series.rolling`](pandas.Series.rolling.md#pandas.Series.rolling)**
>
> Calling rolling with Series data.
>
> **[`pandas.DataFrame.rolling`](pandas.DataFrame.rolling.md#pandas.DataFrame.rolling)**
>
> Calling rolling with DataFrames.
>
> **[`pandas.Series.median`](pandas.Series.median.md#pandas.Series.median)**
>
> Aggregating median for Series.
>
> **[`pandas.DataFrame.median`](pandas.DataFrame.median.md#pandas.DataFrame.median)**
>
> Aggregating median for DataFrame.

**Notes**

See [Numba engine](../../user_guide/window.md#window-numba-engine) and [Numba (JIT compilation)](../../user_guide/enhancingperf.md#enhancingperf-numba) for extended documentation and performance considerations for the Numba engine.

**Examples**

Compute the rolling median of a series with a window size of 3.

```python
>>> s = pd.Series([0, 1, 2, 3, 4])
>>> s.rolling(3).median()
0    NaN
1    NaN
2    1.0
3    2.0
4    3.0
dtype: float64
```
