[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.rolling.Rolling.skew

# pandas.core.window.rolling.Rolling.skew

## `Rolling.skew(numeric_only=False)`

Calculate the rolling unbiased skewness.

**Parameters:**

**numeric_only** : bool, default False

Include only float, int, boolean columns.

*Added in version 1.5.0.*

**Returns:**

**Series or DataFrame**

Return type is the same as the original object with `np.float64` dtype.

> **See also**
>
> **[`scipy.stats.skew`](https://docs.scipy.org/doc/scipy/reference/generated/scipy.stats.skew.html#scipy.stats.skew)**
>
> Third moment of a probability density.
>
> **[`pandas.Series.rolling`](pandas.Series.rolling.md#pandas.Series.rolling)**
>
> Calling rolling with Series data.
>
> **[`pandas.DataFrame.rolling`](pandas.DataFrame.rolling.md#pandas.DataFrame.rolling)**
>
> Calling rolling with DataFrames.
>
> **[`pandas.Series.skew`](pandas.Series.skew.md#pandas.Series.skew)**
>
> Aggregating skew for Series.
>
> **[`pandas.DataFrame.skew`](pandas.DataFrame.skew.md#pandas.DataFrame.skew)**
>
> Aggregating skew for DataFrame.

**Notes**

A minimum of three periods is required for the rolling calculation.

**Examples**

```python
>>> ser = pd.Series([1, 5, 2, 7, 15, 6])
>>> ser.rolling(3).skew().round(6)
0         NaN
1         NaN
2    1.293343
3   -0.585583
4    0.670284
5    1.652317
dtype: float64
```
