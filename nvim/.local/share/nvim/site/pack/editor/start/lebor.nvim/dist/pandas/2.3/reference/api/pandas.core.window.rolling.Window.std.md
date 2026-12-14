[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.rolling.Window.std

# pandas.core.window.rolling.Window.std

## `Window.std(ddof=1, numeric_only=False, **kwargs)`

Calculate the rolling weighted window standard deviation.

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
> **[`pandas.Series.std`](pandas.Series.std.md#pandas.Series.std)**
>
> Aggregating std for Series.
>
> **[`pandas.DataFrame.std`](pandas.DataFrame.std.md#pandas.DataFrame.std)**
>
> Aggregating std for DataFrame.

**Examples**

```python
>>> ser = pd.Series([0, 1, 5, 2, 8])
```

To get an instance of `Window` we need to pass the parameter *win_type*.

```python
>>> type(ser.rolling(2, win_type='gaussian'))
<class 'pandas.core.window.rolling.Window'>
```

In order to use the *SciPy* Gaussian window we need to provide the parameters *M* and *std*. The parameter *M* corresponds to 2 in our example. We pass the second parameter *std* as a parameter of the following method:

```python
>>> ser.rolling(2, win_type='gaussian').std(std=3)
0         NaN
1    0.707107
2    2.828427
3    2.121320
4    4.242641
dtype: float64
```
