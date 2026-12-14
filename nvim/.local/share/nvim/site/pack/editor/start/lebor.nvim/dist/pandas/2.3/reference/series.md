[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » Series

# Series

## Constructor

| [`Series`](api/pandas.Series.md#pandas.Series)(\[data, index, dtype, name, copy, ...\]) | One-dimensional ndarray with axis labels (including time series). |
| --- | --- |

## Attributes

**Axes**

| [`Series.index`](api/pandas.Series.index.md#pandas.Series.index) | The index (axis labels) of the Series. |
| --- | --- |
| [`Series.array`](api/pandas.Series.array.md#pandas.Series.array) | The ExtensionArray of the data backing this Series or Index. |
| [`Series.values`](api/pandas.Series.values.md#pandas.Series.values) | Return Series as ndarray or ndarray-like depending on the dtype. |
| [`Series.dtype`](api/pandas.Series.dtype.md#pandas.Series.dtype) | Return the dtype object of the underlying data. |
| [`Series.shape`](api/pandas.Series.shape.md#pandas.Series.shape) | Return a tuple of the shape of the underlying data. |
| [`Series.nbytes`](api/pandas.Series.nbytes.md#pandas.Series.nbytes) | Return the number of bytes in the underlying data. |
| [`Series.ndim`](api/pandas.Series.ndim.md#pandas.Series.ndim) | Number of dimensions of the underlying data, by definition 1. |
| [`Series.size`](api/pandas.Series.size.md#pandas.Series.size) | Return the number of elements in the underlying data. |
| [`Series.T`](api/pandas.Series.T.md#pandas.Series.T) | Return the transpose, which is by definition self. |
| [`Series.memory_usage`](api/pandas.Series.memory_usage.md#pandas.Series.memory_usage)(\[index, deep\]) | Return the memory usage of the Series. |
| [`Series.hasnans`](api/pandas.Series.hasnans.md#pandas.Series.hasnans) | Return True if there are any NaNs. |
| [`Series.empty`](api/pandas.Series.empty.md#pandas.Series.empty) | Indicator whether Series/DataFrame is empty. |
| [`Series.dtypes`](api/pandas.Series.dtypes.md#pandas.Series.dtypes) | Return the dtype object of the underlying data. |
| [`Series.name`](api/pandas.Series.name.md#pandas.Series.name) | Return the name of the Series. |
| [`Series.flags`](api/pandas.Series.flags.md#pandas.Series.flags) | Get the properties associated with this pandas object. |
| [`Series.set_flags`](api/pandas.Series.set_flags.md#pandas.Series.set_flags)(\*\[, copy, ...\]) | Return a new object with updated flags. |

## Conversion

| [`Series.astype`](api/pandas.Series.astype.md#pandas.Series.astype)(dtype\[, copy, errors\]) | Cast a pandas object to a specified dtype `dtype`. |
| --- | --- |
| [`Series.convert_dtypes`](api/pandas.Series.convert_dtypes.md#pandas.Series.convert_dtypes)(\[infer_objects, ...\]) | Convert columns to the best possible dtypes using dtypes supporting `pd.NA`. |
| [`Series.infer_objects`](api/pandas.Series.infer_objects.md#pandas.Series.infer_objects)(\[copy\]) | Attempt to infer better dtypes for object columns. |
| [`Series.copy`](api/pandas.Series.copy.md#pandas.Series.copy)(\[deep\]) | Make a copy of this object's indices and data. |
| [`Series.bool`](api/pandas.Series.bool.md#pandas.Series.bool)() | (DEPRECATED) Return the bool of a single element Series or DataFrame. |
| [`Series.to_numpy`](api/pandas.Series.to_numpy.md#pandas.Series.to_numpy)(\[dtype, copy, na_value\]) | A NumPy ndarray representing the values in this Series or Index. |
| [`Series.to_period`](api/pandas.Series.to_period.md#pandas.Series.to_period)(\[freq, copy\]) | Convert Series from DatetimeIndex to PeriodIndex. |
| [`Series.to_timestamp`](api/pandas.Series.to_timestamp.md#pandas.Series.to_timestamp)(\[freq, how, copy\]) | Cast to DatetimeIndex of Timestamps, at *beginning* of period. |
| [`Series.to_list`](api/pandas.Series.to_list.md#pandas.Series.to_list)() | Return a list of the values. |
| [`Series.__array__`](api/pandas.Series.__array__.md#pandas.Series.__array__)(\[dtype, copy\]) | Return the values as a NumPy array. |

## Indexing, iteration

| [`Series.get`](api/pandas.Series.get.md#pandas.Series.get)(key\[, default\]) | Get item from object for given key (ex​: DataFrame column). |
| --- | --- |
| [`Series.at`](api/pandas.Series.at.md#pandas.Series.at) | Access a single value for a row/column label pair. |
| [`Series.iat`](api/pandas.Series.iat.md#pandas.Series.iat) | Access a single value for a row/column pair by integer position. |
| [`Series.loc`](api/pandas.Series.loc.md#pandas.Series.loc) | Access a group of rows and columns by label(s) or a boolean array. |
| [`Series.iloc`](api/pandas.Series.iloc.md#pandas.Series.iloc) | (DEPRECATED) Purely integer-location based indexing for selection by position. |
| [`Series.__iter__`](api/pandas.Series.__iter__.md#pandas.Series.__iter__)() | Return an iterator of the values. |
| [`Series.items`](api/pandas.Series.items.md#pandas.Series.items)() | Lazily iterate over (index, value) tuples. |
| [`Series.keys`](api/pandas.Series.keys.md#pandas.Series.keys)() | Return alias for index. |
| [`Series.pop`](api/pandas.Series.pop.md#pandas.Series.pop)(item) | Return item and drops from series. |
| [`Series.item`](api/pandas.Series.item.md#pandas.Series.item)() | Return the first element of the underlying data as a Python scalar. |
| [`Series.xs`](api/pandas.Series.xs.md#pandas.Series.xs)(key\[, axis, level, drop_level\]) | Return cross-section from the Series/DataFrame. |

For more information on `.at`, `.iat`, `.loc`, and `.iloc`, see the [indexing documentation](../user_guide/indexing.md#indexing).

## Binary operator functions

| [`Series.add`](api/pandas.Series.add.md#pandas.Series.add)(other\[, level, fill_value, axis\]) | Return Addition of series and other, element-wise (binary operator *add*). |
| --- | --- |
| [`Series.sub`](api/pandas.Series.sub.md#pandas.Series.sub)(other\[, level, fill_value, axis\]) | Return Subtraction of series and other, element-wise (binary operator *sub*). |
| [`Series.mul`](api/pandas.Series.mul.md#pandas.Series.mul)(other\[, level, fill_value, axis\]) | Return Multiplication of series and other, element-wise (binary operator *mul*). |
| [`Series.div`](api/pandas.Series.div.md#pandas.Series.div)(other\[, level, fill_value, axis\]) | Return Floating division of series and other, element-wise (binary operator *truediv*). |
| [`Series.truediv`](api/pandas.Series.truediv.md#pandas.Series.truediv)(other\[, level, fill_value, axis\]) | Return Floating division of series and other, element-wise (binary operator *truediv*). |
| [`Series.floordiv`](api/pandas.Series.floordiv.md#pandas.Series.floordiv)(other\[, level, fill_value, axis\]) | Return Integer division of series and other, element-wise (binary operator *floordiv*). |
| [`Series.mod`](api/pandas.Series.mod.md#pandas.Series.mod)(other\[, level, fill_value, axis\]) | Return Modulo of series and other, element-wise (binary operator *mod*). |
| [`Series.pow`](api/pandas.Series.pow.md#pandas.Series.pow)(other\[, level, fill_value, axis\]) | Return Exponential power of series and other, element-wise (binary operator *pow*). |
| [`Series.radd`](api/pandas.Series.radd.md#pandas.Series.radd)(other\[, level, fill_value, axis\]) | Return Addition of series and other, element-wise (binary operator *radd*). |
| [`Series.rsub`](api/pandas.Series.rsub.md#pandas.Series.rsub)(other\[, level, fill_value, axis\]) | Return Subtraction of series and other, element-wise (binary operator *rsub*). |
| [`Series.rmul`](api/pandas.Series.rmul.md#pandas.Series.rmul)(other\[, level, fill_value, axis\]) | Return Multiplication of series and other, element-wise (binary operator *rmul*). |
| [`Series.rdiv`](api/pandas.Series.rdiv.md#pandas.Series.rdiv)(other\[, level, fill_value, axis\]) | Return Floating division of series and other, element-wise (binary operator *rtruediv*). |
| [`Series.rtruediv`](api/pandas.Series.rtruediv.md#pandas.Series.rtruediv)(other\[, level, fill_value, axis\]) | Return Floating division of series and other, element-wise (binary operator *rtruediv*). |
| [`Series.rfloordiv`](api/pandas.Series.rfloordiv.md#pandas.Series.rfloordiv)(other\[, level, fill_value, ...\]) | Return Integer division of series and other, element-wise (binary operator *rfloordiv*). |
| [`Series.rmod`](api/pandas.Series.rmod.md#pandas.Series.rmod)(other\[, level, fill_value, axis\]) | Return Modulo of series and other, element-wise (binary operator *rmod*). |
| [`Series.rpow`](api/pandas.Series.rpow.md#pandas.Series.rpow)(other\[, level, fill_value, axis\]) | Return Exponential power of series and other, element-wise (binary operator *rpow*). |
| [`Series.combine`](api/pandas.Series.combine.md#pandas.Series.combine)(other, func\[, fill_value\]) | Combine the Series with a Series or scalar according to *func*. |
| [`Series.combine_first`](api/pandas.Series.combine_first.md#pandas.Series.combine_first)(other) | Update null elements with value in the same location in 'other'. |
| [`Series.round`](api/pandas.Series.round.md#pandas.Series.round)(\[decimals\]) | Round each value in a Series to the given number of decimals. |
| [`Series.lt`](api/pandas.Series.lt.md#pandas.Series.lt)(other\[, level, fill_value, axis\]) | Return Less than of series and other, element-wise (binary operator *lt*). |
| [`Series.gt`](api/pandas.Series.gt.md#pandas.Series.gt)(other\[, level, fill_value, axis\]) | Return Greater than of series and other, element-wise (binary operator *gt*). |
| [`Series.le`](api/pandas.Series.le.md#pandas.Series.le)(other\[, level, fill_value, axis\]) | Return Less than or equal to of series and other, element-wise (binary operator *le*). |
| [`Series.ge`](api/pandas.Series.ge.md#pandas.Series.ge)(other\[, level, fill_value, axis\]) | Return Greater than or equal to of series and other, element-wise (binary operator *ge*). |
| [`Series.ne`](api/pandas.Series.ne.md#pandas.Series.ne)(other\[, level, fill_value, axis\]) | Return Not equal to of series and other, element-wise (binary operator *ne*). |
| [`Series.eq`](api/pandas.Series.eq.md#pandas.Series.eq)(other\[, level, fill_value, axis\]) | Return Equal to of series and other, element-wise (binary operator *eq*). |
| [`Series.product`](api/pandas.Series.product.md#pandas.Series.product)(\[axis, skipna, numeric_only, ...\]) | Return the product of the values over the requested axis. |
| [`Series.dot`](api/pandas.Series.dot.md#pandas.Series.dot)(other) | Compute the dot product between the Series and the columns of other. |

## Function application, GroupBy & window

| [`Series.apply`](api/pandas.Series.apply.md#pandas.Series.apply)(func\[, convert_dtype, args, by_row\]) | Invoke function on values of Series. |
| --- | --- |
| [`Series.agg`](api/pandas.Series.agg.md#pandas.Series.agg)(\[func, axis\]) | Aggregate using one or more operations over the specified axis. |
| [`Series.aggregate`](api/pandas.Series.aggregate.md#pandas.Series.aggregate)(\[func, axis\]) | Aggregate using one or more operations over the specified axis. |
| [`Series.transform`](api/pandas.Series.transform.md#pandas.Series.transform)(func\[, axis\]) | Call `func` on self producing a Series with the same axis shape as self. |
| [`Series.map`](api/pandas.Series.map.md#pandas.Series.map)(arg\[, na_action\]) | Map values of Series according to an input mapping or function. |
| [`Series.groupby`](api/pandas.Series.groupby.md#pandas.Series.groupby)(\[by, axis, level, as_index, ...\]) | Group Series using a mapper or by a Series of columns. |
| [`Series.rolling`](api/pandas.Series.rolling.md#pandas.Series.rolling)(window\[, min_periods, ...\]) | Provide rolling window calculations. |
| [`Series.expanding`](api/pandas.Series.expanding.md#pandas.Series.expanding)(\[min_periods, axis, method\]) | Provide expanding window calculations. |
| [`Series.ewm`](api/pandas.Series.ewm.md#pandas.Series.ewm)(\[com, span, halflife, alpha, ...\]) | Provide exponentially weighted (EW) calculations. |
| [`Series.pipe`](api/pandas.Series.pipe.md#pandas.Series.pipe)(func, \*args, \*\*kwargs) | Apply chainable functions that expect Series or DataFrames. |

## Computations / descriptive stats

| [`Series.abs`](api/pandas.Series.abs.md#pandas.Series.abs)() | Return a Series/DataFrame with absolute numeric value of each element. |
| --- | --- |
| [`Series.all`](api/pandas.Series.all.md#pandas.Series.all)(\[axis, bool_only, skipna\]) | Return whether all elements are True, potentially over an axis. |
| [`Series.any`](api/pandas.Series.any.md#pandas.Series.any)(\*\[, axis, bool_only, skipna\]) | Return whether any element is True, potentially over an axis. |
| [`Series.autocorr`](api/pandas.Series.autocorr.md#pandas.Series.autocorr)(\[lag\]) | Compute the lag-N autocorrelation. |
| [`Series.between`](api/pandas.Series.between.md#pandas.Series.between)(left, right\[, inclusive\]) | Return boolean Series equivalent to left <= series <= right. |
| [`Series.clip`](api/pandas.Series.clip.md#pandas.Series.clip)(\[lower, upper, axis, inplace\]) | Trim values at input threshold(s). |
| [`Series.corr`](api/pandas.Series.corr.md#pandas.Series.corr)(other\[, method, min_periods\]) | Compute correlation with *other* Series, excluding missing values. |
| [`Series.count`](api/pandas.Series.count.md#pandas.Series.count)() | Return number of non-NA/null observations in the Series. |
| [`Series.cov`](api/pandas.Series.cov.md#pandas.Series.cov)(other\[, min_periods, ddof\]) | Compute covariance with Series, excluding missing values. |
| [`Series.cummax`](api/pandas.Series.cummax.md#pandas.Series.cummax)(\[axis, skipna\]) | Return cumulative maximum over a DataFrame or Series axis. |
| [`Series.cummin`](api/pandas.Series.cummin.md#pandas.Series.cummin)(\[axis, skipna\]) | Return cumulative minimum over a DataFrame or Series axis. |
| [`Series.cumprod`](api/pandas.Series.cumprod.md#pandas.Series.cumprod)(\[axis, skipna\]) | Return cumulative product over a DataFrame or Series axis. |
| [`Series.cumsum`](api/pandas.Series.cumsum.md#pandas.Series.cumsum)(\[axis, skipna\]) | Return cumulative sum over a DataFrame or Series axis. |
| [`Series.describe`](api/pandas.Series.describe.md#pandas.Series.describe)(\[percentiles, include, exclude\]) | Generate descriptive statistics. |
| [`Series.diff`](api/pandas.Series.diff.md#pandas.Series.diff)(\[periods\]) | First discrete difference of element. |
| [`Series.factorize`](api/pandas.Series.factorize.md#pandas.Series.factorize)(\[sort, use_na_sentinel\]) | Encode the object as an enumerated type or categorical variable. |
| [`Series.kurt`](api/pandas.Series.kurt.md#pandas.Series.kurt)(\[axis, skipna, numeric_only\]) | Return unbiased kurtosis over requested axis. |
| [`Series.max`](api/pandas.Series.max.md#pandas.Series.max)(\[axis, skipna, numeric_only\]) | Return the maximum of the values over the requested axis. |
| [`Series.mean`](api/pandas.Series.mean.md#pandas.Series.mean)(\[axis, skipna, numeric_only\]) | Return the mean of the values over the requested axis. |
| [`Series.median`](api/pandas.Series.median.md#pandas.Series.median)(\[axis, skipna, numeric_only\]) | Return the median of the values over the requested axis. |
| [`Series.min`](api/pandas.Series.min.md#pandas.Series.min)(\[axis, skipna, numeric_only\]) | Return the minimum of the values over the requested axis. |
| [`Series.mode`](api/pandas.Series.mode.md#pandas.Series.mode)(\[dropna\]) | Return the mode(s) of the Series. |
| [`Series.nlargest`](api/pandas.Series.nlargest.md#pandas.Series.nlargest)(\[n, keep\]) | Return the largest *n* elements. |
| [`Series.nsmallest`](api/pandas.Series.nsmallest.md#pandas.Series.nsmallest)(\[n, keep\]) | Return the smallest *n* elements. |
| [`Series.pct_change`](api/pandas.Series.pct_change.md#pandas.Series.pct_change)(\[periods, fill_method, ...\]) | Fractional change between the current and a prior element. |
| [`Series.prod`](api/pandas.Series.prod.md#pandas.Series.prod)(\[axis, skipna, numeric_only, ...\]) | Return the product of the values over the requested axis. |
| [`Series.quantile`](api/pandas.Series.quantile.md#pandas.Series.quantile)(\[q, interpolation\]) | Return value at the given quantile. |
| [`Series.rank`](api/pandas.Series.rank.md#pandas.Series.rank)(\[axis, method, numeric_only, ...\]) | Compute numerical data ranks (1 through n) along axis. |
| [`Series.sem`](api/pandas.Series.sem.md#pandas.Series.sem)(\[axis, skipna, ddof, numeric_only\]) | Return unbiased standard error of the mean over requested axis. |
| [`Series.skew`](api/pandas.Series.skew.md#pandas.Series.skew)(\[axis, skipna, numeric_only\]) | Return unbiased skew over requested axis. |
| [`Series.std`](api/pandas.Series.std.md#pandas.Series.std)(\[axis, skipna, ddof, numeric_only\]) | Return sample standard deviation over requested axis. |
| [`Series.sum`](api/pandas.Series.sum.md#pandas.Series.sum)(\[axis, skipna, numeric_only, ...\]) | Return the sum of the values over the requested axis. |
| [`Series.var`](api/pandas.Series.var.md#pandas.Series.var)(\[axis, skipna, ddof, numeric_only\]) | Return unbiased variance over requested axis. |
| [`Series.kurtosis`](api/pandas.Series.kurtosis.md#pandas.Series.kurtosis)(\[axis, skipna, numeric_only\]) | Return unbiased kurtosis over requested axis. |
| [`Series.unique`](api/pandas.Series.unique.md#pandas.Series.unique)() | Return unique values of Series object. |
| [`Series.nunique`](api/pandas.Series.nunique.md#pandas.Series.nunique)(\[dropna\]) | Return number of unique elements in the object. |
| [`Series.is_unique`](api/pandas.Series.is_unique.md#pandas.Series.is_unique) | Return boolean if values in the object are unique. |
| [`Series.is_monotonic_increasing`](api/pandas.Series.is_monotonic_increasing.md#pandas.Series.is_monotonic_increasing) | Return boolean if values in the object are monotonically increasing. |
| [`Series.is_monotonic_decreasing`](api/pandas.Series.is_monotonic_decreasing.md#pandas.Series.is_monotonic_decreasing) | Return boolean if values in the object are monotonically decreasing. |
| [`Series.value_counts`](api/pandas.Series.value_counts.md#pandas.Series.value_counts)(\[normalize, sort, ...\]) | Return a Series containing counts of unique values. |

## Reindexing / selection / label manipulation

| [`Series.align`](api/pandas.Series.align.md#pandas.Series.align)(other\[, join, axis, level, ...\]) | Align two objects on their axes with the specified join method. |
| --- | --- |
| [`Series.case_when`](api/pandas.Series.case_when.md#pandas.Series.case_when)(caselist) | Replace values where the conditions are True. |
| [`Series.drop`](api/pandas.Series.drop.md#pandas.Series.drop)(\[labels, axis, index, columns, ...\]) | Return Series with specified index labels removed. |
| [`Series.droplevel`](api/pandas.Series.droplevel.md#pandas.Series.droplevel)(level\[, axis\]) | Return Series/DataFrame with requested index / column level(s) removed. |
| [`Series.drop_duplicates`](api/pandas.Series.drop_duplicates.md#pandas.Series.drop_duplicates)(\*\[, keep, inplace, ...\]) | Return Series with duplicate values removed. |
| [`Series.duplicated`](api/pandas.Series.duplicated.md#pandas.Series.duplicated)(\[keep\]) | Indicate duplicate Series values. |
| [`Series.equals`](api/pandas.Series.equals.md#pandas.Series.equals)(other) | Test whether two objects contain the same elements. |
| [`Series.first`](api/pandas.Series.first.md#pandas.Series.first)(offset) | (DEPRECATED) Select initial periods of time series data based on a date offset. |
| [`Series.head`](api/pandas.Series.head.md#pandas.Series.head)(\[n\]) | Return the first *n* rows. |
| [`Series.idxmax`](api/pandas.Series.idxmax.md#pandas.Series.idxmax)(\[axis, skipna\]) | Return the row label of the maximum value. |
| [`Series.idxmin`](api/pandas.Series.idxmin.md#pandas.Series.idxmin)(\[axis, skipna\]) | Return the row label of the minimum value. |
| [`Series.isin`](api/pandas.Series.isin.md#pandas.Series.isin)(values) | Whether elements in Series are contained in *values*. |
| [`Series.last`](api/pandas.Series.last.md#pandas.Series.last)(offset) | (DEPRECATED) Select final periods of time series data based on a date offset. |
| [`Series.reindex`](api/pandas.Series.reindex.md#pandas.Series.reindex)(\[index, axis, method, copy, ...\]) | Conform Series to new index with optional filling logic. |
| [`Series.reindex_like`](api/pandas.Series.reindex_like.md#pandas.Series.reindex_like)(other\[, method, copy, ...\]) | Return an object with matching indices as other object. |
| [`Series.rename`](api/pandas.Series.rename.md#pandas.Series.rename)(\[index, axis, copy, inplace, ...\]) | Alter Series index labels or name. |
| [`Series.rename_axis`](api/pandas.Series.rename_axis.md#pandas.Series.rename_axis)(\[mapper, index, axis, ...\]) | Set the name of the axis for the index or columns. |
| [`Series.reset_index`](api/pandas.Series.reset_index.md#pandas.Series.reset_index)(\[level, drop, name, ...\]) | Generate a new DataFrame or Series with the index reset. |
| [`Series.sample`](api/pandas.Series.sample.md#pandas.Series.sample)(\[n, frac, replace, weights, ...\]) | Return a random sample of items from an axis of object. |
| [`Series.set_axis`](api/pandas.Series.set_axis.md#pandas.Series.set_axis)(labels, \*\[, axis, copy\]) | Assign desired index to given axis. |
| [`Series.take`](api/pandas.Series.take.md#pandas.Series.take)(indices\[, axis\]) | Return the elements in the given *positional* indices along an axis. |
| [`Series.tail`](api/pandas.Series.tail.md#pandas.Series.tail)(\[n\]) | Return the last *n* rows. |
| [`Series.truncate`](api/pandas.Series.truncate.md#pandas.Series.truncate)(\[before, after, axis, copy\]) | Truncate a Series or DataFrame before and after some index value. |
| [`Series.where`](api/pandas.Series.where.md#pandas.Series.where)(cond\[, other, inplace, axis, level\]) | Replace values where the condition is False. |
| [`Series.mask`](api/pandas.Series.mask.md#pandas.Series.mask)(cond\[, other, inplace, axis, level\]) | Replace values where the condition is True. |
| [`Series.add_prefix`](api/pandas.Series.add_prefix.md#pandas.Series.add_prefix)(prefix\[, axis\]) | Prefix labels with string *prefix*. |
| [`Series.add_suffix`](api/pandas.Series.add_suffix.md#pandas.Series.add_suffix)(suffix\[, axis\]) | Suffix labels with string *suffix*. |
| [`Series.filter`](api/pandas.Series.filter.md#pandas.Series.filter)(\[items, like, regex, axis\]) | Subset the dataframe rows or columns according to the specified index labels. |

## Missing data handling

| [`Series.backfill`](api/pandas.Series.backfill.md#pandas.Series.backfill)(\*\[, axis, inplace, limit, ...\]) | (DEPRECATED) Fill NA/NaN values by using the next valid observation to fill the gap. |
| --- | --- |
| [`Series.bfill`](api/pandas.Series.bfill.md#pandas.Series.bfill)(\*\[, axis, inplace, limit, ...\]) | Fill NA/NaN values by using the next valid observation to fill the gap. |
| [`Series.dropna`](api/pandas.Series.dropna.md#pandas.Series.dropna)(\*\[, axis, inplace, how, ...\]) | Return a new Series with missing values removed. |
| [`Series.ffill`](api/pandas.Series.ffill.md#pandas.Series.ffill)(\*\[, axis, inplace, limit, ...\]) | Fill NA/NaN values by propagating the last valid observation to next valid. |
| [`Series.fillna`](api/pandas.Series.fillna.md#pandas.Series.fillna)(\[value, method, axis, ...\]) | Fill NA/NaN values using the specified method. |
| [`Series.interpolate`](api/pandas.Series.interpolate.md#pandas.Series.interpolate)(\[method, axis, limit, ...\]) | Fill NaN values using an interpolation method. |
| [`Series.isna`](api/pandas.Series.isna.md#pandas.Series.isna)() | Detect missing values. |
| [`Series.isnull`](api/pandas.Series.isnull.md#pandas.Series.isnull)() | Series.isnull is an alias for Series.isna. |
| [`Series.notna`](api/pandas.Series.notna.md#pandas.Series.notna)() | Detect existing (non-missing) values. |
| [`Series.notnull`](api/pandas.Series.notnull.md#pandas.Series.notnull)() | Series.notnull is an alias for Series.notna. |
| [`Series.pad`](api/pandas.Series.pad.md#pandas.Series.pad)(\*\[, axis, inplace, limit, downcast\]) | (DEPRECATED) Fill NA/NaN values by propagating the last valid observation to next valid. |
| [`Series.replace`](api/pandas.Series.replace.md#pandas.Series.replace)(\[to_replace, value, inplace, ...\]) | Replace values given in *to_replace* with *value*. |

## Reshaping, sorting

| [`Series.argsort`](api/pandas.Series.argsort.md#pandas.Series.argsort)(\[axis, kind, order, stable\]) | Return the integer indices that would sort the Series values. |
| --- | --- |
| [`Series.argmin`](api/pandas.Series.argmin.md#pandas.Series.argmin)(\[axis, skipna\]) | Return int position of the smallest value in the Series. |
| [`Series.argmax`](api/pandas.Series.argmax.md#pandas.Series.argmax)(\[axis, skipna\]) | Return int position of the largest value in the Series. |
| [`Series.reorder_levels`](api/pandas.Series.reorder_levels.md#pandas.Series.reorder_levels)(order) | Rearrange index levels using input order. |
| [`Series.sort_values`](api/pandas.Series.sort_values.md#pandas.Series.sort_values)(\*\[, axis, ascending, ...\]) | Sort by the values. |
| [`Series.sort_index`](api/pandas.Series.sort_index.md#pandas.Series.sort_index)(\*\[, axis, level, ...\]) | Sort Series by index labels. |
| [`Series.swaplevel`](api/pandas.Series.swaplevel.md#pandas.Series.swaplevel)(\[i, j, copy\]) | Swap levels i and j in a [`MultiIndex`](api/pandas.MultiIndex.md#pandas.MultiIndex). |
| [`Series.unstack`](api/pandas.Series.unstack.md#pandas.Series.unstack)(\[level, fill_value, sort\]) | Unstack, also known as pivot, Series with MultiIndex to produce DataFrame. |
| [`Series.explode`](api/pandas.Series.explode.md#pandas.Series.explode)(\[ignore_index\]) | Transform each element of a list-like to a row. |
| [`Series.searchsorted`](api/pandas.Series.searchsorted.md#pandas.Series.searchsorted)(value\[, side, sorter\]) | Find indices where elements should be inserted to maintain order. |
| [`Series.ravel`](api/pandas.Series.ravel.md#pandas.Series.ravel)(\[order\]) | (DEPRECATED) Return the flattened underlying data as an ndarray or ExtensionArray. |
| [`Series.repeat`](api/pandas.Series.repeat.md#pandas.Series.repeat)(repeats\[, axis\]) | Repeat elements of a Series. |
| [`Series.squeeze`](api/pandas.Series.squeeze.md#pandas.Series.squeeze)(\[axis\]) | Squeeze 1 dimensional axis objects into scalars. |
| [`Series.view`](api/pandas.Series.view.md#pandas.Series.view)(\[dtype\]) | (DEPRECATED) Create a new view of the Series. |

## Combining / comparing / joining / merging

| [`Series.compare`](api/pandas.Series.compare.md#pandas.Series.compare)(other\[, align_axis, ...\]) | Compare to another Series and show the differences. |
| --- | --- |
| [`Series.update`](api/pandas.Series.update.md#pandas.Series.update)(other) | Modify Series in place using values from passed Series. |

## Time Series-related

| [`Series.asfreq`](api/pandas.Series.asfreq.md#pandas.Series.asfreq)(freq\[, method, how, ...\]) | Convert time series to specified frequency. |
| --- | --- |
| [`Series.asof`](api/pandas.Series.asof.md#pandas.Series.asof)(where\[, subset\]) | Return the last row(s) without any NaNs before *where*. |
| [`Series.shift`](api/pandas.Series.shift.md#pandas.Series.shift)(\[periods, freq, axis, ...\]) | Shift index by desired number of periods with an optional time *freq*. |
| [`Series.first_valid_index`](api/pandas.Series.first_valid_index.md#pandas.Series.first_valid_index)() | Return index for first non-NA value or None, if no non-NA value is found. |
| [`Series.last_valid_index`](api/pandas.Series.last_valid_index.md#pandas.Series.last_valid_index)() | Return index for last non-NA value or None, if no non-NA value is found. |
| [`Series.resample`](api/pandas.Series.resample.md#pandas.Series.resample)(rule\[, axis, closed, label, ...\]) | Resample time-series data. |
| [`Series.tz_convert`](api/pandas.Series.tz_convert.md#pandas.Series.tz_convert)(tz\[, axis, level, copy\]) | Convert tz-aware axis to target time zone. |
| [`Series.tz_localize`](api/pandas.Series.tz_localize.md#pandas.Series.tz_localize)(tz\[, axis, level, copy, ...\]) | Localize tz-naive index of a Series or DataFrame to target time zone. |
| [`Series.at_time`](api/pandas.Series.at_time.md#pandas.Series.at_time)(time\[, asof, axis\]) | Select values at particular time of day (e.g., 9:30AM). |
| [`Series.between_time`](api/pandas.Series.between_time.md#pandas.Series.between_time)(start_time, end_time\[, ...\]) | Select values between particular times of the day (e.g., 9:00-9:30 AM). |

## Accessors

pandas provides dtype-specific methods under various accessors. These are separate namespaces within [`Series`](api/pandas.Series.md#pandas.Series) that only apply to specific data types.

| [`Series.str`](api/pandas.Series.str.md#pandas.Series.str) | alias of `StringMethods` |
| --- | --- |
| [`Series.cat`](api/pandas.Series.cat.md#pandas.Series.cat) | alias of `CategoricalAccessor` |
| [`Series.dt`](api/pandas.Series.dt.md#pandas.Series.dt) | alias of `CombinedDatetimelikeProperties` |
| [`Series.sparse`](api/pandas.Series.sparse.md#pandas.Series.sparse) | alias of `SparseAccessor` |
| [`DataFrame.sparse`](api/pandas.DataFrame.sparse.md#pandas.DataFrame.sparse) | alias of `SparseFrameAccessor` |
| [`Index.str`](api/pandas.Index.str.md#pandas.Index.str) | alias of `StringMethods` |

| Data Type | Accessor |
| --- | --- |
| Datetime, Timedelta, Period | [dt](#api-series-dt) |
| String | [str](#api-series-str) |
| Categorical | [cat](#api-series-cat) |
| Sparse | [sparse](#api-series-sparse) |

### Datetimelike properties

`Series.dt` can be used to access the values of the series as datetimelike and return several properties. These can be accessed like `Series.dt.<property>`.

#### Datetime properties

| [`Series.dt.date`](api/pandas.Series.dt.date.md#pandas.Series.dt.date) | Returns numpy array of python [`datetime.date`](https://docs.python.org/3/library/datetime.html#datetime.date) objects. |
| --- | --- |
| [`Series.dt.time`](api/pandas.Series.dt.time.md#pandas.Series.dt.time) | Returns numpy array of [`datetime.time`](https://docs.python.org/3/library/datetime.html#datetime.time) objects. |
| [`Series.dt.timetz`](api/pandas.Series.dt.timetz.md#pandas.Series.dt.timetz) | Returns numpy array of [`datetime.time`](https://docs.python.org/3/library/datetime.html#datetime.time) objects with timezones. |
| [`Series.dt.year`](api/pandas.Series.dt.year.md#pandas.Series.dt.year) | The year of the datetime. |
| [`Series.dt.month`](api/pandas.Series.dt.month.md#pandas.Series.dt.month) | The month as January=1, December=12. |
| [`Series.dt.day`](api/pandas.Series.dt.day.md#pandas.Series.dt.day) | The day of the datetime. |
| [`Series.dt.hour`](api/pandas.Series.dt.hour.md#pandas.Series.dt.hour) | The hours of the datetime. |
| [`Series.dt.minute`](api/pandas.Series.dt.minute.md#pandas.Series.dt.minute) | The minutes of the datetime. |
| [`Series.dt.second`](api/pandas.Series.dt.second.md#pandas.Series.dt.second) | The seconds of the datetime. |
| [`Series.dt.microsecond`](api/pandas.Series.dt.microsecond.md#pandas.Series.dt.microsecond) | The microseconds of the datetime. |
| [`Series.dt.nanosecond`](api/pandas.Series.dt.nanosecond.md#pandas.Series.dt.nanosecond) | The nanoseconds of the datetime. |
| [`Series.dt.dayofweek`](api/pandas.Series.dt.dayofweek.md#pandas.Series.dt.dayofweek) | The day of the week with Monday=0, Sunday=6. |
| [`Series.dt.day_of_week`](api/pandas.Series.dt.day_of_week.md#pandas.Series.dt.day_of_week) | The day of the week with Monday=0, Sunday=6. |
| [`Series.dt.weekday`](api/pandas.Series.dt.weekday.md#pandas.Series.dt.weekday) | The day of the week with Monday=0, Sunday=6. |
| [`Series.dt.dayofyear`](api/pandas.Series.dt.dayofyear.md#pandas.Series.dt.dayofyear) | The ordinal day of the year. |
| [`Series.dt.day_of_year`](api/pandas.Series.dt.day_of_year.md#pandas.Series.dt.day_of_year) | The ordinal day of the year. |
| [`Series.dt.days_in_month`](api/pandas.Series.dt.days_in_month.md#pandas.Series.dt.days_in_month) | The number of days in the month. |
| [`Series.dt.quarter`](api/pandas.Series.dt.quarter.md#pandas.Series.dt.quarter) | The quarter of the date. |
| [`Series.dt.is_month_start`](api/pandas.Series.dt.is_month_start.md#pandas.Series.dt.is_month_start) | Indicates whether the date is the first day of the month. |
| [`Series.dt.is_month_end`](api/pandas.Series.dt.is_month_end.md#pandas.Series.dt.is_month_end) | Indicates whether the date is the last day of the month. |
| [`Series.dt.is_quarter_start`](api/pandas.Series.dt.is_quarter_start.md#pandas.Series.dt.is_quarter_start) | Indicator for whether the date is the first day of a quarter. |
| [`Series.dt.is_quarter_end`](api/pandas.Series.dt.is_quarter_end.md#pandas.Series.dt.is_quarter_end) | Indicator for whether the date is the last day of a quarter. |
| [`Series.dt.is_year_start`](api/pandas.Series.dt.is_year_start.md#pandas.Series.dt.is_year_start) | Indicate whether the date is the first day of a year. |
| [`Series.dt.is_year_end`](api/pandas.Series.dt.is_year_end.md#pandas.Series.dt.is_year_end) | Indicate whether the date is the last day of the year. |
| [`Series.dt.is_leap_year`](api/pandas.Series.dt.is_leap_year.md#pandas.Series.dt.is_leap_year) | Boolean indicator if the date belongs to a leap year. |
| [`Series.dt.daysinmonth`](api/pandas.Series.dt.daysinmonth.md#pandas.Series.dt.daysinmonth) | The number of days in the month. |
| [`Series.dt.days_in_month`](api/pandas.Series.dt.days_in_month.md#pandas.Series.dt.days_in_month) | The number of days in the month. |
| [`Series.dt.tz`](api/pandas.Series.dt.tz.md#pandas.Series.dt.tz) | Return the timezone. |
| [`Series.dt.freq`](api/pandas.Series.dt.freq.md#pandas.Series.dt.freq) | Return the frequency object for this PeriodArray. |
| [`Series.dt.unit`](api/pandas.Series.dt.unit.md#pandas.Series.dt.unit) |  |

#### Datetime methods

| [`Series.dt.isocalendar`](api/pandas.Series.dt.isocalendar.md#pandas.Series.dt.isocalendar)() | Calculate year, week, and day according to the ISO 8601 standard. |
| --- | --- |
| [`Series.dt.to_period`](api/pandas.Series.dt.to_period.md#pandas.Series.dt.to_period)(\*args, \*\*kwargs) | Cast to PeriodArray/PeriodIndex at a particular frequency. |
| [`Series.dt.to_pydatetime`](api/pandas.Series.dt.to_pydatetime.md#pandas.Series.dt.to_pydatetime)() | (DEPRECATED) Return the data as an array of [`datetime.datetime`](https://docs.python.org/3/library/datetime.html#datetime.datetime) objects. |
| [`Series.dt.tz_localize`](api/pandas.Series.dt.tz_localize.md#pandas.Series.dt.tz_localize)(\*args, \*\*kwargs) | Localize tz-naive Datetime Array/Index to tz-aware Datetime Array/Index. |
| [`Series.dt.tz_convert`](api/pandas.Series.dt.tz_convert.md#pandas.Series.dt.tz_convert)(\*args, \*\*kwargs) | Convert tz-aware Datetime Array/Index from one time zone to another. |
| [`Series.dt.normalize`](api/pandas.Series.dt.normalize.md#pandas.Series.dt.normalize)(\*args, \*\*kwargs) | Convert times to midnight. |
| [`Series.dt.strftime`](api/pandas.Series.dt.strftime.md#pandas.Series.dt.strftime)(\*args, \*\*kwargs) | Convert to Index using specified date_format. |
| [`Series.dt.round`](api/pandas.Series.dt.round.md#pandas.Series.dt.round)(\*args, \*\*kwargs) | Perform round operation on the data to the specified *freq*. |
| [`Series.dt.floor`](api/pandas.Series.dt.floor.md#pandas.Series.dt.floor)(\*args, \*\*kwargs) | Perform floor operation on the data to the specified *freq*. |
| [`Series.dt.ceil`](api/pandas.Series.dt.ceil.md#pandas.Series.dt.ceil)(\*args, \*\*kwargs) | Perform ceil operation on the data to the specified *freq*. |
| [`Series.dt.month_name`](api/pandas.Series.dt.month_name.md#pandas.Series.dt.month_name)(\*args, \*\*kwargs) | Return the month names with specified locale. |
| [`Series.dt.day_name`](api/pandas.Series.dt.day_name.md#pandas.Series.dt.day_name)(\*args, \*\*kwargs) | Return the day names with specified locale. |
| [`Series.dt.as_unit`](api/pandas.Series.dt.as_unit.md#pandas.Series.dt.as_unit)(\*args, \*\*kwargs) |  |

#### Period properties

| [`Series.dt.qyear`](api/pandas.Series.dt.qyear.md#pandas.Series.dt.qyear) |  |
| --- | --- |
| [`Series.dt.start_time`](api/pandas.Series.dt.start_time.md#pandas.Series.dt.start_time) | Get the Timestamp for the start of the period. |
| [`Series.dt.end_time`](api/pandas.Series.dt.end_time.md#pandas.Series.dt.end_time) | Get the Timestamp for the end of the period. |

#### Timedelta properties

| [`Series.dt.days`](api/pandas.Series.dt.days.md#pandas.Series.dt.days) | Number of days for each element. |
| --- | --- |
| [`Series.dt.seconds`](api/pandas.Series.dt.seconds.md#pandas.Series.dt.seconds) | Number of seconds (>= 0 and less than 1 day) for each element. |
| [`Series.dt.microseconds`](api/pandas.Series.dt.microseconds.md#pandas.Series.dt.microseconds) | Number of microseconds (>= 0 and less than 1 second) for each element. |
| [`Series.dt.nanoseconds`](api/pandas.Series.dt.nanoseconds.md#pandas.Series.dt.nanoseconds) | Number of nanoseconds (>= 0 and less than 1 microsecond) for each element. |
| [`Series.dt.components`](api/pandas.Series.dt.components.md#pandas.Series.dt.components) | Return a Dataframe of the components of the Timedeltas. |
| [`Series.dt.unit`](api/pandas.Series.dt.unit.md#pandas.Series.dt.unit) |  |

#### Timedelta methods

| [`Series.dt.to_pytimedelta`](api/pandas.Series.dt.to_pytimedelta.md#pandas.Series.dt.to_pytimedelta)() | Return an array of native [`datetime.timedelta`](https://docs.python.org/3/library/datetime.html#datetime.timedelta) objects. |
| --- | --- |
| [`Series.dt.total_seconds`](api/pandas.Series.dt.total_seconds.md#pandas.Series.dt.total_seconds)(\*args, \*\*kwargs) | Return total duration of each element expressed in seconds. |
| [`Series.dt.as_unit`](api/pandas.Series.dt.as_unit.md#pandas.Series.dt.as_unit)(\*args, \*\*kwargs) |  |

### String handling

`Series.str` can be used to access the values of the series as strings and apply several methods to it. These can be accessed like `Series.str.<function/property>`.

| [`Series.str.capitalize`](api/pandas.Series.str.capitalize.md#pandas.Series.str.capitalize)() | Convert strings in the Series/Index to be capitalized. |
| --- | --- |
| [`Series.str.casefold`](api/pandas.Series.str.casefold.md#pandas.Series.str.casefold)() | Convert strings in the Series/Index to be casefolded. |
| [`Series.str.cat`](api/pandas.Series.str.cat.md#pandas.Series.str.cat)(\[others, sep, na_rep, join\]) | Concatenate strings in the Series/Index with given separator. |
| [`Series.str.center`](api/pandas.Series.str.center.md#pandas.Series.str.center)(width\[, fillchar\]) | Pad left and right side of strings in the Series/Index. |
| [`Series.str.contains`](api/pandas.Series.str.contains.md#pandas.Series.str.contains)(pat\[, case, flags, na, ...\]) | Test if pattern or regex is contained within a string of a Series or Index. |
| [`Series.str.count`](api/pandas.Series.str.count.md#pandas.Series.str.count)(pat\[, flags\]) | Count occurrences of pattern in each string of the Series/Index. |
| [`Series.str.decode`](api/pandas.Series.str.decode.md#pandas.Series.str.decode)(encoding\[, errors, dtype\]) | Decode character string in the Series/Index using indicated encoding. |
| [`Series.str.encode`](api/pandas.Series.str.encode.md#pandas.Series.str.encode)(encoding\[, errors\]) | Encode character string in the Series/Index using indicated encoding. |
| [`Series.str.endswith`](api/pandas.Series.str.endswith.md#pandas.Series.str.endswith)(pat\[, na\]) | Test if the end of each string element matches a pattern. |
| [`Series.str.extract`](api/pandas.Series.str.extract.md#pandas.Series.str.extract)(pat\[, flags, expand\]) | Extract capture groups in the regex *pat* as columns in a DataFrame. |
| [`Series.str.extractall`](api/pandas.Series.str.extractall.md#pandas.Series.str.extractall)(pat\[, flags\]) | Extract capture groups in the regex *pat* as columns in DataFrame. |
| [`Series.str.find`](api/pandas.Series.str.find.md#pandas.Series.str.find)(sub\[, start, end\]) | Return lowest indexes in each strings in the Series/Index. |
| [`Series.str.findall`](api/pandas.Series.str.findall.md#pandas.Series.str.findall)(pat\[, flags\]) | Find all occurrences of pattern or regular expression in the Series/Index. |
| [`Series.str.fullmatch`](api/pandas.Series.str.fullmatch.md#pandas.Series.str.fullmatch)(pat\[, case, flags, na\]) | Determine if each string entirely matches a regular expression. |
| [`Series.str.get`](api/pandas.Series.str.get.md#pandas.Series.str.get)(i) | Extract element from each component at specified position or with specified key. |
| [`Series.str.index`](api/pandas.Series.str.index.md#pandas.Series.str.index)(sub\[, start, end\]) | Return lowest indexes in each string in Series/Index. |
| [`Series.str.join`](api/pandas.Series.str.join.md#pandas.Series.str.join)(sep) | Join lists contained as elements in the Series/Index with passed delimiter. |
| [`Series.str.len`](api/pandas.Series.str.len.md#pandas.Series.str.len)() | Compute the length of each element in the Series/Index. |
| [`Series.str.ljust`](api/pandas.Series.str.ljust.md#pandas.Series.str.ljust)(width\[, fillchar\]) | Pad right side of strings in the Series/Index. |
| [`Series.str.lower`](api/pandas.Series.str.lower.md#pandas.Series.str.lower)() | Convert strings in the Series/Index to lowercase. |
| [`Series.str.lstrip`](api/pandas.Series.str.lstrip.md#pandas.Series.str.lstrip)(\[to_strip\]) | Remove leading characters. |
| [`Series.str.match`](api/pandas.Series.str.match.md#pandas.Series.str.match)(pat\[, case, flags, na\]) | Determine if each string starts with a match of a regular expression. |
| [`Series.str.normalize`](api/pandas.Series.str.normalize.md#pandas.Series.str.normalize)(form) | Return the Unicode normal form for the strings in the Series/Index. |
| [`Series.str.pad`](api/pandas.Series.str.pad.md#pandas.Series.str.pad)(width\[, side, fillchar\]) | Pad strings in the Series/Index up to width. |
| [`Series.str.partition`](api/pandas.Series.str.partition.md#pandas.Series.str.partition)(\[sep, expand\]) | Split the string at the first occurrence of *sep*. |
| [`Series.str.removeprefix`](api/pandas.Series.str.removeprefix.md#pandas.Series.str.removeprefix)(prefix) | Remove a prefix from an object series. |
| [`Series.str.removesuffix`](api/pandas.Series.str.removesuffix.md#pandas.Series.str.removesuffix)(suffix) | Remove a suffix from an object series. |
| [`Series.str.repeat`](api/pandas.Series.str.repeat.md#pandas.Series.str.repeat)(repeats) | Duplicate each string in the Series or Index. |
| [`Series.str.replace`](api/pandas.Series.str.replace.md#pandas.Series.str.replace)(pat, repl\[, n, case, ...\]) | Replace each occurrence of pattern/regex in the Series/Index. |
| [`Series.str.rfind`](api/pandas.Series.str.rfind.md#pandas.Series.str.rfind)(sub\[, start, end\]) | Return highest indexes in each strings in the Series/Index. |
| [`Series.str.rindex`](api/pandas.Series.str.rindex.md#pandas.Series.str.rindex)(sub\[, start, end\]) | Return highest indexes in each string in Series/Index. |
| [`Series.str.rjust`](api/pandas.Series.str.rjust.md#pandas.Series.str.rjust)(width\[, fillchar\]) | Pad left side of strings in the Series/Index. |
| [`Series.str.rpartition`](api/pandas.Series.str.rpartition.md#pandas.Series.str.rpartition)(\[sep, expand\]) | Split the string at the last occurrence of *sep*. |
| [`Series.str.rstrip`](api/pandas.Series.str.rstrip.md#pandas.Series.str.rstrip)(\[to_strip\]) | Remove trailing characters. |
| [`Series.str.slice`](api/pandas.Series.str.slice.md#pandas.Series.str.slice)(\[start, stop, step\]) | Slice substrings from each element in the Series or Index. |
| [`Series.str.slice_replace`](api/pandas.Series.str.slice_replace.md#pandas.Series.str.slice_replace)(\[start, stop, repl\]) | Replace a positional slice of a string with another value. |
| [`Series.str.split`](api/pandas.Series.str.split.md#pandas.Series.str.split)(\[pat, n, expand, regex\]) | Split strings around given separator/delimiter. |
| [`Series.str.rsplit`](api/pandas.Series.str.rsplit.md#pandas.Series.str.rsplit)(\[pat, n, expand\]) | Split strings around given separator/delimiter. |
| [`Series.str.startswith`](api/pandas.Series.str.startswith.md#pandas.Series.str.startswith)(pat\[, na\]) | Test if the start of each string element matches a pattern. |
| [`Series.str.strip`](api/pandas.Series.str.strip.md#pandas.Series.str.strip)(\[to_strip\]) | Remove leading and trailing characters. |
| [`Series.str.swapcase`](api/pandas.Series.str.swapcase.md#pandas.Series.str.swapcase)() | Convert strings in the Series/Index to be swapcased. |
| [`Series.str.title`](api/pandas.Series.str.title.md#pandas.Series.str.title)() | Convert strings in the Series/Index to titlecase. |
| [`Series.str.translate`](api/pandas.Series.str.translate.md#pandas.Series.str.translate)(table) | Map all characters in the string through the given mapping table. |
| [`Series.str.upper`](api/pandas.Series.str.upper.md#pandas.Series.str.upper)() | Convert strings in the Series/Index to uppercase. |
| [`Series.str.wrap`](api/pandas.Series.str.wrap.md#pandas.Series.str.wrap)(width, \*\*kwargs) | Wrap strings in Series/Index at specified line width. |
| [`Series.str.zfill`](api/pandas.Series.str.zfill.md#pandas.Series.str.zfill)(width) | Pad strings in the Series/Index by prepending '0' characters. |
| [`Series.str.isalnum`](api/pandas.Series.str.isalnum.md#pandas.Series.str.isalnum)() | Check whether all characters in each string are alphanumeric. |
| [`Series.str.isalpha`](api/pandas.Series.str.isalpha.md#pandas.Series.str.isalpha)() | Check whether all characters in each string are alphabetic. |
| [`Series.str.isdigit`](api/pandas.Series.str.isdigit.md#pandas.Series.str.isdigit)() | Check whether all characters in each string are digits. |
| [`Series.str.isspace`](api/pandas.Series.str.isspace.md#pandas.Series.str.isspace)() | Check whether all characters in each string are whitespace. |
| [`Series.str.islower`](api/pandas.Series.str.islower.md#pandas.Series.str.islower)() | Check whether all characters in each string are lowercase. |
| [`Series.str.isupper`](api/pandas.Series.str.isupper.md#pandas.Series.str.isupper)() | Check whether all characters in each string are uppercase. |
| [`Series.str.istitle`](api/pandas.Series.str.istitle.md#pandas.Series.str.istitle)() | Check whether all characters in each string are titlecase. |
| [`Series.str.isnumeric`](api/pandas.Series.str.isnumeric.md#pandas.Series.str.isnumeric)() | Check whether all characters in each string are numeric. |
| [`Series.str.isdecimal`](api/pandas.Series.str.isdecimal.md#pandas.Series.str.isdecimal)() | Check whether all characters in each string are decimal. |
| [`Series.str.get_dummies`](api/pandas.Series.str.get_dummies.md#pandas.Series.str.get_dummies)(\[sep\]) | Return DataFrame of dummy/indicator variables for Series. |

### Categorical accessor

Categorical-dtype specific methods and attributes are available under the `Series.cat` accessor.

| [`Series.cat.categories`](api/pandas.Series.cat.categories.md#pandas.Series.cat.categories) | The categories of this categorical. |
| --- | --- |
| [`Series.cat.ordered`](api/pandas.Series.cat.ordered.md#pandas.Series.cat.ordered) | Whether the categories have an ordered relationship. |
| [`Series.cat.codes`](api/pandas.Series.cat.codes.md#pandas.Series.cat.codes) | Return Series of codes as well as the index. |

| [`Series.cat.rename_categories`](api/pandas.Series.cat.rename_categories.md#pandas.Series.cat.rename_categories)(\*args, \*\*kwargs) | Rename categories. |
| --- | --- |
| [`Series.cat.reorder_categories`](api/pandas.Series.cat.reorder_categories.md#pandas.Series.cat.reorder_categories)(\*args, \*\*kwargs) | Reorder categories as specified in new_categories. |
| [`Series.cat.add_categories`](api/pandas.Series.cat.add_categories.md#pandas.Series.cat.add_categories)(\*args, \*\*kwargs) | Add new categories. |
| [`Series.cat.remove_categories`](api/pandas.Series.cat.remove_categories.md#pandas.Series.cat.remove_categories)(\*args, \*\*kwargs) | Remove the specified categories. |
| [`Series.cat.remove_unused_categories`](api/pandas.Series.cat.remove_unused_categories.md#pandas.Series.cat.remove_unused_categories)(\*args, ...) | Remove categories which are not used. |
| [`Series.cat.set_categories`](api/pandas.Series.cat.set_categories.md#pandas.Series.cat.set_categories)(\*args, \*\*kwargs) | Set the categories to the specified new categories. |
| [`Series.cat.as_ordered`](api/pandas.Series.cat.as_ordered.md#pandas.Series.cat.as_ordered)(\*args, \*\*kwargs) | Set the Categorical to be ordered. |
| [`Series.cat.as_unordered`](api/pandas.Series.cat.as_unordered.md#pandas.Series.cat.as_unordered)(\*args, \*\*kwargs) | Set the Categorical to be unordered. |

### Sparse accessor

Sparse-dtype specific methods and attributes are provided under the `Series.sparse` accessor.

| [`Series.sparse.npoints`](api/pandas.Series.sparse.npoints.md#pandas.Series.sparse.npoints) | The number of non- `fill_value` points. |
| --- | --- |
| [`Series.sparse.density`](api/pandas.Series.sparse.density.md#pandas.Series.sparse.density) | The percent of non- `fill_value` points, as decimal. |
| [`Series.sparse.fill_value`](api/pandas.Series.sparse.fill_value.md#pandas.Series.sparse.fill_value) | Elements in *data* that are *fill_value* are not stored. |
| [`Series.sparse.sp_values`](api/pandas.Series.sparse.sp_values.md#pandas.Series.sparse.sp_values) | An ndarray containing the non- `fill_value` values. |

| [`Series.sparse.from_coo`](api/pandas.Series.sparse.from_coo.md#pandas.Series.sparse.from_coo)(A\[, dense_index\]) | Create a Series with sparse values from a scipy.sparse.coo_matrix. |
| --- | --- |
| [`Series.sparse.to_coo`](api/pandas.Series.sparse.to_coo.md#pandas.Series.sparse.to_coo)(\[row_levels, ...\]) | Create a scipy.sparse.coo_matrix from a Series with MultiIndex. |

### List accessor

Arrow list-dtype specific methods and attributes are provided under the `Series.list` accessor.

| [`Series.list.flatten`](api/pandas.Series.list.flatten.md#pandas.Series.list.flatten)() | Flatten list values. |
| --- | --- |
| [`Series.list.len`](api/pandas.Series.list.len.md#pandas.Series.list.len)() | Return the length of each list in the Series. |
| [`Series.list.__getitem__`](api/pandas.Series.list.__getitem__.md#pandas.Series.list.__getitem__)(key) | Index or slice lists in the Series. |

### Struct accessor

Arrow struct-dtype specific methods and attributes are provided under the `Series.struct` accessor.

| [`Series.struct.dtypes`](api/pandas.Series.struct.dtypes.md#pandas.Series.struct.dtypes) | Return the dtype object of each child field of the struct. |
| --- | --- |

| [`Series.struct.field`](api/pandas.Series.struct.field.md#pandas.Series.struct.field)(name_or_index) | Extract a child field of a struct as a Series. |
| --- | --- |
| [`Series.struct.explode`](api/pandas.Series.struct.explode.md#pandas.Series.struct.explode)() | Extract all child fields of a struct as a DataFrame. |

### Flags

Flags refer to attributes of the pandas object. Properties of the dataset (like the date is was recorded, the URL it was accessed from, etc.) should be stored in [`Series.attrs`](api/pandas.Series.attrs.md#pandas.Series.attrs).

| [`Flags`](api/pandas.Flags.md#pandas.Flags)(obj, \*, allows_duplicate_labels) | Flags that apply to pandas objects. |
| --- | --- |

### Metadata

[`Series.attrs`](api/pandas.Series.attrs.md#pandas.Series.attrs) is a dictionary for storing global metadata for this Series.

> **Warning**
>
> `Series.attrs` is considered experimental and may change without warning.

| [`Series.attrs`](api/pandas.Series.attrs.md#pandas.Series.attrs) | Dictionary of global attributes of this dataset. |
| --- | --- |

## Plotting

`Series.plot` is both a callable method and a namespace attribute for specific plotting methods of the form `Series.plot.<kind>`.

| [`Series.plot`](api/pandas.Series.plot.md#pandas.Series.plot)(\[kind, ax, figsize, ....\]) | Series plotting accessor and method |
| --- | --- |

| [`Series.plot.area`](api/pandas.Series.plot.area.md#pandas.Series.plot.area)(\[x, y, stacked\]) | Draw a stacked area plot. |
| --- | --- |
| [`Series.plot.bar`](api/pandas.Series.plot.bar.md#pandas.Series.plot.bar)(\[x, y\]) | Vertical bar plot. |
| [`Series.plot.barh`](api/pandas.Series.plot.barh.md#pandas.Series.plot.barh)(\[x, y\]) | Make a horizontal bar plot. |
| [`Series.plot.box`](api/pandas.Series.plot.box.md#pandas.Series.plot.box)(\[by\]) | Make a box plot of the DataFrame columns. |
| [`Series.plot.density`](api/pandas.Series.plot.density.md#pandas.Series.plot.density)(\[bw_method, ind\]) | Generate Kernel Density Estimate plot using Gaussian kernels. |
| [`Series.plot.hist`](api/pandas.Series.plot.hist.md#pandas.Series.plot.hist)(\[by, bins\]) | Draw one histogram of the DataFrame's columns. |
| [`Series.plot.kde`](api/pandas.Series.plot.kde.md#pandas.Series.plot.kde)(\[bw_method, ind\]) | Generate Kernel Density Estimate plot using Gaussian kernels. |
| [`Series.plot.line`](api/pandas.Series.plot.line.md#pandas.Series.plot.line)(\[x, y\]) | Plot Series or DataFrame as lines. |
| [`Series.plot.pie`](api/pandas.Series.plot.pie.md#pandas.Series.plot.pie)(\*\*kwargs) | Generate a pie plot. |

| [`Series.hist`](api/pandas.Series.hist.md#pandas.Series.hist)(\[by, ax, grid, xlabelsize, ...\]) | Draw histogram of the input series using matplotlib. |
| --- | --- |

## Serialization / IO / conversion

| [`Series.to_pickle`](api/pandas.Series.to_pickle.md#pandas.Series.to_pickle)(path, \*\[, compression, ...\]) | Pickle (serialize) object to file. |
| --- | --- |
| [`Series.to_csv`](api/pandas.Series.to_csv.md#pandas.Series.to_csv)(\[path_or_buf, sep, na_rep, ...\]) | Write object to a comma-separated values (csv) file. |
| [`Series.to_dict`](api/pandas.Series.to_dict.md#pandas.Series.to_dict)(\*\[, into\]) | Convert Series to {label -> value} dict or dict-like object. |
| [`Series.to_excel`](api/pandas.Series.to_excel.md#pandas.Series.to_excel)(excel_writer, \*\[, ...\]) | Write object to an Excel sheet. |
| [`Series.to_frame`](api/pandas.Series.to_frame.md#pandas.Series.to_frame)(\[name\]) | Convert Series to DataFrame. |
| [`Series.to_xarray`](api/pandas.Series.to_xarray.md#pandas.Series.to_xarray)() | Return an xarray object from the pandas object. |
| [`Series.to_hdf`](api/pandas.Series.to_hdf.md#pandas.Series.to_hdf)(path_or_buf, \*, key\[, mode, ...\]) | Write the contained data to an HDF5 file using HDFStore. |
| [`Series.to_sql`](api/pandas.Series.to_sql.md#pandas.Series.to_sql)(name, con, \*\[, schema, ...\]) | Write records stored in a DataFrame to a SQL database. |
| [`Series.to_json`](api/pandas.Series.to_json.md#pandas.Series.to_json)(\[path_or_buf, orient, ...\]) | Convert the object to a JSON string. |
| [`Series.to_string`](api/pandas.Series.to_string.md#pandas.Series.to_string)(\[buf, na_rep, ...\]) | Render a string representation of the Series. |
| [`Series.to_clipboard`](api/pandas.Series.to_clipboard.md#pandas.Series.to_clipboard)(\*\[, excel, sep\]) | Copy object to the system clipboard. |
| [`Series.to_latex`](api/pandas.Series.to_latex.md#pandas.Series.to_latex)(\[buf, columns, header, ...\]) | Render object to a LaTeX tabular, longtable, or nested table. |
| [`Series.to_markdown`](api/pandas.Series.to_markdown.md#pandas.Series.to_markdown)(\[buf, mode, index, ...\]) | Print Series in Markdown-friendly format. |
