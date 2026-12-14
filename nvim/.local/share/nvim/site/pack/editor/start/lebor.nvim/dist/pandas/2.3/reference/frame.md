[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » DataFrame

# DataFrame

## Constructor

| [`DataFrame`](api/pandas.DataFrame.md#pandas.DataFrame)(\[data, index, columns, dtype, copy\]) | Two-dimensional, size-mutable, potentially heterogeneous tabular data. |
| --- | --- |

## Attributes and underlying data

**Axes**

| [`DataFrame.index`](api/pandas.DataFrame.index.md#pandas.DataFrame.index) | The index (row labels) of the DataFrame. |
| --- | --- |
| [`DataFrame.columns`](api/pandas.DataFrame.columns.md#pandas.DataFrame.columns) | The column labels of the DataFrame. |

| [`DataFrame.dtypes`](api/pandas.DataFrame.dtypes.md#pandas.DataFrame.dtypes) | Return the dtypes in the DataFrame. |
| --- | --- |
| [`DataFrame.info`](api/pandas.DataFrame.info.md#pandas.DataFrame.info)(\[verbose, buf, max_cols, ...\]) | Print a concise summary of a DataFrame. |
| [`DataFrame.select_dtypes`](api/pandas.DataFrame.select_dtypes.md#pandas.DataFrame.select_dtypes)(\[include, exclude\]) | Return a subset of the DataFrame's columns based on the column dtypes. |
| [`DataFrame.values`](api/pandas.DataFrame.values.md#pandas.DataFrame.values) | Return a Numpy representation of the DataFrame. |
| [`DataFrame.axes`](api/pandas.DataFrame.axes.md#pandas.DataFrame.axes) | Return a list representing the axes of the DataFrame. |
| [`DataFrame.ndim`](api/pandas.DataFrame.ndim.md#pandas.DataFrame.ndim) | Return an int representing the number of axes / array dimensions. |
| [`DataFrame.size`](api/pandas.DataFrame.size.md#pandas.DataFrame.size) | Return an int representing the number of elements in this object. |
| [`DataFrame.shape`](api/pandas.DataFrame.shape.md#pandas.DataFrame.shape) | Return a tuple representing the dimensionality of the DataFrame. |
| [`DataFrame.memory_usage`](api/pandas.DataFrame.memory_usage.md#pandas.DataFrame.memory_usage)(\[index, deep\]) | Return the memory usage of each column in bytes. |
| [`DataFrame.empty`](api/pandas.DataFrame.empty.md#pandas.DataFrame.empty) | Indicator whether Series/DataFrame is empty. |
| [`DataFrame.set_flags`](api/pandas.DataFrame.set_flags.md#pandas.DataFrame.set_flags)(\*\[, copy, ...\]) | Return a new object with updated flags. |

## Conversion

| [`DataFrame.astype`](api/pandas.DataFrame.astype.md#pandas.DataFrame.astype)(dtype\[, copy, errors\]) | Cast a pandas object to a specified dtype `dtype`. |
| --- | --- |
| [`DataFrame.convert_dtypes`](api/pandas.DataFrame.convert_dtypes.md#pandas.DataFrame.convert_dtypes)(\[infer_objects, ...\]) | Convert columns to the best possible dtypes using dtypes supporting `pd.NA`. |
| [`DataFrame.infer_objects`](api/pandas.DataFrame.infer_objects.md#pandas.DataFrame.infer_objects)(\[copy\]) | Attempt to infer better dtypes for object columns. |
| [`DataFrame.copy`](api/pandas.DataFrame.copy.md#pandas.DataFrame.copy)(\[deep\]) | Make a copy of this object's indices and data. |
| [`DataFrame.bool`](api/pandas.DataFrame.bool.md#pandas.DataFrame.bool)() | (DEPRECATED) Return the bool of a single element Series or DataFrame. |
| [`DataFrame.to_numpy`](api/pandas.DataFrame.to_numpy.md#pandas.DataFrame.to_numpy)(\[dtype, copy, na_value\]) | Convert the DataFrame to a NumPy array. |

## Indexing, iteration

| [`DataFrame.head`](api/pandas.DataFrame.head.md#pandas.DataFrame.head)(\[n\]) | Return the first *n* rows. |
| --- | --- |
| [`DataFrame.at`](api/pandas.DataFrame.at.md#pandas.DataFrame.at) | Access a single value for a row/column label pair. |
| [`DataFrame.iat`](api/pandas.DataFrame.iat.md#pandas.DataFrame.iat) | Access a single value for a row/column pair by integer position. |
| [`DataFrame.loc`](api/pandas.DataFrame.loc.md#pandas.DataFrame.loc) | Access a group of rows and columns by label(s) or a boolean array. |
| [`DataFrame.iloc`](api/pandas.DataFrame.iloc.md#pandas.DataFrame.iloc) | (DEPRECATED) Purely integer-location based indexing for selection by position. |
| [`DataFrame.insert`](api/pandas.DataFrame.insert.md#pandas.DataFrame.insert)(loc, column, value\[, ...\]) | Insert column into DataFrame at specified location. |
| [`DataFrame.__iter__`](api/pandas.DataFrame.__iter__.md#pandas.DataFrame.__iter__)() | Iterate over info axis. |
| [`DataFrame.items`](api/pandas.DataFrame.items.md#pandas.DataFrame.items)() | Iterate over (column name, Series) pairs. |
| [`DataFrame.keys`](api/pandas.DataFrame.keys.md#pandas.DataFrame.keys)() | Get the 'info axis' (see Indexing for more). |
| [`DataFrame.iterrows`](api/pandas.DataFrame.iterrows.md#pandas.DataFrame.iterrows)() | Iterate over DataFrame rows as (index, Series) pairs. |
| [`DataFrame.itertuples`](api/pandas.DataFrame.itertuples.md#pandas.DataFrame.itertuples)(\[index, name\]) | Iterate over DataFrame rows as namedtuples. |
| [`DataFrame.pop`](api/pandas.DataFrame.pop.md#pandas.DataFrame.pop)(item) | Return item and drop from frame. |
| [`DataFrame.tail`](api/pandas.DataFrame.tail.md#pandas.DataFrame.tail)(\[n\]) | Return the last *n* rows. |
| [`DataFrame.xs`](api/pandas.DataFrame.xs.md#pandas.DataFrame.xs)(key\[, axis, level, drop_level\]) | Return cross-section from the Series/DataFrame. |
| [`DataFrame.get`](api/pandas.DataFrame.get.md#pandas.DataFrame.get)(key\[, default\]) | Get item from object for given key (ex​: DataFrame column). |
| [`DataFrame.isin`](api/pandas.DataFrame.isin.md#pandas.DataFrame.isin)(values) | Whether each element in the DataFrame is contained in values. |
| [`DataFrame.where`](api/pandas.DataFrame.where.md#pandas.DataFrame.where)(cond\[, other, inplace, ...\]) | Replace values where the condition is False. |
| [`DataFrame.mask`](api/pandas.DataFrame.mask.md#pandas.DataFrame.mask)(cond\[, other, inplace, axis, ...\]) | Replace values where the condition is True. |
| [`DataFrame.query`](api/pandas.DataFrame.query.md#pandas.DataFrame.query)(expr, \*\[, inplace\]) | Query the columns of a DataFrame with a boolean expression. |

For more information on `.at`, `.iat`, `.loc`, and `.iloc`, see the [indexing documentation](../user_guide/indexing.md#indexing).

## Binary operator functions

| [`DataFrame.__add__`](api/pandas.DataFrame.__add__.md#pandas.DataFrame.__add__)(other) | Get Addition of DataFrame and other, column-wise. |
| --- | --- |
| [`DataFrame.add`](api/pandas.DataFrame.add.md#pandas.DataFrame.add)(other\[, axis, level, fill_value\]) | Get Addition of dataframe and other, element-wise (binary operator *add*). |
| [`DataFrame.sub`](api/pandas.DataFrame.sub.md#pandas.DataFrame.sub)(other\[, axis, level, fill_value\]) | Get Subtraction of dataframe and other, element-wise (binary operator *sub*). |
| [`DataFrame.mul`](api/pandas.DataFrame.mul.md#pandas.DataFrame.mul)(other\[, axis, level, fill_value\]) | Get Multiplication of dataframe and other, element-wise (binary operator *mul*). |
| [`DataFrame.div`](api/pandas.DataFrame.div.md#pandas.DataFrame.div)(other\[, axis, level, fill_value\]) | Get Floating division of dataframe and other, element-wise (binary operator *truediv*). |
| [`DataFrame.truediv`](api/pandas.DataFrame.truediv.md#pandas.DataFrame.truediv)(other\[, axis, level, ...\]) | Get Floating division of dataframe and other, element-wise (binary operator *truediv*). |
| [`DataFrame.floordiv`](api/pandas.DataFrame.floordiv.md#pandas.DataFrame.floordiv)(other\[, axis, level, ...\]) | Get Integer division of dataframe and other, element-wise (binary operator *floordiv*). |
| [`DataFrame.mod`](api/pandas.DataFrame.mod.md#pandas.DataFrame.mod)(other\[, axis, level, fill_value\]) | Get Modulo of dataframe and other, element-wise (binary operator *mod*). |
| [`DataFrame.pow`](api/pandas.DataFrame.pow.md#pandas.DataFrame.pow)(other\[, axis, level, fill_value\]) | Get Exponential power of dataframe and other, element-wise (binary operator *pow*). |
| [`DataFrame.dot`](api/pandas.DataFrame.dot.md#pandas.DataFrame.dot)(other) | Compute the matrix multiplication between the DataFrame and other. |
| [`DataFrame.radd`](api/pandas.DataFrame.radd.md#pandas.DataFrame.radd)(other\[, axis, level, fill_value\]) | Get Addition of dataframe and other, element-wise (binary operator *radd*). |
| [`DataFrame.rsub`](api/pandas.DataFrame.rsub.md#pandas.DataFrame.rsub)(other\[, axis, level, fill_value\]) | Get Subtraction of dataframe and other, element-wise (binary operator *rsub*). |
| [`DataFrame.rmul`](api/pandas.DataFrame.rmul.md#pandas.DataFrame.rmul)(other\[, axis, level, fill_value\]) | Get Multiplication of dataframe and other, element-wise (binary operator *rmul*). |
| [`DataFrame.rdiv`](api/pandas.DataFrame.rdiv.md#pandas.DataFrame.rdiv)(other\[, axis, level, fill_value\]) | Get Floating division of dataframe and other, element-wise (binary operator *rtruediv*). |
| [`DataFrame.rtruediv`](api/pandas.DataFrame.rtruediv.md#pandas.DataFrame.rtruediv)(other\[, axis, level, ...\]) | Get Floating division of dataframe and other, element-wise (binary operator *rtruediv*). |
| [`DataFrame.rfloordiv`](api/pandas.DataFrame.rfloordiv.md#pandas.DataFrame.rfloordiv)(other\[, axis, level, ...\]) | Get Integer division of dataframe and other, element-wise (binary operator *rfloordiv*). |
| [`DataFrame.rmod`](api/pandas.DataFrame.rmod.md#pandas.DataFrame.rmod)(other\[, axis, level, fill_value\]) | Get Modulo of dataframe and other, element-wise (binary operator *rmod*). |
| [`DataFrame.rpow`](api/pandas.DataFrame.rpow.md#pandas.DataFrame.rpow)(other\[, axis, level, fill_value\]) | Get Exponential power of dataframe and other, element-wise (binary operator *rpow*). |
| [`DataFrame.lt`](api/pandas.DataFrame.lt.md#pandas.DataFrame.lt)(other\[, axis, level\]) | Get Less than of dataframe and other, element-wise (binary operator *lt*). |
| [`DataFrame.gt`](api/pandas.DataFrame.gt.md#pandas.DataFrame.gt)(other\[, axis, level\]) | Get Greater than of dataframe and other, element-wise (binary operator *gt*). |
| [`DataFrame.le`](api/pandas.DataFrame.le.md#pandas.DataFrame.le)(other\[, axis, level\]) | Get Less than or equal to of dataframe and other, element-wise (binary operator *le*). |
| [`DataFrame.ge`](api/pandas.DataFrame.ge.md#pandas.DataFrame.ge)(other\[, axis, level\]) | Get Greater than or equal to of dataframe and other, element-wise (binary operator *ge*). |
| [`DataFrame.ne`](api/pandas.DataFrame.ne.md#pandas.DataFrame.ne)(other\[, axis, level\]) | Get Not equal to of dataframe and other, element-wise (binary operator *ne*). |
| [`DataFrame.eq`](api/pandas.DataFrame.eq.md#pandas.DataFrame.eq)(other\[, axis, level\]) | Get Equal to of dataframe and other, element-wise (binary operator *eq*). |
| [`DataFrame.combine`](api/pandas.DataFrame.combine.md#pandas.DataFrame.combine)(other, func\[, fill_value, ...\]) | Perform column-wise combine with another DataFrame. |
| [`DataFrame.combine_first`](api/pandas.DataFrame.combine_first.md#pandas.DataFrame.combine_first)(other) | Update null elements with value in the same location in *other*. |

## Function application, GroupBy & window

| [`DataFrame.apply`](api/pandas.DataFrame.apply.md#pandas.DataFrame.apply)(func\[, axis, raw, ...\]) | Apply a function along an axis of the DataFrame. |
| --- | --- |
| [`DataFrame.map`](api/pandas.DataFrame.map.md#pandas.DataFrame.map)(func\[, na_action\]) | Apply a function to a Dataframe elementwise. |
| [`DataFrame.applymap`](api/pandas.DataFrame.applymap.md#pandas.DataFrame.applymap)(func\[, na_action\]) | (DEPRECATED) Apply a function to a Dataframe elementwise. |
| [`DataFrame.pipe`](api/pandas.DataFrame.pipe.md#pandas.DataFrame.pipe)(func, \*args, \*\*kwargs) | Apply chainable functions that expect Series or DataFrames. |
| [`DataFrame.agg`](api/pandas.DataFrame.agg.md#pandas.DataFrame.agg)(\[func, axis\]) | Aggregate using one or more operations over the specified axis. |
| [`DataFrame.aggregate`](api/pandas.DataFrame.aggregate.md#pandas.DataFrame.aggregate)(\[func, axis\]) | Aggregate using one or more operations over the specified axis. |
| [`DataFrame.transform`](api/pandas.DataFrame.transform.md#pandas.DataFrame.transform)(func\[, axis\]) | Call `func` on self producing a DataFrame with the same axis shape as self. |
| [`DataFrame.groupby`](api/pandas.DataFrame.groupby.md#pandas.DataFrame.groupby)(\[by, axis, level, ...\]) | Group DataFrame using a mapper or by a Series of columns. |
| [`DataFrame.rolling`](api/pandas.DataFrame.rolling.md#pandas.DataFrame.rolling)(window\[, min_periods, ...\]) | Provide rolling window calculations. |
| [`DataFrame.expanding`](api/pandas.DataFrame.expanding.md#pandas.DataFrame.expanding)(\[min_periods, axis, method\]) | Provide expanding window calculations. |
| [`DataFrame.ewm`](api/pandas.DataFrame.ewm.md#pandas.DataFrame.ewm)(\[com, span, halflife, alpha, ...\]) | Provide exponentially weighted (EW) calculations. |

## Computations / descriptive stats

| [`DataFrame.abs`](api/pandas.DataFrame.abs.md#pandas.DataFrame.abs)() | Return a Series/DataFrame with absolute numeric value of each element. |
| --- | --- |
| [`DataFrame.all`](api/pandas.DataFrame.all.md#pandas.DataFrame.all)(\[axis, bool_only, skipna\]) | Return whether all elements are True, potentially over an axis. |
| [`DataFrame.any`](api/pandas.DataFrame.any.md#pandas.DataFrame.any)(\*\[, axis, bool_only, skipna\]) | Return whether any element is True, potentially over an axis. |
| [`DataFrame.clip`](api/pandas.DataFrame.clip.md#pandas.DataFrame.clip)(\[lower, upper, axis, inplace\]) | Trim values at input threshold(s). |
| [`DataFrame.corr`](api/pandas.DataFrame.corr.md#pandas.DataFrame.corr)(\[method, min_periods, ...\]) | Compute pairwise correlation of columns, excluding NA/null values. |
| [`DataFrame.corrwith`](api/pandas.DataFrame.corrwith.md#pandas.DataFrame.corrwith)(other\[, axis, drop, ...\]) | Compute pairwise correlation. |
| [`DataFrame.count`](api/pandas.DataFrame.count.md#pandas.DataFrame.count)(\[axis, numeric_only\]) | Count non-NA cells for each column or row. |
| [`DataFrame.cov`](api/pandas.DataFrame.cov.md#pandas.DataFrame.cov)(\[min_periods, ddof, numeric_only\]) | Compute pairwise covariance of columns, excluding NA/null values. |
| [`DataFrame.cummax`](api/pandas.DataFrame.cummax.md#pandas.DataFrame.cummax)(\[axis, skipna\]) | Return cumulative maximum over a DataFrame or Series axis. |
| [`DataFrame.cummin`](api/pandas.DataFrame.cummin.md#pandas.DataFrame.cummin)(\[axis, skipna\]) | Return cumulative minimum over a DataFrame or Series axis. |
| [`DataFrame.cumprod`](api/pandas.DataFrame.cumprod.md#pandas.DataFrame.cumprod)(\[axis, skipna\]) | Return cumulative product over a DataFrame or Series axis. |
| [`DataFrame.cumsum`](api/pandas.DataFrame.cumsum.md#pandas.DataFrame.cumsum)(\[axis, skipna\]) | Return cumulative sum over a DataFrame or Series axis. |
| [`DataFrame.describe`](api/pandas.DataFrame.describe.md#pandas.DataFrame.describe)(\[percentiles, include, ...\]) | Generate descriptive statistics. |
| [`DataFrame.diff`](api/pandas.DataFrame.diff.md#pandas.DataFrame.diff)(\[periods, axis\]) | First discrete difference of element. |
| [`DataFrame.eval`](api/pandas.DataFrame.eval.md#pandas.DataFrame.eval)(expr, \*\[, inplace\]) | Evaluate a string describing operations on DataFrame columns. |
| [`DataFrame.kurt`](api/pandas.DataFrame.kurt.md#pandas.DataFrame.kurt)(\[axis, skipna, numeric_only\]) | Return unbiased kurtosis over requested axis. |
| [`DataFrame.kurtosis`](api/pandas.DataFrame.kurtosis.md#pandas.DataFrame.kurtosis)(\[axis, skipna, numeric_only\]) | Return unbiased kurtosis over requested axis. |
| [`DataFrame.max`](api/pandas.DataFrame.max.md#pandas.DataFrame.max)(\[axis, skipna, numeric_only\]) | Return the maximum of the values over the requested axis. |
| [`DataFrame.mean`](api/pandas.DataFrame.mean.md#pandas.DataFrame.mean)(\[axis, skipna, numeric_only\]) | Return the mean of the values over the requested axis. |
| [`DataFrame.median`](api/pandas.DataFrame.median.md#pandas.DataFrame.median)(\[axis, skipna, numeric_only\]) | Return the median of the values over the requested axis. |
| [`DataFrame.min`](api/pandas.DataFrame.min.md#pandas.DataFrame.min)(\[axis, skipna, numeric_only\]) | Return the minimum of the values over the requested axis. |
| [`DataFrame.mode`](api/pandas.DataFrame.mode.md#pandas.DataFrame.mode)(\[axis, numeric_only, dropna\]) | Get the mode(s) of each element along the selected axis. |
| [`DataFrame.pct_change`](api/pandas.DataFrame.pct_change.md#pandas.DataFrame.pct_change)(\[periods, fill_method, ...\]) | Fractional change between the current and a prior element. |
| [`DataFrame.prod`](api/pandas.DataFrame.prod.md#pandas.DataFrame.prod)(\[axis, skipna, numeric_only, ...\]) | Return the product of the values over the requested axis. |
| [`DataFrame.product`](api/pandas.DataFrame.product.md#pandas.DataFrame.product)(\[axis, skipna, ...\]) | Return the product of the values over the requested axis. |
| [`DataFrame.quantile`](api/pandas.DataFrame.quantile.md#pandas.DataFrame.quantile)(\[q, axis, numeric_only, ...\]) | Return values at the given quantile over requested axis. |
| [`DataFrame.rank`](api/pandas.DataFrame.rank.md#pandas.DataFrame.rank)(\[axis, method, numeric_only, ...\]) | Compute numerical data ranks (1 through n) along axis. |
| [`DataFrame.round`](api/pandas.DataFrame.round.md#pandas.DataFrame.round)(\[decimals\]) | Round a DataFrame to a variable number of decimal places. |
| [`DataFrame.sem`](api/pandas.DataFrame.sem.md#pandas.DataFrame.sem)(\[axis, skipna, ddof, numeric_only\]) | Return unbiased standard error of the mean over requested axis. |
| [`DataFrame.skew`](api/pandas.DataFrame.skew.md#pandas.DataFrame.skew)(\[axis, skipna, numeric_only\]) | Return unbiased skew over requested axis. |
| [`DataFrame.sum`](api/pandas.DataFrame.sum.md#pandas.DataFrame.sum)(\[axis, skipna, numeric_only, ...\]) | Return the sum of the values over the requested axis. |
| [`DataFrame.std`](api/pandas.DataFrame.std.md#pandas.DataFrame.std)(\[axis, skipna, ddof, numeric_only\]) | Return sample standard deviation over requested axis. |
| [`DataFrame.var`](api/pandas.DataFrame.var.md#pandas.DataFrame.var)(\[axis, skipna, ddof, numeric_only\]) | Return unbiased variance over requested axis. |
| [`DataFrame.nunique`](api/pandas.DataFrame.nunique.md#pandas.DataFrame.nunique)(\[axis, dropna\]) | Count number of distinct elements in specified axis. |
| [`DataFrame.value_counts`](api/pandas.DataFrame.value_counts.md#pandas.DataFrame.value_counts)(\[subset, normalize, ...\]) | Return a Series containing the frequency of each distinct row in the Dataframe. |

## Reindexing / selection / label manipulation

| [`DataFrame.add_prefix`](api/pandas.DataFrame.add_prefix.md#pandas.DataFrame.add_prefix)(prefix\[, axis\]) | Prefix labels with string *prefix*. |
| --- | --- |
| [`DataFrame.add_suffix`](api/pandas.DataFrame.add_suffix.md#pandas.DataFrame.add_suffix)(suffix\[, axis\]) | Suffix labels with string *suffix*. |
| [`DataFrame.align`](api/pandas.DataFrame.align.md#pandas.DataFrame.align)(other\[, join, axis, level, ...\]) | Align two objects on their axes with the specified join method. |
| [`DataFrame.at_time`](api/pandas.DataFrame.at_time.md#pandas.DataFrame.at_time)(time\[, asof, axis\]) | Select values at particular time of day (e.g., 9:30AM). |
| [`DataFrame.between_time`](api/pandas.DataFrame.between_time.md#pandas.DataFrame.between_time)(start_time, end_time) | Select values between particular times of the day (e.g., 9:00-9:30 AM). |
| [`DataFrame.drop`](api/pandas.DataFrame.drop.md#pandas.DataFrame.drop)(\[labels, axis, index, ...\]) | Drop specified labels from rows or columns. |
| [`DataFrame.drop_duplicates`](api/pandas.DataFrame.drop_duplicates.md#pandas.DataFrame.drop_duplicates)(\[subset, keep, ...\]) | Return DataFrame with duplicate rows removed. |
| [`DataFrame.duplicated`](api/pandas.DataFrame.duplicated.md#pandas.DataFrame.duplicated)(\[subset, keep\]) | Return boolean Series denoting duplicate rows. |
| [`DataFrame.equals`](api/pandas.DataFrame.equals.md#pandas.DataFrame.equals)(other) | Test whether two objects contain the same elements. |
| [`DataFrame.filter`](api/pandas.DataFrame.filter.md#pandas.DataFrame.filter)(\[items, like, regex, axis\]) | Subset the dataframe rows or columns according to the specified index labels. |
| [`DataFrame.first`](api/pandas.DataFrame.first.md#pandas.DataFrame.first)(offset) | (DEPRECATED) Select initial periods of time series data based on a date offset. |
| [`DataFrame.head`](api/pandas.DataFrame.head.md#pandas.DataFrame.head)(\[n\]) | Return the first *n* rows. |
| [`DataFrame.idxmax`](api/pandas.DataFrame.idxmax.md#pandas.DataFrame.idxmax)(\[axis, skipna, numeric_only\]) | Return index of first occurrence of maximum over requested axis. |
| [`DataFrame.idxmin`](api/pandas.DataFrame.idxmin.md#pandas.DataFrame.idxmin)(\[axis, skipna, numeric_only\]) | Return index of first occurrence of minimum over requested axis. |
| [`DataFrame.last`](api/pandas.DataFrame.last.md#pandas.DataFrame.last)(offset) | (DEPRECATED) Select final periods of time series data based on a date offset. |
| [`DataFrame.reindex`](api/pandas.DataFrame.reindex.md#pandas.DataFrame.reindex)(\[labels, index, columns, ...\]) | Conform DataFrame to new index with optional filling logic. |
| [`DataFrame.reindex_like`](api/pandas.DataFrame.reindex_like.md#pandas.DataFrame.reindex_like)(other\[, method, ...\]) | Return an object with matching indices as other object. |
| [`DataFrame.rename`](api/pandas.DataFrame.rename.md#pandas.DataFrame.rename)(\[mapper, index, columns, ...\]) | Rename columns or index labels. |
| [`DataFrame.rename_axis`](api/pandas.DataFrame.rename_axis.md#pandas.DataFrame.rename_axis)(\[mapper, index, ...\]) | Set the name of the axis for the index or columns. |
| [`DataFrame.reset_index`](api/pandas.DataFrame.reset_index.md#pandas.DataFrame.reset_index)(\[level, drop, ...\]) | Reset the index, or a level of it. |
| [`DataFrame.sample`](api/pandas.DataFrame.sample.md#pandas.DataFrame.sample)(\[n, frac, replace, ...\]) | Return a random sample of items from an axis of object. |
| [`DataFrame.set_axis`](api/pandas.DataFrame.set_axis.md#pandas.DataFrame.set_axis)(labels, \*\[, axis, copy\]) | Assign desired index to given axis. |
| [`DataFrame.set_index`](api/pandas.DataFrame.set_index.md#pandas.DataFrame.set_index)(keys, \*\[, drop, append, ...\]) | Set the DataFrame index using existing columns. |
| [`DataFrame.tail`](api/pandas.DataFrame.tail.md#pandas.DataFrame.tail)(\[n\]) | Return the last *n* rows. |
| [`DataFrame.take`](api/pandas.DataFrame.take.md#pandas.DataFrame.take)(indices\[, axis\]) | Return the elements in the given *positional* indices along an axis. |
| [`DataFrame.truncate`](api/pandas.DataFrame.truncate.md#pandas.DataFrame.truncate)(\[before, after, axis, copy\]) | Truncate a Series or DataFrame before and after some index value. |

## Missing data handling

| [`DataFrame.backfill`](api/pandas.DataFrame.backfill.md#pandas.DataFrame.backfill)(\*\[, axis, inplace, ...\]) | (DEPRECATED) Fill NA/NaN values by using the next valid observation to fill the gap. |
| --- | --- |
| [`DataFrame.bfill`](api/pandas.DataFrame.bfill.md#pandas.DataFrame.bfill)(\*\[, axis, inplace, limit, ...\]) | Fill NA/NaN values by using the next valid observation to fill the gap. |
| [`DataFrame.dropna`](api/pandas.DataFrame.dropna.md#pandas.DataFrame.dropna)(\*\[, axis, how, thresh, ...\]) | Remove missing values. |
| [`DataFrame.ffill`](api/pandas.DataFrame.ffill.md#pandas.DataFrame.ffill)(\*\[, axis, inplace, limit, ...\]) | Fill NA/NaN values by propagating the last valid observation to next valid. |
| [`DataFrame.fillna`](api/pandas.DataFrame.fillna.md#pandas.DataFrame.fillna)(\[value, method, axis, ...\]) | Fill NA/NaN values using the specified method. |
| [`DataFrame.interpolate`](api/pandas.DataFrame.interpolate.md#pandas.DataFrame.interpolate)(\[method, axis, limit, ...\]) | Fill NaN values using an interpolation method. |
| [`DataFrame.isna`](api/pandas.DataFrame.isna.md#pandas.DataFrame.isna)() | Detect missing values. |
| [`DataFrame.isnull`](api/pandas.DataFrame.isnull.md#pandas.DataFrame.isnull)() | DataFrame.isnull is an alias for DataFrame.isna. |
| [`DataFrame.notna`](api/pandas.DataFrame.notna.md#pandas.DataFrame.notna)() | Detect existing (non-missing) values. |
| [`DataFrame.notnull`](api/pandas.DataFrame.notnull.md#pandas.DataFrame.notnull)() | DataFrame.notnull is an alias for DataFrame.notna. |
| [`DataFrame.pad`](api/pandas.DataFrame.pad.md#pandas.DataFrame.pad)(\*\[, axis, inplace, limit, ...\]) | (DEPRECATED) Fill NA/NaN values by propagating the last valid observation to next valid. |
| [`DataFrame.replace`](api/pandas.DataFrame.replace.md#pandas.DataFrame.replace)(\[to_replace, value, ...\]) | Replace values given in *to_replace* with *value*. |

## Reshaping, sorting, transposing

| [`DataFrame.droplevel`](api/pandas.DataFrame.droplevel.md#pandas.DataFrame.droplevel)(level\[, axis\]) | Return Series/DataFrame with requested index / column level(s) removed. |
| --- | --- |
| [`DataFrame.pivot`](api/pandas.DataFrame.pivot.md#pandas.DataFrame.pivot)(\*, columns\[, index, values\]) | Return reshaped DataFrame organized by given index / column values. |
| [`DataFrame.pivot_table`](api/pandas.DataFrame.pivot_table.md#pandas.DataFrame.pivot_table)(\[values, index, ...\]) | Create a spreadsheet-style pivot table as a DataFrame. |
| [`DataFrame.reorder_levels`](api/pandas.DataFrame.reorder_levels.md#pandas.DataFrame.reorder_levels)(order\[, axis\]) | Rearrange index levels using input order. |
| [`DataFrame.sort_values`](api/pandas.DataFrame.sort_values.md#pandas.DataFrame.sort_values)(by, \*\[, axis, ...\]) | Sort by the values along either axis. |
| [`DataFrame.sort_index`](api/pandas.DataFrame.sort_index.md#pandas.DataFrame.sort_index)(\*\[, axis, level, ...\]) | Sort object by labels (along an axis). |
| [`DataFrame.nlargest`](api/pandas.DataFrame.nlargest.md#pandas.DataFrame.nlargest)(n, columns\[, keep\]) | Return the first *n* rows ordered by *columns* in descending order. |
| [`DataFrame.nsmallest`](api/pandas.DataFrame.nsmallest.md#pandas.DataFrame.nsmallest)(n, columns\[, keep\]) | Return the first *n* rows ordered by *columns* in ascending order. |
| [`DataFrame.swaplevel`](api/pandas.DataFrame.swaplevel.md#pandas.DataFrame.swaplevel)(\[i, j, axis\]) | Swap levels i and j in a [`MultiIndex`](api/pandas.MultiIndex.md#pandas.MultiIndex). |
| [`DataFrame.stack`](api/pandas.DataFrame.stack.md#pandas.DataFrame.stack)(\[level, dropna, sort, ...\]) | Stack the prescribed level(s) from columns to index. |
| [`DataFrame.unstack`](api/pandas.DataFrame.unstack.md#pandas.DataFrame.unstack)(\[level, fill_value, sort\]) | Pivot a level of the (necessarily hierarchical) index labels. |
| [`DataFrame.swapaxes`](api/pandas.DataFrame.swapaxes.md#pandas.DataFrame.swapaxes)(axis1, axis2\[, copy\]) | (DEPRECATED) Interchange axes and swap values axes appropriately. |
| [`DataFrame.melt`](api/pandas.DataFrame.melt.md#pandas.DataFrame.melt)(\[id_vars, value_vars, ...\]) | Unpivot a DataFrame from wide to long format, optionally leaving identifiers set. |
| [`DataFrame.explode`](api/pandas.DataFrame.explode.md#pandas.DataFrame.explode)(column\[, ignore_index\]) | Transform each element of a list-like to a row, replicating index values. |
| [`DataFrame.squeeze`](api/pandas.DataFrame.squeeze.md#pandas.DataFrame.squeeze)(\[axis\]) | Squeeze 1 dimensional axis objects into scalars. |
| [`DataFrame.to_xarray`](api/pandas.DataFrame.to_xarray.md#pandas.DataFrame.to_xarray)() | Return an xarray object from the pandas object. |
| [`DataFrame.T`](api/pandas.DataFrame.T.md#pandas.DataFrame.T) | The transpose of the DataFrame. |
| [`DataFrame.transpose`](api/pandas.DataFrame.transpose.md#pandas.DataFrame.transpose)(\*args\[, copy\]) | Transpose index and columns. |

## Combining / comparing / joining / merging

| [`DataFrame.assign`](api/pandas.DataFrame.assign.md#pandas.DataFrame.assign)(\*\*kwargs) | Assign new columns to a DataFrame. |
| --- | --- |
| [`DataFrame.compare`](api/pandas.DataFrame.compare.md#pandas.DataFrame.compare)(other\[, align_axis, ...\]) | Compare to another DataFrame and show the differences. |
| [`DataFrame.join`](api/pandas.DataFrame.join.md#pandas.DataFrame.join)(other\[, on, how, lsuffix, ...\]) | Join columns of another DataFrame. |
| [`DataFrame.merge`](api/pandas.DataFrame.merge.md#pandas.DataFrame.merge)(right\[, how, on, left_on, ...\]) | Merge DataFrame or named Series objects with a database-style join. |
| [`DataFrame.update`](api/pandas.DataFrame.update.md#pandas.DataFrame.update)(other\[, join, overwrite, ...\]) | Modify in place using non-NA values from another DataFrame. |

## Time Series-related

| [`DataFrame.asfreq`](api/pandas.DataFrame.asfreq.md#pandas.DataFrame.asfreq)(freq\[, method, how, ...\]) | Convert time series to specified frequency. |
| --- | --- |
| [`DataFrame.asof`](api/pandas.DataFrame.asof.md#pandas.DataFrame.asof)(where\[, subset\]) | Return the last row(s) without any NaNs before *where*. |
| [`DataFrame.shift`](api/pandas.DataFrame.shift.md#pandas.DataFrame.shift)(\[periods, freq, axis, ...\]) | Shift index by desired number of periods with an optional time *freq*. |
| [`DataFrame.first_valid_index`](api/pandas.DataFrame.first_valid_index.md#pandas.DataFrame.first_valid_index)() | Return index for first non-NA value or None, if no non-NA value is found. |
| [`DataFrame.last_valid_index`](api/pandas.DataFrame.last_valid_index.md#pandas.DataFrame.last_valid_index)() | Return index for last non-NA value or None, if no non-NA value is found. |
| [`DataFrame.resample`](api/pandas.DataFrame.resample.md#pandas.DataFrame.resample)(rule\[, axis, closed, ...\]) | Resample time-series data. |
| [`DataFrame.to_period`](api/pandas.DataFrame.to_period.md#pandas.DataFrame.to_period)(\[freq, axis, copy\]) | Convert DataFrame from DatetimeIndex to PeriodIndex. |
| [`DataFrame.to_timestamp`](api/pandas.DataFrame.to_timestamp.md#pandas.DataFrame.to_timestamp)(\[freq, how, axis, copy\]) | Cast to DatetimeIndex of timestamps, at *beginning* of period. |
| [`DataFrame.tz_convert`](api/pandas.DataFrame.tz_convert.md#pandas.DataFrame.tz_convert)(tz\[, axis, level, copy\]) | Convert tz-aware axis to target time zone. |
| [`DataFrame.tz_localize`](api/pandas.DataFrame.tz_localize.md#pandas.DataFrame.tz_localize)(tz\[, axis, level, ...\]) | Localize tz-naive index of a Series or DataFrame to target time zone. |

## Flags

Flags refer to attributes of the pandas object. Properties of the dataset (like the date is was recorded, the URL it was accessed from, etc.) should be stored in [`DataFrame.attrs`](api/pandas.DataFrame.attrs.md#pandas.DataFrame.attrs).

| [`Flags`](api/pandas.Flags.md#pandas.Flags)(obj, \*, allows_duplicate_labels) | Flags that apply to pandas objects. |
| --- | --- |

## Metadata

[`DataFrame.attrs`](api/pandas.DataFrame.attrs.md#pandas.DataFrame.attrs) is a dictionary for storing global metadata for this DataFrame.

> **Warning**
>
> `DataFrame.attrs` is considered experimental and may change without warning.

| [`DataFrame.attrs`](api/pandas.DataFrame.attrs.md#pandas.DataFrame.attrs) | Dictionary of global attributes of this dataset. |
| --- | --- |

## Plotting

`DataFrame.plot` is both a callable method and a namespace attribute for specific plotting methods of the form `DataFrame.plot.<kind>`.

| [`DataFrame.plot`](api/pandas.DataFrame.plot.md#pandas.DataFrame.plot)(\[x, y, kind, ax, ....\]) | DataFrame plotting accessor and method |
| --- | --- |

| [`DataFrame.plot.area`](api/pandas.DataFrame.plot.area.md#pandas.DataFrame.plot.area)(\[x, y, stacked\]) | Draw a stacked area plot. |
| --- | --- |
| [`DataFrame.plot.bar`](api/pandas.DataFrame.plot.bar.md#pandas.DataFrame.plot.bar)(\[x, y\]) | Vertical bar plot. |
| [`DataFrame.plot.barh`](api/pandas.DataFrame.plot.barh.md#pandas.DataFrame.plot.barh)(\[x, y\]) | Make a horizontal bar plot. |
| [`DataFrame.plot.box`](api/pandas.DataFrame.plot.box.md#pandas.DataFrame.plot.box)(\[by\]) | Make a box plot of the DataFrame columns. |
| [`DataFrame.plot.density`](api/pandas.DataFrame.plot.density.md#pandas.DataFrame.plot.density)(\[bw_method, ind\]) | Generate Kernel Density Estimate plot using Gaussian kernels. |
| [`DataFrame.plot.hexbin`](api/pandas.DataFrame.plot.hexbin.md#pandas.DataFrame.plot.hexbin)(x, y\[, C, ...\]) | Generate a hexagonal binning plot. |
| [`DataFrame.plot.hist`](api/pandas.DataFrame.plot.hist.md#pandas.DataFrame.plot.hist)(\[by, bins\]) | Draw one histogram of the DataFrame's columns. |
| [`DataFrame.plot.kde`](api/pandas.DataFrame.plot.kde.md#pandas.DataFrame.plot.kde)(\[bw_method, ind\]) | Generate Kernel Density Estimate plot using Gaussian kernels. |
| [`DataFrame.plot.line`](api/pandas.DataFrame.plot.line.md#pandas.DataFrame.plot.line)(\[x, y\]) | Plot Series or DataFrame as lines. |
| [`DataFrame.plot.pie`](api/pandas.DataFrame.plot.pie.md#pandas.DataFrame.plot.pie)(\*\*kwargs) | Generate a pie plot. |
| [`DataFrame.plot.scatter`](api/pandas.DataFrame.plot.scatter.md#pandas.DataFrame.plot.scatter)(x, y\[, s, c\]) | Create a scatter plot with varying marker point size and color. |

| [`DataFrame.boxplot`](api/pandas.DataFrame.boxplot.md#pandas.DataFrame.boxplot)(\[column, by, ax, ...\]) | Make a box plot from DataFrame columns. |
| --- | --- |
| [`DataFrame.hist`](api/pandas.DataFrame.hist.md#pandas.DataFrame.hist)(\[column, by, grid, ...\]) | Make a histogram of the DataFrame's columns. |

## Sparse accessor

Sparse-dtype specific methods and attributes are provided under the `DataFrame.sparse` accessor.

| [`DataFrame.sparse.density`](api/pandas.DataFrame.sparse.density.md#pandas.DataFrame.sparse.density) | Ratio of non-sparse points to total (dense) data points. |
| --- | --- |

| [`DataFrame.sparse.from_spmatrix`](api/pandas.DataFrame.sparse.from_spmatrix.md#pandas.DataFrame.sparse.from_spmatrix)(data\[, ...\]) | Create a new DataFrame from a scipy sparse matrix. |
| --- | --- |
| [`DataFrame.sparse.to_coo`](api/pandas.DataFrame.sparse.to_coo.md#pandas.DataFrame.sparse.to_coo)() | Return the contents of the frame as a sparse SciPy COO matrix. |
| [`DataFrame.sparse.to_dense`](api/pandas.DataFrame.sparse.to_dense.md#pandas.DataFrame.sparse.to_dense)() | Convert a DataFrame with sparse values to dense. |

## Serialization / IO / conversion

| [`DataFrame.from_dict`](api/pandas.DataFrame.from_dict.md#pandas.DataFrame.from_dict)(data\[, orient, dtype, ...\]) | Construct DataFrame from dict of array-like or dicts. |
| --- | --- |
| [`DataFrame.from_records`](api/pandas.DataFrame.from_records.md#pandas.DataFrame.from_records)(data\[, index, ...\]) | Convert structured or record ndarray to DataFrame. |
| [`DataFrame.to_orc`](api/pandas.DataFrame.to_orc.md#pandas.DataFrame.to_orc)(\[path, engine, index, ...\]) | Write a DataFrame to the ORC format. |
| [`DataFrame.to_parquet`](api/pandas.DataFrame.to_parquet.md#pandas.DataFrame.to_parquet)(\[path, engine, ...\]) | Write a DataFrame to the binary parquet format. |
| [`DataFrame.to_pickle`](api/pandas.DataFrame.to_pickle.md#pandas.DataFrame.to_pickle)(path, \*\[, compression, ...\]) | Pickle (serialize) object to file. |
| [`DataFrame.to_csv`](api/pandas.DataFrame.to_csv.md#pandas.DataFrame.to_csv)(\[path_or_buf, sep, na_rep, ...\]) | Write object to a comma-separated values (csv) file. |
| [`DataFrame.to_hdf`](api/pandas.DataFrame.to_hdf.md#pandas.DataFrame.to_hdf)(path_or_buf, \*, key\[, ...\]) | Write the contained data to an HDF5 file using HDFStore. |
| [`DataFrame.to_sql`](api/pandas.DataFrame.to_sql.md#pandas.DataFrame.to_sql)(name, con, \*\[, schema, ...\]) | Write records stored in a DataFrame to a SQL database. |
| [`DataFrame.to_dict`](api/pandas.DataFrame.to_dict.md#pandas.DataFrame.to_dict)(\[orient, into, index\]) | Convert the DataFrame to a dictionary. |
| [`DataFrame.to_excel`](api/pandas.DataFrame.to_excel.md#pandas.DataFrame.to_excel)(excel_writer, \*\[, ...\]) | Write object to an Excel sheet. |
| [`DataFrame.to_json`](api/pandas.DataFrame.to_json.md#pandas.DataFrame.to_json)(\[path_or_buf, orient, ...\]) | Convert the object to a JSON string. |
| [`DataFrame.to_html`](api/pandas.DataFrame.to_html.md#pandas.DataFrame.to_html)(\[buf, columns, col_space, ...\]) | Render a DataFrame as an HTML table. |
| [`DataFrame.to_feather`](api/pandas.DataFrame.to_feather.md#pandas.DataFrame.to_feather)(path, \*\*kwargs) | Write a DataFrame to the binary Feather format. |
| [`DataFrame.to_latex`](api/pandas.DataFrame.to_latex.md#pandas.DataFrame.to_latex)(\[buf, columns, header, ...\]) | Render object to a LaTeX tabular, longtable, or nested table. |
| [`DataFrame.to_stata`](api/pandas.DataFrame.to_stata.md#pandas.DataFrame.to_stata)(path, \*\[, convert_dates, ...\]) | Export DataFrame object to Stata dta format. |
| [`DataFrame.to_gbq`](api/pandas.DataFrame.to_gbq.md#pandas.DataFrame.to_gbq)(destination_table, \*\[, ...\]) | (DEPRECATED) Write a DataFrame to a Google BigQuery table. |
| [`DataFrame.to_records`](api/pandas.DataFrame.to_records.md#pandas.DataFrame.to_records)(\[index, column_dtypes, ...\]) | Convert DataFrame to a NumPy record array. |
| [`DataFrame.to_string`](api/pandas.DataFrame.to_string.md#pandas.DataFrame.to_string)(\[buf, columns, ...\]) | Render a DataFrame to a console-friendly tabular output. |
| [`DataFrame.to_clipboard`](api/pandas.DataFrame.to_clipboard.md#pandas.DataFrame.to_clipboard)(\*\[, excel, sep\]) | Copy object to the system clipboard. |
| [`DataFrame.to_markdown`](api/pandas.DataFrame.to_markdown.md#pandas.DataFrame.to_markdown)(\[buf, mode, index, ...\]) | Print DataFrame in Markdown-friendly format. |
| [`DataFrame.style`](api/pandas.DataFrame.style.md#pandas.DataFrame.style) | Returns a Styler object. |
| [`DataFrame.__dataframe__`](api/pandas.DataFrame.__dataframe__.md#pandas.DataFrame.__dataframe__)(\[nan_as_null, ...\]) | Return the dataframe interchange object implementing the interchange protocol. |
