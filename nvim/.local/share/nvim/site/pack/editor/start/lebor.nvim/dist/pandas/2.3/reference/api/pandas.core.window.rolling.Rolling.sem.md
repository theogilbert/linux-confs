[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.rolling.Rolling.sem

# pandas.core.window.rolling.Rolling.sem

## `Rolling.sem(ddof=1, numeric_only=False)`

Calculate the rolling standard error of mean.

**Parameters:**

**ddof** : int, default 1

Delta Degrees of Freedom. The divisor used in calculations is `N - ddof`, where `N` represents the number of elements.

**numeric_only** : bool, default False

Include only float, int, boolean columns.

*Added in version 1.5.0.*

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
> **[`pandas.Series.sem`](pandas.Series.sem.md#pandas.Series.sem)**
>
> Aggregating sem for Series.
>
> **[`pandas.DataFrame.sem`](pandas.DataFrame.sem.md#pandas.DataFrame.sem)**
>
> Aggregating sem for DataFrame.

**Notes**

A minimum of one period is required for the calculation.

**Examples**

```python
>>> s = pd.Series([0, 1, 2, 3])
>>> s.rolling(2, min_periods=1).sem()
0         NaN
1    0.707107
2    0.707107
3    0.707107
dtype: float64
```
