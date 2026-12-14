[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » GroupBy

# GroupBy

`pandas.api.typing.DataFrameGroupBy` and `pandas.api.typing.SeriesGroupBy` instances are returned by groupby calls [`pandas.DataFrame.groupby()`](api/pandas.DataFrame.groupby.md#pandas.DataFrame.groupby) and [`pandas.Series.groupby()`](api/pandas.Series.groupby.md#pandas.Series.groupby) respectively.

## Indexing, iteration

| [`DataFrameGroupBy.__iter__`](api/pandas.core.groupby.DataFrameGroupBy.__iter__.md#pandas.core.groupby.DataFrameGroupBy.__iter__)() | Groupby iterator. |
| --- | --- |
| [`SeriesGroupBy.__iter__`](api/pandas.core.groupby.SeriesGroupBy.__iter__.md#pandas.core.groupby.SeriesGroupBy.__iter__)() | Groupby iterator. |
| [`DataFrameGroupBy.groups`](api/pandas.core.groupby.DataFrameGroupBy.groups.md#pandas.core.groupby.DataFrameGroupBy.groups) | Dict {group name -> group labels}. |
| [`SeriesGroupBy.groups`](api/pandas.core.groupby.SeriesGroupBy.groups.md#pandas.core.groupby.SeriesGroupBy.groups) | Dict {group name -> group labels}. |
| [`DataFrameGroupBy.indices`](api/pandas.core.groupby.DataFrameGroupBy.indices.md#pandas.core.groupby.DataFrameGroupBy.indices) | Dict {group name -> group indices}. |
| [`SeriesGroupBy.indices`](api/pandas.core.groupby.SeriesGroupBy.indices.md#pandas.core.groupby.SeriesGroupBy.indices) | Dict {group name -> group indices}. |
| [`DataFrameGroupBy.get_group`](api/pandas.core.groupby.DataFrameGroupBy.get_group.md#pandas.core.groupby.DataFrameGroupBy.get_group)(name\[, obj\]) | Construct DataFrame from group with provided name. |
| [`SeriesGroupBy.get_group`](api/pandas.core.groupby.SeriesGroupBy.get_group.md#pandas.core.groupby.SeriesGroupBy.get_group)(name\[, obj\]) | Construct DataFrame from group with provided name. |

| [`Grouper`](api/pandas.Grouper.md#pandas.Grouper)(\*args, \*\*kwargs) | A Grouper allows the user to specify a groupby instruction for an object. |
| --- | --- |

## Function application helper

| [`NamedAgg`](api/pandas.NamedAgg.md#pandas.NamedAgg)(column, aggfunc) | Helper for column specific aggregation with control over output column names. |
| --- | --- |

## Function application

| [`SeriesGroupBy.apply`](api/pandas.core.groupby.SeriesGroupBy.apply.md#pandas.core.groupby.SeriesGroupBy.apply)(func, \*args, \*\*kwargs) | Apply function `func` group-wise and combine the results together. |
| --- | --- |
| [`DataFrameGroupBy.apply`](api/pandas.core.groupby.DataFrameGroupBy.apply.md#pandas.core.groupby.DataFrameGroupBy.apply)(func, \*args\[, ...\]) | Apply function `func` group-wise and combine the results together. |
| [`SeriesGroupBy.agg`](api/pandas.core.groupby.SeriesGroupBy.agg.md#pandas.core.groupby.SeriesGroupBy.agg)(\[func, engine, engine_kwargs\]) | Aggregate using one or more operations over the specified axis. |
| [`DataFrameGroupBy.agg`](api/pandas.core.groupby.DataFrameGroupBy.agg.md#pandas.core.groupby.DataFrameGroupBy.agg)(\[func, engine, ...\]) | Aggregate using one or more operations over the specified axis. |
| [`SeriesGroupBy.aggregate`](api/pandas.core.groupby.SeriesGroupBy.aggregate.md#pandas.core.groupby.SeriesGroupBy.aggregate)(\[func, engine, ...\]) | Aggregate using one or more operations over the specified axis. |
| [`DataFrameGroupBy.aggregate`](api/pandas.core.groupby.DataFrameGroupBy.aggregate.md#pandas.core.groupby.DataFrameGroupBy.aggregate)(\[func, engine, ...\]) | Aggregate using one or more operations over the specified axis. |
| [`SeriesGroupBy.transform`](api/pandas.core.groupby.SeriesGroupBy.transform.md#pandas.core.groupby.SeriesGroupBy.transform)(func, \*args\[, ...\]) | Call function producing a same-indexed Series on each group. |
| [`DataFrameGroupBy.transform`](api/pandas.core.groupby.DataFrameGroupBy.transform.md#pandas.core.groupby.DataFrameGroupBy.transform)(func, \*args\[, ...\]) | Call function producing a same-indexed DataFrame on each group. |
| [`SeriesGroupBy.pipe`](api/pandas.core.groupby.SeriesGroupBy.pipe.md#pandas.core.groupby.SeriesGroupBy.pipe)(func, \*args, \*\*kwargs) | Apply a `func` with arguments to this GroupBy object and return its result. |
| [`DataFrameGroupBy.pipe`](api/pandas.core.groupby.DataFrameGroupBy.pipe.md#pandas.core.groupby.DataFrameGroupBy.pipe)(func, \*args, \*\*kwargs) | Apply a `func` with arguments to this GroupBy object and return its result. |
| [`DataFrameGroupBy.filter`](api/pandas.core.groupby.DataFrameGroupBy.filter.md#pandas.core.groupby.DataFrameGroupBy.filter)(func\[, dropna\]) | Filter elements from groups that don't satisfy a criterion. |
| [`SeriesGroupBy.filter`](api/pandas.core.groupby.SeriesGroupBy.filter.md#pandas.core.groupby.SeriesGroupBy.filter)(func\[, dropna\]) | Filter elements from groups that don't satisfy a criterion. |

## `DataFrameGroupBy` computations / descriptive stats

| [`DataFrameGroupBy.all`](api/pandas.core.groupby.DataFrameGroupBy.all.md#pandas.core.groupby.DataFrameGroupBy.all)(\[skipna\]) | Return True if all values in the group are truthful, else False. |
| --- | --- |
| [`DataFrameGroupBy.any`](api/pandas.core.groupby.DataFrameGroupBy.any.md#pandas.core.groupby.DataFrameGroupBy.any)(\[skipna\]) | Return True if any value in the group is truthful, else False. |
| [`DataFrameGroupBy.bfill`](api/pandas.core.groupby.DataFrameGroupBy.bfill.md#pandas.core.groupby.DataFrameGroupBy.bfill)(\[limit\]) | Backward fill the values. |
| [`DataFrameGroupBy.corr`](api/pandas.core.groupby.DataFrameGroupBy.corr.md#pandas.core.groupby.DataFrameGroupBy.corr)(\[method, min_periods, ...\]) | Compute pairwise correlation of columns, excluding NA/null values. |
| [`DataFrameGroupBy.corrwith`](api/pandas.core.groupby.DataFrameGroupBy.corrwith.md#pandas.core.groupby.DataFrameGroupBy.corrwith)(other\[, axis, ...\]) | Compute pairwise correlation. |
| [`DataFrameGroupBy.count`](api/pandas.core.groupby.DataFrameGroupBy.count.md#pandas.core.groupby.DataFrameGroupBy.count)() | Compute count of group, excluding missing values. |
| [`DataFrameGroupBy.cov`](api/pandas.core.groupby.DataFrameGroupBy.cov.md#pandas.core.groupby.DataFrameGroupBy.cov)(\[min_periods, ddof, ...\]) | Compute pairwise covariance of columns, excluding NA/null values. |
| [`DataFrameGroupBy.cumcount`](api/pandas.core.groupby.DataFrameGroupBy.cumcount.md#pandas.core.groupby.DataFrameGroupBy.cumcount)(\[ascending\]) | Number each item in each group from 0 to the length of that group - 1. |
| [`DataFrameGroupBy.cummax`](api/pandas.core.groupby.DataFrameGroupBy.cummax.md#pandas.core.groupby.DataFrameGroupBy.cummax)(\[axis, numeric_only\]) | Cumulative max for each group. |
| [`DataFrameGroupBy.cummin`](api/pandas.core.groupby.DataFrameGroupBy.cummin.md#pandas.core.groupby.DataFrameGroupBy.cummin)(\[axis, numeric_only\]) | Cumulative min for each group. |
| [`DataFrameGroupBy.cumprod`](api/pandas.core.groupby.DataFrameGroupBy.cumprod.md#pandas.core.groupby.DataFrameGroupBy.cumprod)(\[axis\]) | Cumulative product for each group. |
| [`DataFrameGroupBy.cumsum`](api/pandas.core.groupby.DataFrameGroupBy.cumsum.md#pandas.core.groupby.DataFrameGroupBy.cumsum)(\[axis\]) | Cumulative sum for each group. |
| [`DataFrameGroupBy.describe`](api/pandas.core.groupby.DataFrameGroupBy.describe.md#pandas.core.groupby.DataFrameGroupBy.describe)(\[percentiles, ...\]) | Generate descriptive statistics. |
| [`DataFrameGroupBy.diff`](api/pandas.core.groupby.DataFrameGroupBy.diff.md#pandas.core.groupby.DataFrameGroupBy.diff)(\[periods, axis\]) | First discrete difference of element. |
| [`DataFrameGroupBy.ffill`](api/pandas.core.groupby.DataFrameGroupBy.ffill.md#pandas.core.groupby.DataFrameGroupBy.ffill)(\[limit\]) | Forward fill the values. |
| [`DataFrameGroupBy.fillna`](api/pandas.core.groupby.DataFrameGroupBy.fillna.md#pandas.core.groupby.DataFrameGroupBy.fillna)(\[value, method, ...\]) | (DEPRECATED) Fill NA/NaN values using the specified method within groups. |
| [`DataFrameGroupBy.first`](api/pandas.core.groupby.DataFrameGroupBy.first.md#pandas.core.groupby.DataFrameGroupBy.first)(\[numeric_only, ...\]) | Compute the first entry of each column within each group. |
| [`DataFrameGroupBy.head`](api/pandas.core.groupby.DataFrameGroupBy.head.md#pandas.core.groupby.DataFrameGroupBy.head)(\[n\]) | Return first n rows of each group. |
| [`DataFrameGroupBy.idxmax`](api/pandas.core.groupby.DataFrameGroupBy.idxmax.md#pandas.core.groupby.DataFrameGroupBy.idxmax)(\[axis, skipna, ...\]) | Return index of first occurrence of maximum over requested axis. |
| [`DataFrameGroupBy.idxmin`](api/pandas.core.groupby.DataFrameGroupBy.idxmin.md#pandas.core.groupby.DataFrameGroupBy.idxmin)(\[axis, skipna, ...\]) | Return index of first occurrence of minimum over requested axis. |
| [`DataFrameGroupBy.last`](api/pandas.core.groupby.DataFrameGroupBy.last.md#pandas.core.groupby.DataFrameGroupBy.last)(\[numeric_only, ...\]) | Compute the last entry of each column within each group. |
| [`DataFrameGroupBy.max`](api/pandas.core.groupby.DataFrameGroupBy.max.md#pandas.core.groupby.DataFrameGroupBy.max)(\[numeric_only, ...\]) | Compute max of group values. |
| [`DataFrameGroupBy.mean`](api/pandas.core.groupby.DataFrameGroupBy.mean.md#pandas.core.groupby.DataFrameGroupBy.mean)(\[numeric_only, ...\]) | Compute mean of groups, excluding missing values. |
| [`DataFrameGroupBy.median`](api/pandas.core.groupby.DataFrameGroupBy.median.md#pandas.core.groupby.DataFrameGroupBy.median)(\[numeric_only\]) | Compute median of groups, excluding missing values. |
| [`DataFrameGroupBy.min`](api/pandas.core.groupby.DataFrameGroupBy.min.md#pandas.core.groupby.DataFrameGroupBy.min)(\[numeric_only, ...\]) | Compute min of group values. |
| [`DataFrameGroupBy.ngroup`](api/pandas.core.groupby.DataFrameGroupBy.ngroup.md#pandas.core.groupby.DataFrameGroupBy.ngroup)(\[ascending\]) | Number each group from 0 to the number of groups - 1. |
| [`DataFrameGroupBy.nth`](api/pandas.core.groupby.DataFrameGroupBy.nth.md#pandas.core.groupby.DataFrameGroupBy.nth) | Take the nth row from each group if n is an int, otherwise a subset of rows. |
| [`DataFrameGroupBy.nunique`](api/pandas.core.groupby.DataFrameGroupBy.nunique.md#pandas.core.groupby.DataFrameGroupBy.nunique)(\[dropna\]) | Return DataFrame with counts of unique elements in each position. |
| [`DataFrameGroupBy.ohlc`](api/pandas.core.groupby.DataFrameGroupBy.ohlc.md#pandas.core.groupby.DataFrameGroupBy.ohlc)() | Compute open, high, low and close values of a group, excluding missing values. |
| [`DataFrameGroupBy.pct_change`](api/pandas.core.groupby.DataFrameGroupBy.pct_change.md#pandas.core.groupby.DataFrameGroupBy.pct_change)(\[periods, ...\]) | Calculate pct_change of each value to previous entry in group. |
| [`DataFrameGroupBy.prod`](api/pandas.core.groupby.DataFrameGroupBy.prod.md#pandas.core.groupby.DataFrameGroupBy.prod)(\[numeric_only, min_count\]) | Compute prod of group values. |
| [`DataFrameGroupBy.quantile`](api/pandas.core.groupby.DataFrameGroupBy.quantile.md#pandas.core.groupby.DataFrameGroupBy.quantile)(\[q, ...\]) | Return group values at the given quantile, a la numpy.percentile. |
| [`DataFrameGroupBy.rank`](api/pandas.core.groupby.DataFrameGroupBy.rank.md#pandas.core.groupby.DataFrameGroupBy.rank)(\[method, ascending, ...\]) | Provide the rank of values within each group. |
| [`DataFrameGroupBy.resample`](api/pandas.core.groupby.DataFrameGroupBy.resample.md#pandas.core.groupby.DataFrameGroupBy.resample)(rule, \*args\[, ...\]) | Provide resampling when using a TimeGrouper. |
| [`DataFrameGroupBy.rolling`](api/pandas.core.groupby.DataFrameGroupBy.rolling.md#pandas.core.groupby.DataFrameGroupBy.rolling)(\*args, \*\*kwargs) | Return a rolling grouper, providing rolling functionality per group. |
| [`DataFrameGroupBy.sample`](api/pandas.core.groupby.DataFrameGroupBy.sample.md#pandas.core.groupby.DataFrameGroupBy.sample)(\[n, frac, replace, ...\]) | Return a random sample of items from each group. |
| [`DataFrameGroupBy.sem`](api/pandas.core.groupby.DataFrameGroupBy.sem.md#pandas.core.groupby.DataFrameGroupBy.sem)(\[ddof, numeric_only\]) | Compute standard error of the mean of groups, excluding missing values. |
| [`DataFrameGroupBy.shift`](api/pandas.core.groupby.DataFrameGroupBy.shift.md#pandas.core.groupby.DataFrameGroupBy.shift)(\[periods, freq, ...\]) | Shift each group by periods observations. |
| [`DataFrameGroupBy.size`](api/pandas.core.groupby.DataFrameGroupBy.size.md#pandas.core.groupby.DataFrameGroupBy.size)() | Compute group sizes. |
| [`DataFrameGroupBy.skew`](api/pandas.core.groupby.DataFrameGroupBy.skew.md#pandas.core.groupby.DataFrameGroupBy.skew)(\[axis, skipna, ...\]) | Return unbiased skew within groups. |
| [`DataFrameGroupBy.std`](api/pandas.core.groupby.DataFrameGroupBy.std.md#pandas.core.groupby.DataFrameGroupBy.std)(\[ddof, engine, ...\]) | Compute standard deviation of groups, excluding missing values. |
| [`DataFrameGroupBy.sum`](api/pandas.core.groupby.DataFrameGroupBy.sum.md#pandas.core.groupby.DataFrameGroupBy.sum)(\[numeric_only, ...\]) | Compute sum of group values. |
| [`DataFrameGroupBy.var`](api/pandas.core.groupby.DataFrameGroupBy.var.md#pandas.core.groupby.DataFrameGroupBy.var)(\[ddof, engine, ...\]) | Compute variance of groups, excluding missing values. |
| [`DataFrameGroupBy.tail`](api/pandas.core.groupby.DataFrameGroupBy.tail.md#pandas.core.groupby.DataFrameGroupBy.tail)(\[n\]) | Return last n rows of each group. |
| [`DataFrameGroupBy.take`](api/pandas.core.groupby.DataFrameGroupBy.take.md#pandas.core.groupby.DataFrameGroupBy.take)(indices\[, axis\]) | Return the elements in the given *positional* indices in each group. |
| [`DataFrameGroupBy.value_counts`](api/pandas.core.groupby.DataFrameGroupBy.value_counts.md#pandas.core.groupby.DataFrameGroupBy.value_counts)(\[subset, ...\]) | Return a Series or DataFrame containing counts of unique rows. |

## `SeriesGroupBy` computations / descriptive stats

| [`SeriesGroupBy.all`](api/pandas.core.groupby.SeriesGroupBy.all.md#pandas.core.groupby.SeriesGroupBy.all)(\[skipna\]) | Return True if all values in the group are truthful, else False. |
| --- | --- |
| [`SeriesGroupBy.any`](api/pandas.core.groupby.SeriesGroupBy.any.md#pandas.core.groupby.SeriesGroupBy.any)(\[skipna\]) | Return True if any value in the group is truthful, else False. |
| [`SeriesGroupBy.bfill`](api/pandas.core.groupby.SeriesGroupBy.bfill.md#pandas.core.groupby.SeriesGroupBy.bfill)(\[limit\]) | Backward fill the values. |
| [`SeriesGroupBy.corr`](api/pandas.core.groupby.SeriesGroupBy.corr.md#pandas.core.groupby.SeriesGroupBy.corr)(other\[, method, min_periods\]) | Compute correlation with *other* Series, excluding missing values. |
| [`SeriesGroupBy.count`](api/pandas.core.groupby.SeriesGroupBy.count.md#pandas.core.groupby.SeriesGroupBy.count)() | Compute count of group, excluding missing values. |
| [`SeriesGroupBy.cov`](api/pandas.core.groupby.SeriesGroupBy.cov.md#pandas.core.groupby.SeriesGroupBy.cov)(other\[, min_periods, ddof\]) | Compute covariance with Series, excluding missing values. |
| [`SeriesGroupBy.cumcount`](api/pandas.core.groupby.SeriesGroupBy.cumcount.md#pandas.core.groupby.SeriesGroupBy.cumcount)(\[ascending\]) | Number each item in each group from 0 to the length of that group - 1. |
| [`SeriesGroupBy.cummax`](api/pandas.core.groupby.SeriesGroupBy.cummax.md#pandas.core.groupby.SeriesGroupBy.cummax)(\[axis, numeric_only\]) | Cumulative max for each group. |
| [`SeriesGroupBy.cummin`](api/pandas.core.groupby.SeriesGroupBy.cummin.md#pandas.core.groupby.SeriesGroupBy.cummin)(\[axis, numeric_only\]) | Cumulative min for each group. |
| [`SeriesGroupBy.cumprod`](api/pandas.core.groupby.SeriesGroupBy.cumprod.md#pandas.core.groupby.SeriesGroupBy.cumprod)(\[axis\]) | Cumulative product for each group. |
| [`SeriesGroupBy.cumsum`](api/pandas.core.groupby.SeriesGroupBy.cumsum.md#pandas.core.groupby.SeriesGroupBy.cumsum)(\[axis\]) | Cumulative sum for each group. |
| [`SeriesGroupBy.describe`](api/pandas.core.groupby.SeriesGroupBy.describe.md#pandas.core.groupby.SeriesGroupBy.describe)(\[percentiles, ...\]) | Generate descriptive statistics. |
| [`SeriesGroupBy.diff`](api/pandas.core.groupby.SeriesGroupBy.diff.md#pandas.core.groupby.SeriesGroupBy.diff)(\[periods, axis\]) | First discrete difference of element. |
| [`SeriesGroupBy.ffill`](api/pandas.core.groupby.SeriesGroupBy.ffill.md#pandas.core.groupby.SeriesGroupBy.ffill)(\[limit\]) | Forward fill the values. |
| [`SeriesGroupBy.fillna`](api/pandas.core.groupby.SeriesGroupBy.fillna.md#pandas.core.groupby.SeriesGroupBy.fillna)(\[value, method, axis, ...\]) | (DEPRECATED) Fill NA/NaN values using the specified method within groups. |
| [`SeriesGroupBy.first`](api/pandas.core.groupby.SeriesGroupBy.first.md#pandas.core.groupby.SeriesGroupBy.first)(\[numeric_only, ...\]) | Compute the first entry of each column within each group. |
| [`SeriesGroupBy.head`](api/pandas.core.groupby.SeriesGroupBy.head.md#pandas.core.groupby.SeriesGroupBy.head)(\[n\]) | Return first n rows of each group. |
| [`SeriesGroupBy.last`](api/pandas.core.groupby.SeriesGroupBy.last.md#pandas.core.groupby.SeriesGroupBy.last)(\[numeric_only, ...\]) | Compute the last entry of each column within each group. |
| [`SeriesGroupBy.idxmax`](api/pandas.core.groupby.SeriesGroupBy.idxmax.md#pandas.core.groupby.SeriesGroupBy.idxmax)(\[axis, skipna\]) | Return the row label of the maximum value. |
| [`SeriesGroupBy.idxmin`](api/pandas.core.groupby.SeriesGroupBy.idxmin.md#pandas.core.groupby.SeriesGroupBy.idxmin)(\[axis, skipna\]) | Return the row label of the minimum value. |
| [`SeriesGroupBy.is_monotonic_increasing`](api/pandas.core.groupby.SeriesGroupBy.is_monotonic_increasing.md#pandas.core.groupby.SeriesGroupBy.is_monotonic_increasing) | Return whether each group's values are monotonically increasing. |
| [`SeriesGroupBy.is_monotonic_decreasing`](api/pandas.core.groupby.SeriesGroupBy.is_monotonic_decreasing.md#pandas.core.groupby.SeriesGroupBy.is_monotonic_decreasing) | Return whether each group's values are monotonically decreasing. |
| [`SeriesGroupBy.max`](api/pandas.core.groupby.SeriesGroupBy.max.md#pandas.core.groupby.SeriesGroupBy.max)(\[numeric_only, min_count, ...\]) | Compute max of group values. |
| [`SeriesGroupBy.mean`](api/pandas.core.groupby.SeriesGroupBy.mean.md#pandas.core.groupby.SeriesGroupBy.mean)(\[numeric_only, engine, ...\]) | Compute mean of groups, excluding missing values. |
| [`SeriesGroupBy.median`](api/pandas.core.groupby.SeriesGroupBy.median.md#pandas.core.groupby.SeriesGroupBy.median)(\[numeric_only\]) | Compute median of groups, excluding missing values. |
| [`SeriesGroupBy.min`](api/pandas.core.groupby.SeriesGroupBy.min.md#pandas.core.groupby.SeriesGroupBy.min)(\[numeric_only, min_count, ...\]) | Compute min of group values. |
| [`SeriesGroupBy.ngroup`](api/pandas.core.groupby.SeriesGroupBy.ngroup.md#pandas.core.groupby.SeriesGroupBy.ngroup)(\[ascending\]) | Number each group from 0 to the number of groups - 1. |
| [`SeriesGroupBy.nlargest`](api/pandas.core.groupby.SeriesGroupBy.nlargest.md#pandas.core.groupby.SeriesGroupBy.nlargest)(\[n, keep\]) | Return the largest *n* elements. |
| [`SeriesGroupBy.nsmallest`](api/pandas.core.groupby.SeriesGroupBy.nsmallest.md#pandas.core.groupby.SeriesGroupBy.nsmallest)(\[n, keep\]) | Return the smallest *n* elements. |
| [`SeriesGroupBy.nth`](api/pandas.core.groupby.SeriesGroupBy.nth.md#pandas.core.groupby.SeriesGroupBy.nth) | Take the nth row from each group if n is an int, otherwise a subset of rows. |
| [`SeriesGroupBy.nunique`](api/pandas.core.groupby.SeriesGroupBy.nunique.md#pandas.core.groupby.SeriesGroupBy.nunique)(\[dropna\]) | Return number of unique elements in the group. |
| [`SeriesGroupBy.unique`](api/pandas.core.groupby.SeriesGroupBy.unique.md#pandas.core.groupby.SeriesGroupBy.unique)() | Return unique values for each group. |
| [`SeriesGroupBy.ohlc`](api/pandas.core.groupby.SeriesGroupBy.ohlc.md#pandas.core.groupby.SeriesGroupBy.ohlc)() | Compute open, high, low and close values of a group, excluding missing values. |
| [`SeriesGroupBy.pct_change`](api/pandas.core.groupby.SeriesGroupBy.pct_change.md#pandas.core.groupby.SeriesGroupBy.pct_change)(\[periods, ...\]) | Calculate pct_change of each value to previous entry in group. |
| [`SeriesGroupBy.prod`](api/pandas.core.groupby.SeriesGroupBy.prod.md#pandas.core.groupby.SeriesGroupBy.prod)(\[numeric_only, min_count\]) | Compute prod of group values. |
| [`SeriesGroupBy.quantile`](api/pandas.core.groupby.SeriesGroupBy.quantile.md#pandas.core.groupby.SeriesGroupBy.quantile)(\[q, interpolation, ...\]) | Return group values at the given quantile, a la numpy.percentile. |
| [`SeriesGroupBy.rank`](api/pandas.core.groupby.SeriesGroupBy.rank.md#pandas.core.groupby.SeriesGroupBy.rank)(\[method, ascending, ...\]) | Provide the rank of values within each group. |
| [`SeriesGroupBy.resample`](api/pandas.core.groupby.SeriesGroupBy.resample.md#pandas.core.groupby.SeriesGroupBy.resample)(rule, \*args\[, ...\]) | Provide resampling when using a TimeGrouper. |
| [`SeriesGroupBy.rolling`](api/pandas.core.groupby.SeriesGroupBy.rolling.md#pandas.core.groupby.SeriesGroupBy.rolling)(\*args, \*\*kwargs) | Return a rolling grouper, providing rolling functionality per group. |
| [`SeriesGroupBy.sample`](api/pandas.core.groupby.SeriesGroupBy.sample.md#pandas.core.groupby.SeriesGroupBy.sample)(\[n, frac, replace, ...\]) | Return a random sample of items from each group. |
| [`SeriesGroupBy.sem`](api/pandas.core.groupby.SeriesGroupBy.sem.md#pandas.core.groupby.SeriesGroupBy.sem)(\[ddof, numeric_only\]) | Compute standard error of the mean of groups, excluding missing values. |
| [`SeriesGroupBy.shift`](api/pandas.core.groupby.SeriesGroupBy.shift.md#pandas.core.groupby.SeriesGroupBy.shift)(\[periods, freq, axis, ...\]) | Shift each group by periods observations. |
| [`SeriesGroupBy.size`](api/pandas.core.groupby.SeriesGroupBy.size.md#pandas.core.groupby.SeriesGroupBy.size)() | Compute group sizes. |
| [`SeriesGroupBy.skew`](api/pandas.core.groupby.SeriesGroupBy.skew.md#pandas.core.groupby.SeriesGroupBy.skew)(\[axis, skipna, numeric_only\]) | Return unbiased skew within groups. |
| [`SeriesGroupBy.std`](api/pandas.core.groupby.SeriesGroupBy.std.md#pandas.core.groupby.SeriesGroupBy.std)(\[ddof, engine, ...\]) | Compute standard deviation of groups, excluding missing values. |
| [`SeriesGroupBy.sum`](api/pandas.core.groupby.SeriesGroupBy.sum.md#pandas.core.groupby.SeriesGroupBy.sum)(\[numeric_only, min_count, ...\]) | Compute sum of group values. |
| [`SeriesGroupBy.var`](api/pandas.core.groupby.SeriesGroupBy.var.md#pandas.core.groupby.SeriesGroupBy.var)(\[ddof, engine, ...\]) | Compute variance of groups, excluding missing values. |
| [`SeriesGroupBy.tail`](api/pandas.core.groupby.SeriesGroupBy.tail.md#pandas.core.groupby.SeriesGroupBy.tail)(\[n\]) | Return last n rows of each group. |
| [`SeriesGroupBy.take`](api/pandas.core.groupby.SeriesGroupBy.take.md#pandas.core.groupby.SeriesGroupBy.take)(indices\[, axis\]) | Return the elements in the given *positional* indices in each group. |
| [`SeriesGroupBy.value_counts`](api/pandas.core.groupby.SeriesGroupBy.value_counts.md#pandas.core.groupby.SeriesGroupBy.value_counts)(\[normalize, ...\]) |  |

## Plotting and visualization

| [`DataFrameGroupBy.boxplot`](api/pandas.core.groupby.DataFrameGroupBy.boxplot.md#pandas.core.groupby.DataFrameGroupBy.boxplot)(\[subplots, column, ...\]) | Make box plots from DataFrameGroupBy data. |
| --- | --- |
| [`DataFrameGroupBy.hist`](api/pandas.core.groupby.DataFrameGroupBy.hist.md#pandas.core.groupby.DataFrameGroupBy.hist)(\[column, by, grid, ...\]) | Make a histogram of the DataFrame's columns. |
| [`SeriesGroupBy.hist`](api/pandas.core.groupby.SeriesGroupBy.hist.md#pandas.core.groupby.SeriesGroupBy.hist)(\[by, ax, grid, ...\]) | Draw histogram of the input series using matplotlib. |
| [`DataFrameGroupBy.plot`](api/pandas.core.groupby.DataFrameGroupBy.plot.md#pandas.core.groupby.DataFrameGroupBy.plot) | Make plots of Series or DataFrame. |
| [`SeriesGroupBy.plot`](api/pandas.core.groupby.SeriesGroupBy.plot.md#pandas.core.groupby.SeriesGroupBy.plot) | Make plots of Series or DataFrame. |
