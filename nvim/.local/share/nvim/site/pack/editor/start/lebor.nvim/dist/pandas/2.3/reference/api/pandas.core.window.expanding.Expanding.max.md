[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.expanding.Expanding.max

# pandas.core.window.expanding.Expanding.max

## `Expanding.max(numeric_only=False, engine=None, engine_kwargs=None)`

Calculate the expanding maximum.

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
> **[`pandas.Series.expanding`](pandas.Series.expanding.md#pandas.Series.expanding)**
>
> Calling expanding with Series data.
>
> **[`pandas.DataFrame.expanding`](pandas.DataFrame.expanding.md#pandas.DataFrame.expanding)**
>
> Calling expanding with DataFrames.
>
> **[`pandas.Series.max`](pandas.Series.max.md#pandas.Series.max)**
>
> Aggregating max for Series.
>
> **[`pandas.DataFrame.max`](pandas.DataFrame.max.md#pandas.DataFrame.max)**
>
> Aggregating max for DataFrame.

**Notes**

See [Numba engine](../../user_guide/window.md#window-numba-engine) and [Numba (JIT compilation)](../../user_guide/enhancingperf.md#enhancingperf-numba) for extended documentation and performance considerations for the Numba engine.

**Examples**

```python
>>> ser = pd.Series([3, 2, 1, 4], index=['a', 'b', 'c', 'd'])
>>> ser.expanding().max()
a    3.0
b    3.0
c    3.0
d    4.0
dtype: float64
```
