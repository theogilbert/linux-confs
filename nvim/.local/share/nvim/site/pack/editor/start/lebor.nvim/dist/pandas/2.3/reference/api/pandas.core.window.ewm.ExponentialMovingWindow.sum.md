[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.ewm.ExponentialMovingWindow.sum

# pandas.core.window.ewm.ExponentialMovingWindow.sum

## `ExponentialMovingWindow.sum(numeric_only=False, engine=None, engine_kwargs=None)`

Calculate the ewm (exponential weighted moment) sum.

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
> **[`pandas.Series.ewm`](pandas.Series.ewm.md#pandas.Series.ewm)**
>
> Calling ewm with Series data.
>
> **[`pandas.DataFrame.ewm`](pandas.DataFrame.ewm.md#pandas.DataFrame.ewm)**
>
> Calling ewm with DataFrames.
>
> **[`pandas.Series.sum`](pandas.Series.sum.md#pandas.Series.sum)**
>
> Aggregating sum for Series.
>
> **[`pandas.DataFrame.sum`](pandas.DataFrame.sum.md#pandas.DataFrame.sum)**
>
> Aggregating sum for DataFrame.

**Notes**

See [Numba engine](../../user_guide/window.md#window-numba-engine) and [Numba (JIT compilation)](../../user_guide/enhancingperf.md#enhancingperf-numba) for extended documentation and performance considerations for the Numba engine.

**Examples**

```python
>>> ser = pd.Series([1, 2, 3, 4])
>>> ser.ewm(alpha=.2).sum()
0    1.000
1    2.800
2    5.240
3    8.192
dtype: float64
```
