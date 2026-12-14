[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.expanding.Expanding.skew

# pandas.core.window.expanding.Expanding.skew

## `Expanding.skew(numeric_only=False)`

Calculate the expanding unbiased skewness.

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
> **[`pandas.Series.expanding`](pandas.Series.expanding.md#pandas.Series.expanding)**
>
> Calling expanding with Series data.
>
> **[`pandas.DataFrame.expanding`](pandas.DataFrame.expanding.md#pandas.DataFrame.expanding)**
>
> Calling expanding with DataFrames.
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
>>> ser = pd.Series([-1, 0, 2, -1, 2], index=['a', 'b', 'c', 'd', 'e'])
>>> ser.expanding().skew()
a         NaN
b         NaN
c    0.935220
d    1.414214
e    0.315356
dtype: float64
```
