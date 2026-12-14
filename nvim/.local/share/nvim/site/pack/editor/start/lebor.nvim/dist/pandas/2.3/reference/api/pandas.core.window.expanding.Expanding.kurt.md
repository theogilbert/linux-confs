[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.expanding.Expanding.kurt

# pandas.core.window.expanding.Expanding.kurt

## `Expanding.kurt(numeric_only=False)`

Calculate the expanding Fisher’s definition of kurtosis without bias.

**Parameters:**

**numeric_only** : bool, default False

Include only float, int, boolean columns.

*Added in version 1.5.0.*

**Returns:**

**Series or DataFrame**

Return type is the same as the original object with `np.float64` dtype.

> **See also**
>
> **[`scipy.stats.kurtosis`](https://docs.scipy.org/doc/scipy/reference/generated/scipy.stats.kurtosis.html#scipy.stats.kurtosis)**
>
> Reference SciPy method.
>
> **[`pandas.Series.expanding`](pandas.Series.expanding.md#pandas.Series.expanding)**
>
> Calling expanding with Series data.
>
> **[`pandas.DataFrame.expanding`](pandas.DataFrame.expanding.md#pandas.DataFrame.expanding)**
>
> Calling expanding with DataFrames.
>
> **[`pandas.Series.kurt`](pandas.Series.kurt.md#pandas.Series.kurt)**
>
> Aggregating kurt for Series.
>
> **[`pandas.DataFrame.kurt`](pandas.DataFrame.kurt.md#pandas.DataFrame.kurt)**
>
> Aggregating kurt for DataFrame.

**Notes**

A minimum of four periods is required for the calculation.

**Examples**

The example below will show a rolling calculation with a window size of four matching the equivalent function call using *scipy.stats*.

```python
>>> arr = [1, 2, 3, 4, 999]
>>> import scipy.stats
>>> print(f"{scipy.stats.kurtosis(arr[:-1], bias=False):.6f}")
-1.200000
>>> print(f"{scipy.stats.kurtosis(arr, bias=False):.6f}")
4.999874
>>> s = pd.Series(arr)
>>> s.expanding(4).kurt()
0         NaN
1         NaN
2         NaN
3   -1.200000
4    4.999874
dtype: float64
```
