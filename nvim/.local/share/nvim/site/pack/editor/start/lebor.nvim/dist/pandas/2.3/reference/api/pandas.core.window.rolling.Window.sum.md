[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.rolling.Window.sum

# pandas.core.window.rolling.Window.sum

## `Window.sum(numeric_only=False, **kwargs)`

Calculate the rolling weighted window sum.

**Parameters:**

**numeric_only** : bool, default False

Include only float, int, boolean columns.

*Added in version 1.5.0.*

**\*\*kwargs**

Keyword arguments to configure the `SciPy` weighted window type.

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
> **[`pandas.Series.sum`](pandas.Series.sum.md#pandas.Series.sum)**
>
> Aggregating sum for Series.
>
> **[`pandas.DataFrame.sum`](pandas.DataFrame.sum.md#pandas.DataFrame.sum)**
>
> Aggregating sum for DataFrame.

**Examples**

```python
>>> ser = pd.Series([0, 1, 5, 2, 8])
```

To get an instance of `Window` we need to pass the parameter *win_type*.

```python
>>> type(ser.rolling(2, win_type='gaussian'))
<class 'pandas.core.window.rolling.Window'>
```

In order to use the *SciPy* Gaussian window we need to provide the parameters *M* and *std*. The parameter *M* corresponds to 2 in our example. We pass the second parameter *std* as a parameter of the following method (*sum* in this case):

```python
>>> ser.rolling(2, win_type='gaussian').sum(std=3)
0         NaN
1    0.986207
2    5.917243
3    6.903450
4    9.862071
dtype: float64
```
