[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.ewm.ExponentialMovingWindow.std

# pandas.core.window.ewm.ExponentialMovingWindow.std

## `ExponentialMovingWindow.std(bias=False, numeric_only=False)`

Calculate the ewm (exponential weighted moment) standard deviation.

**Parameters:**

**bias** : bool, default False

Use a standard estimation bias correction.

**numeric_only** : bool, default False

Include only float, int, boolean columns.

*Added in version 1.5.0.*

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
> **[`pandas.Series.std`](pandas.Series.std.md#pandas.Series.std)**
>
> Aggregating std for Series.
>
> **[`pandas.DataFrame.std`](pandas.DataFrame.std.md#pandas.DataFrame.std)**
>
> Aggregating std for DataFrame.

**Examples**

```python
>>> ser = pd.Series([1, 2, 3, 4])
>>> ser.ewm(alpha=.2).std()
0         NaN
1    0.707107
2    0.995893
3    1.277320
dtype: float64
```
