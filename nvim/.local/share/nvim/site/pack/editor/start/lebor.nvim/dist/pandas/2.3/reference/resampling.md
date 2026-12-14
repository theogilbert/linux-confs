[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » Resampling

# Resampling

`pandas.api.typing.Resampler` instances are returned by resample calls: [`pandas.DataFrame.resample()`](api/pandas.DataFrame.resample.md#pandas.DataFrame.resample), [`pandas.Series.resample()`](api/pandas.Series.resample.md#pandas.Series.resample).

## Indexing, iteration

| [`Resampler.__iter__`](api/pandas.core.resample.Resampler.__iter__.md#pandas.core.resample.Resampler.__iter__)() | Groupby iterator. |
| --- | --- |
| [`Resampler.groups`](api/pandas.core.resample.Resampler.groups.md#pandas.core.resample.Resampler.groups) | Dict {group name -> group labels}. |
| [`Resampler.indices`](api/pandas.core.resample.Resampler.indices.md#pandas.core.resample.Resampler.indices) | Dict {group name -> group indices}. |
| [`Resampler.get_group`](api/pandas.core.resample.Resampler.get_group.md#pandas.core.resample.Resampler.get_group)(name\[, obj\]) | Construct DataFrame from group with provided name. |

## Function application

| [`Resampler.apply`](api/pandas.core.resample.Resampler.apply.md#pandas.core.resample.Resampler.apply)(\[func\]) | Aggregate using one or more operations over the specified axis. |
| --- | --- |
| [`Resampler.aggregate`](api/pandas.core.resample.Resampler.aggregate.md#pandas.core.resample.Resampler.aggregate)(\[func\]) | Aggregate using one or more operations over the specified axis. |
| [`Resampler.transform`](api/pandas.core.resample.Resampler.transform.md#pandas.core.resample.Resampler.transform)(arg, \*args, \*\*kwargs) | Call function producing a like-indexed Series on each group. |
| [`Resampler.pipe`](api/pandas.core.resample.Resampler.pipe.md#pandas.core.resample.Resampler.pipe)(func, \*args, \*\*kwargs) | Apply a `func` with arguments to this Resampler object and return its result. |

## Upsampling

| [`Resampler.ffill`](api/pandas.core.resample.Resampler.ffill.md#pandas.core.resample.Resampler.ffill)(\[limit\]) | Forward fill the values. |
| --- | --- |
| [`Resampler.bfill`](api/pandas.core.resample.Resampler.bfill.md#pandas.core.resample.Resampler.bfill)(\[limit\]) | Backward fill the new missing values in the resampled data. |
| [`Resampler.nearest`](api/pandas.core.resample.Resampler.nearest.md#pandas.core.resample.Resampler.nearest)(\[limit\]) | Resample by using the nearest value. |
| [`Resampler.fillna`](api/pandas.core.resample.Resampler.fillna.md#pandas.core.resample.Resampler.fillna)(method\[, limit\]) | Fill missing values introduced by upsampling. |
| [`Resampler.asfreq`](api/pandas.core.resample.Resampler.asfreq.md#pandas.core.resample.Resampler.asfreq)(\[fill_value\]) | Return the values at the new freq, essentially a reindex. |
| [`Resampler.interpolate`](api/pandas.core.resample.Resampler.interpolate.md#pandas.core.resample.Resampler.interpolate)(\[method, axis, limit, ...\]) | Interpolate values between target timestamps according to different methods. |

## Computations / descriptive stats

| [`Resampler.count`](api/pandas.core.resample.Resampler.count.md#pandas.core.resample.Resampler.count)() | Compute count of group, excluding missing values. |
| --- | --- |
| [`Resampler.nunique`](api/pandas.core.resample.Resampler.nunique.md#pandas.core.resample.Resampler.nunique)(\*args, \*\*kwargs) | Return number of unique elements in the group. |
| [`Resampler.first`](api/pandas.core.resample.Resampler.first.md#pandas.core.resample.Resampler.first)(\[numeric_only, min_count, ...\]) | Compute the first entry of each column within each group. |
| [`Resampler.last`](api/pandas.core.resample.Resampler.last.md#pandas.core.resample.Resampler.last)(\[numeric_only, min_count, skipna\]) | Compute the last entry of each column within each group. |
| [`Resampler.max`](api/pandas.core.resample.Resampler.max.md#pandas.core.resample.Resampler.max)(\[numeric_only, min_count\]) | Compute max value of group. |
| [`Resampler.mean`](api/pandas.core.resample.Resampler.mean.md#pandas.core.resample.Resampler.mean)(\[numeric_only\]) | Compute mean of groups, excluding missing values. |
| [`Resampler.median`](api/pandas.core.resample.Resampler.median.md#pandas.core.resample.Resampler.median)(\[numeric_only\]) | Compute median of groups, excluding missing values. |
| [`Resampler.min`](api/pandas.core.resample.Resampler.min.md#pandas.core.resample.Resampler.min)(\[numeric_only, min_count\]) | Compute min value of group. |
| [`Resampler.ohlc`](api/pandas.core.resample.Resampler.ohlc.md#pandas.core.resample.Resampler.ohlc)(\*args, \*\*kwargs) | Compute open, high, low and close values of a group, excluding missing values. |
| [`Resampler.prod`](api/pandas.core.resample.Resampler.prod.md#pandas.core.resample.Resampler.prod)(\[numeric_only, min_count\]) | Compute prod of group values. |
| [`Resampler.size`](api/pandas.core.resample.Resampler.size.md#pandas.core.resample.Resampler.size)() | Compute group sizes. |
| [`Resampler.sem`](api/pandas.core.resample.Resampler.sem.md#pandas.core.resample.Resampler.sem)(\[ddof, numeric_only\]) | Compute standard error of the mean of groups, excluding missing values. |
| [`Resampler.std`](api/pandas.core.resample.Resampler.std.md#pandas.core.resample.Resampler.std)(\[ddof, numeric_only\]) | Compute standard deviation of groups, excluding missing values. |
| [`Resampler.sum`](api/pandas.core.resample.Resampler.sum.md#pandas.core.resample.Resampler.sum)(\[numeric_only, min_count\]) | Compute sum of group values. |
| [`Resampler.var`](api/pandas.core.resample.Resampler.var.md#pandas.core.resample.Resampler.var)(\[ddof, numeric_only\]) | Compute variance of groups, excluding missing values. |
| [`Resampler.quantile`](api/pandas.core.resample.Resampler.quantile.md#pandas.core.resample.Resampler.quantile)(\[q\]) | Return value at the given quantile. |
