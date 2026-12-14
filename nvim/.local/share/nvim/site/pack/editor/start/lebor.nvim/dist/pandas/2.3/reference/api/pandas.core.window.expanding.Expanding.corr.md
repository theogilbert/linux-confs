[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Window](../window.md) » pandas.core.window.expanding.Expanding.corr

# pandas.core.window.expanding.Expanding.corr

## `Expanding.corr(other=None, pairwise=None, ddof=1, numeric_only=False)`

Calculate the expanding correlation.

**Parameters:**

**other** : Series or DataFrame, optional

If not supplied then will default to self and produce pairwise output.

**pairwise** : bool, default None

If False then only matching columns between self and other will be used and the output will be a DataFrame. If True then all pairwise combinations will be calculated and the output will be a MultiIndexed DataFrame in the case of DataFrame inputs. In the case of missing elements, only complete pairwise observations will be used.

**numeric_only** : bool, default False

Include only float, int, boolean columns.

*Added in version 1.5.0.*

**Returns:**

**Series or DataFrame**

Return type is the same as the original object with `np.float64` dtype.

> **See also**
>
> **[`cov`](pandas.core.window.expanding.Expanding.cov.md#pandas.core.window.expanding.Expanding.cov)**
>
> Similar method to calculate covariance.
>
> **[`numpy.corrcoef`](https://numpy.org/doc/stable/reference/generated/numpy.corrcoef.html#numpy.corrcoef)**
>
> NumPy Pearson’s correlation calculation.
>
> **[`pandas.Series.expanding`](pandas.Series.expanding.md#pandas.Series.expanding)**
>
> Calling expanding with Series data.
>
> **[`pandas.DataFrame.expanding`](pandas.DataFrame.expanding.md#pandas.DataFrame.expanding)**
>
> Calling expanding with DataFrames.
>
> **[`pandas.Series.corr`](pandas.Series.corr.md#pandas.Series.corr)**
>
> Aggregating corr for Series.
>
> **[`pandas.DataFrame.corr`](pandas.DataFrame.corr.md#pandas.DataFrame.corr)**
>
> Aggregating corr for DataFrame.

**Notes**

This function uses Pearson’s definition of correlation ([https://en.wikipedia.org/wiki/Pearson_correlation_coefficient](https://en.wikipedia.org/wiki/Pearson_correlation_coefficient)).

When *other* is not specified, the output will be self correlation (e.g. all 1’s), except for [`DataFrame`](pandas.DataFrame.md#pandas.DataFrame) inputs with *pairwise* set to *True*.

Function will return `NaN` for correlations of equal valued sequences; this is the result of a 0/0 division error.

When *pairwise* is set to *False*, only matching columns between *self* and *other* will be used.

When *pairwise* is set to *True*, the output will be a MultiIndex DataFrame with the original index on the first level, and the *other* DataFrame columns on the second level.

In the case of missing elements, only complete pairwise observations will be used.

**Examples**

```python
>>> ser1 = pd.Series([1, 2, 3, 4], index=['a', 'b', 'c', 'd'])
>>> ser2 = pd.Series([10, 11, 13, 16], index=['a', 'b', 'c', 'd'])
>>> ser1.expanding().corr(ser2)
a         NaN
b    1.000000
c    0.981981
d    0.975900
dtype: float64
```
