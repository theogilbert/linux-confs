[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Resampling](../resampling.md) » pandas.core.resample.Resampler.fillna

# pandas.core.resample.Resampler.fillna

## `final Resampler.fillna(method, limit=None)`

Fill missing values introduced by upsampling.

In statistics, imputation is the process of replacing missing data with substituted values [\[1\]](#r26d0aea2a9b7-1). When resampling data, missing values may appear (e.g., when the resampling frequency is higher than the original frequency).

Missing values that existed in the original data will not be modified.

**Parameters:**

**method** : {‘pad’, ‘backfill’, ‘ffill’, ‘bfill’, ‘nearest’}

Method to use for filling holes in resampled data

- ‘pad’ or ‘ffill’: use previous valid observation to fill gap (forward fill).
- ‘backfill’ or ‘bfill’: use next valid observation to fill gap.
- ‘nearest’: use nearest valid observation to fill gap.

**limit** : int, optional

Limit of how many consecutive missing values to fill.

**Returns:**

**Series or DataFrame**

An upsampled Series or DataFrame with missing values filled.

> **See also**
>
> **[`bfill`](pandas.core.resample.Resampler.bfill.md#pandas.core.resample.Resampler.bfill)**
>
> Backward fill NaN values in the resampled data.
>
> **[`ffill`](pandas.core.resample.Resampler.ffill.md#pandas.core.resample.Resampler.ffill)**
>
> Forward fill NaN values in the resampled data.
>
> **[`nearest`](pandas.core.resample.Resampler.nearest.md#pandas.core.resample.Resampler.nearest)**
>
> Fill NaN values in the resampled data with nearest neighbor starting from center.
>
> **[`interpolate`](pandas.core.resample.Resampler.interpolate.md#pandas.core.resample.Resampler.interpolate)**
>
> Fill NaN values using interpolation.
>
> **`Series.fillna`**
>
> Fill NaN values in the Series using the specified method, which can be ‘bfill’ and ‘ffill’.
>
> **`DataFrame.fillna`**
>
> Fill NaN values in the DataFrame using the specified method, which can be ‘bfill’ and ‘ffill’.

**References**

\[[1](#id1)\]

[https://en.wikipedia.org/wiki/Imputation\_(statistics](https://en.wikipedia.org/wiki/Imputation_%28statistics))

**Examples**

Resampling a Series:

```python
>>> s = pd.Series([1, 2, 3],
...               index=pd.date_range('20180101', periods=3, freq='h'))
>>> s
2018-01-01 00:00:00    1
2018-01-01 01:00:00    2
2018-01-01 02:00:00    3
Freq: h, dtype: int64
```

Without filling the missing values you get:

```python
>>> s.resample("30min").asfreq()
2018-01-01 00:00:00    1.0
2018-01-01 00:30:00    NaN
2018-01-01 01:00:00    2.0
2018-01-01 01:30:00    NaN
2018-01-01 02:00:00    3.0
Freq: 30min, dtype: float64
```

```python
>>> s.resample('30min').fillna("backfill")
2018-01-01 00:00:00    1
2018-01-01 00:30:00    2
2018-01-01 01:00:00    2
2018-01-01 01:30:00    3
2018-01-01 02:00:00    3
Freq: 30min, dtype: int64
```

```python
>>> s.resample('15min').fillna("backfill", limit=2)
2018-01-01 00:00:00    1.0
2018-01-01 00:15:00    NaN
2018-01-01 00:30:00    2.0
2018-01-01 00:45:00    2.0
2018-01-01 01:00:00    2.0
2018-01-01 01:15:00    NaN
2018-01-01 01:30:00    3.0
2018-01-01 01:45:00    3.0
2018-01-01 02:00:00    3.0
Freq: 15min, dtype: float64
```

```python
>>> s.resample('30min').fillna("pad")
2018-01-01 00:00:00    1
2018-01-01 00:30:00    1
2018-01-01 01:00:00    2
2018-01-01 01:30:00    2
2018-01-01 02:00:00    3
Freq: 30min, dtype: int64
```

```python
>>> s.resample('30min').fillna("nearest")
2018-01-01 00:00:00    1
2018-01-01 00:30:00    2
2018-01-01 01:00:00    2
2018-01-01 01:30:00    3
2018-01-01 02:00:00    3
Freq: 30min, dtype: int64
```

Missing values present before the upsampling are not affected.

```python
>>> sm = pd.Series([1, None, 3],
...                index=pd.date_range('20180101', periods=3, freq='h'))
>>> sm
2018-01-01 00:00:00    1.0
2018-01-01 01:00:00    NaN
2018-01-01 02:00:00    3.0
Freq: h, dtype: float64
```

```python
>>> sm.resample('30min').fillna('backfill')
2018-01-01 00:00:00    1.0
2018-01-01 00:30:00    NaN
2018-01-01 01:00:00    NaN
2018-01-01 01:30:00    3.0
2018-01-01 02:00:00    3.0
Freq: 30min, dtype: float64
```

```python
>>> sm.resample('30min').fillna('pad')
2018-01-01 00:00:00    1.0
2018-01-01 00:30:00    1.0
2018-01-01 01:00:00    NaN
2018-01-01 01:30:00    NaN
2018-01-01 02:00:00    3.0
Freq: 30min, dtype: float64
```

```python
>>> sm.resample('30min').fillna('nearest')
2018-01-01 00:00:00    1.0
2018-01-01 00:30:00    NaN
2018-01-01 01:00:00    NaN
2018-01-01 01:30:00    3.0
2018-01-01 02:00:00    3.0
Freq: 30min, dtype: float64
```

DataFrame resampling is done column-wise. All the same options are available.

```python
>>> df = pd.DataFrame({'a': [2, np.nan, 6], 'b': [1, 3, 5]},
...                   index=pd.date_range('20180101', periods=3,
...                                       freq='h'))
>>> df
                       a  b
2018-01-01 00:00:00  2.0  1
2018-01-01 01:00:00  NaN  3
2018-01-01 02:00:00  6.0  5
```

```python
>>> df.resample('30min').fillna("bfill")
                       a  b
2018-01-01 00:00:00  2.0  1
2018-01-01 00:30:00  NaN  3
2018-01-01 01:00:00  NaN  3
2018-01-01 01:30:00  6.0  5
2018-01-01 02:00:00  6.0  5
```
