[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series

# pandas.Series

## `class pandas.Series(data=None, index=None, dtype=None, name=None, copy=None, fastpath=<no_default>)`

One-dimensional ndarray with axis labels (including time series).

Labels need not be unique but must be a hashable type. The object supports both integer- and label-based indexing and provides a host of methods for performing operations involving the index. Statistical methods from ndarray have been overridden to automatically exclude missing data (currently represented as NaN).

Operations between Series (+, -, /, \*, \*\*) align values based on their associated index values– they need not be the same length. The result index will be the sorted union of the two indexes.

**Parameters:**

**data** : array-like, Iterable, dict, or scalar value

Contains data stored in Series. If data is a dict, argument order is maintained.

**index** : array-like or Index (1d)

Values must be hashable and have the same length as *data*. Non-unique index values are allowed. Will default to RangeIndex (0, 1, 2, …, n) if not provided. If data is dict-like and index is None, then the keys in the data are used as the index. If the index is not None, the resulting Series is reindexed with the index values.

**dtype** : str, numpy.dtype, or ExtensionDtype, optional

Data type for the output Series. If not specified, this will be inferred from *data*. See the [user guide](../../user_guide/basics.md#basics-dtypes) for more usages.

**name** : Hashable, default None

The name to give to the Series.

**copy** : bool, default False

Copy input data. Only affects Series or 1d ndarray input. See examples.

**Notes**

Please reference the [User Guide](../../user_guide/dsintro.md#basics-series) for more information.

**Examples**

Constructing Series from a dictionary with an Index specified

```python
>>> d = {'a': 1, 'b': 2, 'c': 3}
>>> ser = pd.Series(data=d, index=['a', 'b', 'c'])
>>> ser
a   1
b   2
c   3
dtype: int64
```

The keys of the dictionary match with the Index values, hence the Index values have no effect.

```python
>>> d = {'a': 1, 'b': 2, 'c': 3}
>>> ser = pd.Series(data=d, index=['x', 'y', 'z'])
>>> ser
x   NaN
y   NaN
z   NaN
dtype: float64
```

Note that the Index is first build with the keys from the dictionary. After this the Series is reindexed with the given Index values, hence we get all NaN as a result.

Constructing Series from a list with *copy=False*.

```python
>>> r = [1, 2]
>>> ser = pd.Series(r, copy=False)
>>> ser.iloc[0] = 999
>>> r
[1, 2]
>>> ser
0    999
1      2
dtype: int64
```

Due to input data type the Series has a *copy* of the original data even though *copy=False*, so the data is unchanged.

Constructing Series from a 1d ndarray with *copy=False*.

```python
>>> r = np.array([1, 2])
>>> ser = pd.Series(r, copy=False)
>>> ser.iloc[0] = 999
>>> r
array([999,   2])
>>> ser
0    999
1      2
dtype: int64
```

Due to input data type the Series has a *view* on the original data, so the data is changed as well.

**Attributes**

| [`T`](pandas.Series.T.md#pandas.Series.T) | Return the transpose, which is by definition self. |
| --- | --- |
| [`array`](pandas.Series.array.md#pandas.Series.array) | The ExtensionArray of the data backing this Series or Index. |
| [`at`](pandas.Series.at.md#pandas.Series.at) | Access a single value for a row/column label pair. |
| [`attrs`](pandas.Series.attrs.md#pandas.Series.attrs) | Dictionary of global attributes of this dataset. |
| `axes` | Return a list of the row axis labels. |
| [`dtype`](pandas.Series.dtype.md#pandas.Series.dtype) | Return the dtype object of the underlying data. |
| [`dtypes`](pandas.Series.dtypes.md#pandas.Series.dtypes) | Return the dtype object of the underlying data. |
| [`empty`](pandas.Series.empty.md#pandas.Series.empty) | Indicator whether Series/DataFrame is empty. |
| [`flags`](pandas.Series.flags.md#pandas.Series.flags) | Get the properties associated with this pandas object. |
| [`hasnans`](pandas.Series.hasnans.md#pandas.Series.hasnans) | Return True if there are any NaNs. |
| [`iat`](pandas.Series.iat.md#pandas.Series.iat) | Access a single value for a row/column pair by integer position. |
| [`iloc`](pandas.Series.iloc.md#pandas.Series.iloc) | (DEPRECATED) Purely integer-location based indexing for selection by position. |
| [`index`](pandas.Series.index.md#pandas.Series.index) | The index (axis labels) of the Series. |
| [`is_monotonic_decreasing`](pandas.Series.is_monotonic_decreasing.md#pandas.Series.is_monotonic_decreasing) | Return boolean if values in the object are monotonically decreasing. |
| [`is_monotonic_increasing`](pandas.Series.is_monotonic_increasing.md#pandas.Series.is_monotonic_increasing) | Return boolean if values in the object are monotonically increasing. |
| [`is_unique`](pandas.Series.is_unique.md#pandas.Series.is_unique) | Return boolean if values in the object are unique. |
| [`loc`](pandas.Series.loc.md#pandas.Series.loc) | Access a group of rows and columns by label(s) or a boolean array. |
| [`name`](pandas.Series.name.md#pandas.Series.name) | Return the name of the Series. |
| [`nbytes`](pandas.Series.nbytes.md#pandas.Series.nbytes) | Return the number of bytes in the underlying data. |
| [`ndim`](pandas.Series.ndim.md#pandas.Series.ndim) | Number of dimensions of the underlying data, by definition 1. |
| [`shape`](pandas.Series.shape.md#pandas.Series.shape) | Return a tuple of the shape of the underlying data. |
| [`size`](pandas.Series.size.md#pandas.Series.size) | Return the number of elements in the underlying data. |
| [`values`](pandas.Series.values.md#pandas.Series.values) | Return Series as ndarray or ndarray-like depending on the dtype. |

**Methods**

| [`abs`](pandas.Series.abs.md#pandas.Series.abs)() | Return a Series/DataFrame with absolute numeric value of each element. |
| --- | --- |
| [`add`](pandas.Series.add.md#pandas.Series.add)(other\[, level, fill_value, axis\]) | Return Addition of series and other, element-wise (binary operator *add*). |
| [`add_prefix`](pandas.Series.add_prefix.md#pandas.Series.add_prefix)(prefix\[, axis\]) | Prefix labels with string *prefix*. |
| [`add_suffix`](pandas.Series.add_suffix.md#pandas.Series.add_suffix)(suffix\[, axis\]) | Suffix labels with string *suffix*. |
| [`agg`](pandas.Series.agg.md#pandas.Series.agg)(\[func, axis\]) | Aggregate using one or more operations over the specified axis. |
| [`aggregate`](pandas.Series.aggregate.md#pandas.Series.aggregate)(\[func, axis\]) | Aggregate using one or more operations over the specified axis. |
| [`align`](pandas.Series.align.md#pandas.Series.align)(other\[, join, axis, level, copy, ...\]) | Align two objects on their axes with the specified join method. |
| [`all`](pandas.Series.all.md#pandas.Series.all)(\[axis, bool_only, skipna\]) | Return whether all elements are True, potentially over an axis. |
| [`any`](pandas.Series.any.md#pandas.Series.any)(\*\[, axis, bool_only, skipna\]) | Return whether any element is True, potentially over an axis. |
| [`apply`](pandas.Series.apply.md#pandas.Series.apply)(func\[, convert_dtype, args, by_row\]) | Invoke function on values of Series. |
| [`argmax`](pandas.Series.argmax.md#pandas.Series.argmax)(\[axis, skipna\]) | Return int position of the largest value in the Series. |
| [`argmin`](pandas.Series.argmin.md#pandas.Series.argmin)(\[axis, skipna\]) | Return int position of the smallest value in the Series. |
| [`argsort`](pandas.Series.argsort.md#pandas.Series.argsort)(\[axis, kind, order, stable\]) | Return the integer indices that would sort the Series values. |
| [`asfreq`](pandas.Series.asfreq.md#pandas.Series.asfreq)(freq\[, method, how, normalize, ...\]) | Convert time series to specified frequency. |
| [`asof`](pandas.Series.asof.md#pandas.Series.asof)(where\[, subset\]) | Return the last row(s) without any NaNs before *where*. |
| [`astype`](pandas.Series.astype.md#pandas.Series.astype)(dtype\[, copy, errors\]) | Cast a pandas object to a specified dtype `dtype`. |
| [`at_time`](pandas.Series.at_time.md#pandas.Series.at_time)(time\[, asof, axis\]) | Select values at particular time of day (e.g., 9:30AM). |
| [`autocorr`](pandas.Series.autocorr.md#pandas.Series.autocorr)(\[lag\]) | Compute the lag-N autocorrelation. |
| [`backfill`](pandas.Series.backfill.md#pandas.Series.backfill)(\*\[, axis, inplace, limit, downcast\]) | (DEPRECATED) Fill NA/NaN values by using the next valid observation to fill the gap. |
| [`between`](pandas.Series.between.md#pandas.Series.between)(left, right\[, inclusive\]) | Return boolean Series equivalent to left <= series <= right. |
| [`between_time`](pandas.Series.between_time.md#pandas.Series.between_time)(start_time, end_time\[, ...\]) | Select values between particular times of the day (e.g., 9:00-9:30 AM). |
| [`bfill`](pandas.Series.bfill.md#pandas.Series.bfill)(\*\[, axis, inplace, limit, limit_area, ...\]) | Fill NA/NaN values by using the next valid observation to fill the gap. |
| [`bool`](pandas.Series.bool.md#pandas.Series.bool)() | (DEPRECATED) Return the bool of a single element Series or DataFrame. |
| [`case_when`](pandas.Series.case_when.md#pandas.Series.case_when)(caselist) | Replace values where the conditions are True. |
| [`clip`](pandas.Series.clip.md#pandas.Series.clip)(\[lower, upper, axis, inplace\]) | Trim values at input threshold(s). |
| [`combine`](pandas.Series.combine.md#pandas.Series.combine)(other, func\[, fill_value\]) | Combine the Series with a Series or scalar according to *func*. |
| [`combine_first`](pandas.Series.combine_first.md#pandas.Series.combine_first)(other) | Update null elements with value in the same location in 'other'. |
| [`compare`](pandas.Series.compare.md#pandas.Series.compare)(other\[, align_axis, keep_shape, ...\]) | Compare to another Series and show the differences. |
| [`convert_dtypes`](pandas.Series.convert_dtypes.md#pandas.Series.convert_dtypes)(\[infer_objects, ...\]) | Convert columns to the best possible dtypes using dtypes supporting `pd.NA`. |
| [`copy`](pandas.Series.copy.md#pandas.Series.copy)(\[deep\]) | Make a copy of this object's indices and data. |
| [`corr`](pandas.Series.corr.md#pandas.Series.corr)(other\[, method, min_periods\]) | Compute correlation with *other* Series, excluding missing values. |
| [`count`](pandas.Series.count.md#pandas.Series.count)() | Return number of non-NA/null observations in the Series. |
| [`cov`](pandas.Series.cov.md#pandas.Series.cov)(other\[, min_periods, ddof\]) | Compute covariance with Series, excluding missing values. |
| [`cummax`](pandas.Series.cummax.md#pandas.Series.cummax)(\[axis, skipna\]) | Return cumulative maximum over a DataFrame or Series axis. |
| [`cummin`](pandas.Series.cummin.md#pandas.Series.cummin)(\[axis, skipna\]) | Return cumulative minimum over a DataFrame or Series axis. |
| [`cumprod`](pandas.Series.cumprod.md#pandas.Series.cumprod)(\[axis, skipna\]) | Return cumulative product over a DataFrame or Series axis. |
| [`cumsum`](pandas.Series.cumsum.md#pandas.Series.cumsum)(\[axis, skipna\]) | Return cumulative sum over a DataFrame or Series axis. |
| [`describe`](pandas.Series.describe.md#pandas.Series.describe)(\[percentiles, include, exclude\]) | Generate descriptive statistics. |
| [`diff`](pandas.Series.diff.md#pandas.Series.diff)(\[periods\]) | First discrete difference of element. |
| [`div`](pandas.Series.div.md#pandas.Series.div)(other\[, level, fill_value, axis\]) | Return Floating division of series and other, element-wise (binary operator *truediv*). |
| `divide`(other\[, level, fill_value, axis\]) | Return Floating division of series and other, element-wise (binary operator *truediv*). |
| `divmod`(other\[, level, fill_value, axis\]) | Return Integer division and modulo of series and other, element-wise (binary operator *divmod*). |
| [`dot`](pandas.Series.dot.md#pandas.Series.dot)(other) | Compute the dot product between the Series and the columns of other. |
| [`drop`](pandas.Series.drop.md#pandas.Series.drop)(\[labels, axis, index, columns, level, ...\]) | Return Series with specified index labels removed. |
| [`drop_duplicates`](pandas.Series.drop_duplicates.md#pandas.Series.drop_duplicates)(\*\[, keep, inplace, ignore_index\]) | Return Series with duplicate values removed. |
| [`droplevel`](pandas.Series.droplevel.md#pandas.Series.droplevel)(level\[, axis\]) | Return Series/DataFrame with requested index / column level(s) removed. |
| [`dropna`](pandas.Series.dropna.md#pandas.Series.dropna)(\*\[, axis, inplace, how, ignore_index\]) | Return a new Series with missing values removed. |
| [`duplicated`](pandas.Series.duplicated.md#pandas.Series.duplicated)(\[keep\]) | Indicate duplicate Series values. |
| [`eq`](pandas.Series.eq.md#pandas.Series.eq)(other\[, level, fill_value, axis\]) | Return Equal to of series and other, element-wise (binary operator *eq*). |
| [`equals`](pandas.Series.equals.md#pandas.Series.equals)(other) | Test whether two objects contain the same elements. |
| [`ewm`](pandas.Series.ewm.md#pandas.Series.ewm)(\[com, span, halflife, alpha, ...\]) | Provide exponentially weighted (EW) calculations. |
| [`expanding`](pandas.Series.expanding.md#pandas.Series.expanding)(\[min_periods, axis, method\]) | Provide expanding window calculations. |
| [`explode`](pandas.Series.explode.md#pandas.Series.explode)(\[ignore_index\]) | Transform each element of a list-like to a row. |
| [`factorize`](pandas.Series.factorize.md#pandas.Series.factorize)(\[sort, use_na_sentinel\]) | Encode the object as an enumerated type or categorical variable. |
| [`ffill`](pandas.Series.ffill.md#pandas.Series.ffill)(\*\[, axis, inplace, limit, limit_area, ...\]) | Fill NA/NaN values by propagating the last valid observation to next valid. |
| [`fillna`](pandas.Series.fillna.md#pandas.Series.fillna)(\[value, method, axis, inplace, ...\]) | Fill NA/NaN values using the specified method. |
| [`filter`](pandas.Series.filter.md#pandas.Series.filter)(\[items, like, regex, axis\]) | Subset the dataframe rows or columns according to the specified index labels. |
| [`first`](pandas.Series.first.md#pandas.Series.first)(offset) | (DEPRECATED) Select initial periods of time series data based on a date offset. |
| [`first_valid_index`](pandas.Series.first_valid_index.md#pandas.Series.first_valid_index)() | Return index for first non-NA value or None, if no non-NA value is found. |
| [`floordiv`](pandas.Series.floordiv.md#pandas.Series.floordiv)(other\[, level, fill_value, axis\]) | Return Integer division of series and other, element-wise (binary operator *floordiv*). |
| [`ge`](pandas.Series.ge.md#pandas.Series.ge)(other\[, level, fill_value, axis\]) | Return Greater than or equal to of series and other, element-wise (binary operator *ge*). |
| [`get`](pandas.Series.get.md#pandas.Series.get)(key\[, default\]) | Get item from object for given key (ex​: DataFrame column). |
| [`groupby`](pandas.Series.groupby.md#pandas.Series.groupby)(\[by, axis, level, as_index, sort, ...\]) | Group Series using a mapper or by a Series of columns. |
| [`gt`](pandas.Series.gt.md#pandas.Series.gt)(other\[, level, fill_value, axis\]) | Return Greater than of series and other, element-wise (binary operator *gt*). |
| [`head`](pandas.Series.head.md#pandas.Series.head)(\[n\]) | Return the first *n* rows. |
| [`hist`](pandas.Series.hist.md#pandas.Series.hist)(\[by, ax, grid, xlabelsize, xrot, ...\]) | Draw histogram of the input series using matplotlib. |
| [`idxmax`](pandas.Series.idxmax.md#pandas.Series.idxmax)(\[axis, skipna\]) | Return the row label of the maximum value. |
| [`idxmin`](pandas.Series.idxmin.md#pandas.Series.idxmin)(\[axis, skipna\]) | Return the row label of the minimum value. |
| [`infer_objects`](pandas.Series.infer_objects.md#pandas.Series.infer_objects)(\[copy\]) | Attempt to infer better dtypes for object columns. |
| `info`(\[verbose, buf, max_cols, memory_usage, ...\]) | Print a concise summary of a Series. |
| [`interpolate`](pandas.Series.interpolate.md#pandas.Series.interpolate)(\[method, axis, limit, inplace, ...\]) | Fill NaN values using an interpolation method. |
| [`isin`](pandas.Series.isin.md#pandas.Series.isin)(values) | Whether elements in Series are contained in *values*. |
| [`isna`](pandas.Series.isna.md#pandas.Series.isna)() | Detect missing values. |
| [`isnull`](pandas.Series.isnull.md#pandas.Series.isnull)() | Series.isnull is an alias for Series.isna. |
| [`item`](pandas.Series.item.md#pandas.Series.item)() | Return the first element of the underlying data as a Python scalar. |
| [`items`](pandas.Series.items.md#pandas.Series.items)() | Lazily iterate over (index, value) tuples. |
| [`keys`](pandas.Series.keys.md#pandas.Series.keys)() | Return alias for index. |
| [`kurt`](pandas.Series.kurt.md#pandas.Series.kurt)(\[axis, skipna, numeric_only\]) | Return unbiased kurtosis over requested axis. |
| [`kurtosis`](pandas.Series.kurtosis.md#pandas.Series.kurtosis)(\[axis, skipna, numeric_only\]) | Return unbiased kurtosis over requested axis. |
| [`last`](pandas.Series.last.md#pandas.Series.last)(offset) | (DEPRECATED) Select final periods of time series data based on a date offset. |
| [`last_valid_index`](pandas.Series.last_valid_index.md#pandas.Series.last_valid_index)() | Return index for last non-NA value or None, if no non-NA value is found. |
| [`le`](pandas.Series.le.md#pandas.Series.le)(other\[, level, fill_value, axis\]) | Return Less than or equal to of series and other, element-wise (binary operator *le*). |
| [`lt`](pandas.Series.lt.md#pandas.Series.lt)(other\[, level, fill_value, axis\]) | Return Less than of series and other, element-wise (binary operator *lt*). |
| [`map`](pandas.Series.map.md#pandas.Series.map)(arg\[, na_action\]) | Map values of Series according to an input mapping or function. |
| [`mask`](pandas.Series.mask.md#pandas.Series.mask)(cond\[, other, inplace, axis, level\]) | Replace values where the condition is True. |
| [`max`](pandas.Series.max.md#pandas.Series.max)(\[axis, skipna, numeric_only\]) | Return the maximum of the values over the requested axis. |
| [`mean`](pandas.Series.mean.md#pandas.Series.mean)(\[axis, skipna, numeric_only\]) | Return the mean of the values over the requested axis. |
| [`median`](pandas.Series.median.md#pandas.Series.median)(\[axis, skipna, numeric_only\]) | Return the median of the values over the requested axis. |
| [`memory_usage`](pandas.Series.memory_usage.md#pandas.Series.memory_usage)(\[index, deep\]) | Return the memory usage of the Series. |
| [`min`](pandas.Series.min.md#pandas.Series.min)(\[axis, skipna, numeric_only\]) | Return the minimum of the values over the requested axis. |
| [`mod`](pandas.Series.mod.md#pandas.Series.mod)(other\[, level, fill_value, axis\]) | Return Modulo of series and other, element-wise (binary operator *mod*). |
| [`mode`](pandas.Series.mode.md#pandas.Series.mode)(\[dropna\]) | Return the mode(s) of the Series. |
| [`mul`](pandas.Series.mul.md#pandas.Series.mul)(other\[, level, fill_value, axis\]) | Return Multiplication of series and other, element-wise (binary operator *mul*). |
| `multiply`(other\[, level, fill_value, axis\]) | Return Multiplication of series and other, element-wise (binary operator *mul*). |
| [`ne`](pandas.Series.ne.md#pandas.Series.ne)(other\[, level, fill_value, axis\]) | Return Not equal to of series and other, element-wise (binary operator *ne*). |
| [`nlargest`](pandas.Series.nlargest.md#pandas.Series.nlargest)(\[n, keep\]) | Return the largest *n* elements. |
| [`notna`](pandas.Series.notna.md#pandas.Series.notna)() | Detect existing (non-missing) values. |
| [`notnull`](pandas.Series.notnull.md#pandas.Series.notnull)() | Series.notnull is an alias for Series.notna. |
| [`nsmallest`](pandas.Series.nsmallest.md#pandas.Series.nsmallest)(\[n, keep\]) | Return the smallest *n* elements. |
| [`nunique`](pandas.Series.nunique.md#pandas.Series.nunique)(\[dropna\]) | Return number of unique elements in the object. |
| [`pad`](pandas.Series.pad.md#pandas.Series.pad)(\*\[, axis, inplace, limit, downcast\]) | (DEPRECATED) Fill NA/NaN values by propagating the last valid observation to next valid. |
| [`pct_change`](pandas.Series.pct_change.md#pandas.Series.pct_change)(\[periods, fill_method, limit, freq\]) | Fractional change between the current and a prior element. |
| [`pipe`](pandas.Series.pipe.md#pandas.Series.pipe)(func, \*args, \*\*kwargs) | Apply chainable functions that expect Series or DataFrames. |
| [`pop`](pandas.Series.pop.md#pandas.Series.pop)(item) | Return item and drops from series. |
| [`pow`](pandas.Series.pow.md#pandas.Series.pow)(other\[, level, fill_value, axis\]) | Return Exponential power of series and other, element-wise (binary operator *pow*). |
| [`prod`](pandas.Series.prod.md#pandas.Series.prod)(\[axis, skipna, numeric_only, min_count\]) | Return the product of the values over the requested axis. |
| [`product`](pandas.Series.product.md#pandas.Series.product)(\[axis, skipna, numeric_only, min_count\]) | Return the product of the values over the requested axis. |
| [`quantile`](pandas.Series.quantile.md#pandas.Series.quantile)(\[q, interpolation\]) | Return value at the given quantile. |
| [`radd`](pandas.Series.radd.md#pandas.Series.radd)(other\[, level, fill_value, axis\]) | Return Addition of series and other, element-wise (binary operator *radd*). |
| [`rank`](pandas.Series.rank.md#pandas.Series.rank)(\[axis, method, numeric_only, ...\]) | Compute numerical data ranks (1 through n) along axis. |
| [`ravel`](pandas.Series.ravel.md#pandas.Series.ravel)(\[order\]) | (DEPRECATED) Return the flattened underlying data as an ndarray or ExtensionArray. |
| [`rdiv`](pandas.Series.rdiv.md#pandas.Series.rdiv)(other\[, level, fill_value, axis\]) | Return Floating division of series and other, element-wise (binary operator *rtruediv*). |
| `rdivmod`(other\[, level, fill_value, axis\]) | Return Integer division and modulo of series and other, element-wise (binary operator *rdivmod*). |
| [`reindex`](pandas.Series.reindex.md#pandas.Series.reindex)(\[index, axis, method, copy, level, ...\]) | Conform Series to new index with optional filling logic. |
| [`reindex_like`](pandas.Series.reindex_like.md#pandas.Series.reindex_like)(other\[, method, copy, limit, ...\]) | Return an object with matching indices as other object. |
| [`rename`](pandas.Series.rename.md#pandas.Series.rename)(\[index, axis, copy, inplace, level, ...\]) | Alter Series index labels or name. |
| [`rename_axis`](pandas.Series.rename_axis.md#pandas.Series.rename_axis)(\[mapper, index, axis, copy, inplace\]) | Set the name of the axis for the index or columns. |
| [`reorder_levels`](pandas.Series.reorder_levels.md#pandas.Series.reorder_levels)(order) | Rearrange index levels using input order. |
| [`repeat`](pandas.Series.repeat.md#pandas.Series.repeat)(repeats\[, axis\]) | Repeat elements of a Series. |
| [`replace`](pandas.Series.replace.md#pandas.Series.replace)(\[to_replace, value, inplace, limit, ...\]) | Replace values given in *to_replace* with *value*. |
| [`resample`](pandas.Series.resample.md#pandas.Series.resample)(rule\[, axis, closed, label, ...\]) | Resample time-series data. |
| [`reset_index`](pandas.Series.reset_index.md#pandas.Series.reset_index)(\[level, drop, name, inplace, ...\]) | Generate a new DataFrame or Series with the index reset. |
| [`rfloordiv`](pandas.Series.rfloordiv.md#pandas.Series.rfloordiv)(other\[, level, fill_value, axis\]) | Return Integer division of series and other, element-wise (binary operator *rfloordiv*). |
| [`rmod`](pandas.Series.rmod.md#pandas.Series.rmod)(other\[, level, fill_value, axis\]) | Return Modulo of series and other, element-wise (binary operator *rmod*). |
| [`rmul`](pandas.Series.rmul.md#pandas.Series.rmul)(other\[, level, fill_value, axis\]) | Return Multiplication of series and other, element-wise (binary operator *rmul*). |
| [`rolling`](pandas.Series.rolling.md#pandas.Series.rolling)(window\[, min_periods, center, ...\]) | Provide rolling window calculations. |
| [`round`](pandas.Series.round.md#pandas.Series.round)(\[decimals\]) | Round each value in a Series to the given number of decimals. |
| [`rpow`](pandas.Series.rpow.md#pandas.Series.rpow)(other\[, level, fill_value, axis\]) | Return Exponential power of series and other, element-wise (binary operator *rpow*). |
| [`rsub`](pandas.Series.rsub.md#pandas.Series.rsub)(other\[, level, fill_value, axis\]) | Return Subtraction of series and other, element-wise (binary operator *rsub*). |
| [`rtruediv`](pandas.Series.rtruediv.md#pandas.Series.rtruediv)(other\[, level, fill_value, axis\]) | Return Floating division of series and other, element-wise (binary operator *rtruediv*). |
| [`sample`](pandas.Series.sample.md#pandas.Series.sample)(\[n, frac, replace, weights, ...\]) | Return a random sample of items from an axis of object. |
| [`searchsorted`](pandas.Series.searchsorted.md#pandas.Series.searchsorted)(value\[, side, sorter\]) | Find indices where elements should be inserted to maintain order. |
| [`sem`](pandas.Series.sem.md#pandas.Series.sem)(\[axis, skipna, ddof, numeric_only\]) | Return unbiased standard error of the mean over requested axis. |
| [`set_axis`](pandas.Series.set_axis.md#pandas.Series.set_axis)(labels, \*\[, axis, copy\]) | Assign desired index to given axis. |
| [`set_flags`](pandas.Series.set_flags.md#pandas.Series.set_flags)(\*\[, copy, allows_duplicate_labels\]) | Return a new object with updated flags. |
| [`shift`](pandas.Series.shift.md#pandas.Series.shift)(\[periods, freq, axis, fill_value, suffix\]) | Shift index by desired number of periods with an optional time *freq*. |
| [`skew`](pandas.Series.skew.md#pandas.Series.skew)(\[axis, skipna, numeric_only\]) | Return unbiased skew over requested axis. |
| [`sort_index`](pandas.Series.sort_index.md#pandas.Series.sort_index)(\*\[, axis, level, ascending, ...\]) | Sort Series by index labels. |
| [`sort_values`](pandas.Series.sort_values.md#pandas.Series.sort_values)(\*\[, axis, ascending, inplace, ...\]) | Sort by the values. |
| [`squeeze`](pandas.Series.squeeze.md#pandas.Series.squeeze)(\[axis\]) | Squeeze 1 dimensional axis objects into scalars. |
| [`std`](pandas.Series.std.md#pandas.Series.std)(\[axis, skipna, ddof, numeric_only\]) | Return sample standard deviation over requested axis. |
| [`sub`](pandas.Series.sub.md#pandas.Series.sub)(other\[, level, fill_value, axis\]) | Return Subtraction of series and other, element-wise (binary operator *sub*). |
| `subtract`(other\[, level, fill_value, axis\]) | Return Subtraction of series and other, element-wise (binary operator *sub*). |
| [`sum`](pandas.Series.sum.md#pandas.Series.sum)(\[axis, skipna, numeric_only, min_count\]) | Return the sum of the values over the requested axis. |
| `swapaxes`(axis1, axis2\[, copy\]) | (DEPRECATED) Interchange axes and swap values axes appropriately. |
| [`swaplevel`](pandas.Series.swaplevel.md#pandas.Series.swaplevel)(\[i, j, copy\]) | Swap levels i and j in a [`MultiIndex`](pandas.MultiIndex.md#pandas.MultiIndex). |
| [`tail`](pandas.Series.tail.md#pandas.Series.tail)(\[n\]) | Return the last *n* rows. |
| [`take`](pandas.Series.take.md#pandas.Series.take)(indices\[, axis\]) | Return the elements in the given *positional* indices along an axis. |
| [`to_clipboard`](pandas.Series.to_clipboard.md#pandas.Series.to_clipboard)(\*\[, excel, sep\]) | Copy object to the system clipboard. |
| [`to_csv`](pandas.Series.to_csv.md#pandas.Series.to_csv)(\[path_or_buf, sep, na_rep, ...\]) | Write object to a comma-separated values (csv) file. |
| [`to_dict`](pandas.Series.to_dict.md#pandas.Series.to_dict)(\*\[, into\]) | Convert Series to {label -> value} dict or dict-like object. |
| [`to_excel`](pandas.Series.to_excel.md#pandas.Series.to_excel)(excel_writer, \*\[, sheet_name, ...\]) | Write object to an Excel sheet. |
| [`to_frame`](pandas.Series.to_frame.md#pandas.Series.to_frame)(\[name\]) | Convert Series to DataFrame. |
| [`to_hdf`](pandas.Series.to_hdf.md#pandas.Series.to_hdf)(path_or_buf, \*, key\[, mode, ...\]) | Write the contained data to an HDF5 file using HDFStore. |
| [`to_json`](pandas.Series.to_json.md#pandas.Series.to_json)(\[path_or_buf, orient, date_format, ...\]) | Convert the object to a JSON string. |
| [`to_latex`](pandas.Series.to_latex.md#pandas.Series.to_latex)(\[buf, columns, header, index, ...\]) | Render object to a LaTeX tabular, longtable, or nested table. |
| [`to_list`](pandas.Series.to_list.md#pandas.Series.to_list)() | Return a list of the values. |
| [`to_markdown`](pandas.Series.to_markdown.md#pandas.Series.to_markdown)(\[buf, mode, index, storage_options\]) | Print Series in Markdown-friendly format. |
| [`to_numpy`](pandas.Series.to_numpy.md#pandas.Series.to_numpy)(\[dtype, copy, na_value\]) | A NumPy ndarray representing the values in this Series or Index. |
| [`to_period`](pandas.Series.to_period.md#pandas.Series.to_period)(\[freq, copy\]) | Convert Series from DatetimeIndex to PeriodIndex. |
| [`to_pickle`](pandas.Series.to_pickle.md#pandas.Series.to_pickle)(path, \*\[, compression, protocol, ...\]) | Pickle (serialize) object to file. |
| [`to_sql`](pandas.Series.to_sql.md#pandas.Series.to_sql)(name, con, \*\[, schema, if_exists, ...\]) | Write records stored in a DataFrame to a SQL database. |
| [`to_string`](pandas.Series.to_string.md#pandas.Series.to_string)(\[buf, na_rep, float_format, ...\]) | Render a string representation of the Series. |
| [`to_timestamp`](pandas.Series.to_timestamp.md#pandas.Series.to_timestamp)(\[freq, how, copy\]) | Cast to DatetimeIndex of Timestamps, at *beginning* of period. |
| [`to_xarray`](pandas.Series.to_xarray.md#pandas.Series.to_xarray)() | Return an xarray object from the pandas object. |
| `tolist`() | Return a list of the values. |
| [`transform`](pandas.Series.transform.md#pandas.Series.transform)(func\[, axis\]) | Call `func` on self producing a Series with the same axis shape as self. |
| `transpose`(\*args, \*\*kwargs) | Return the transpose, which is by definition self. |
| [`truediv`](pandas.Series.truediv.md#pandas.Series.truediv)(other\[, level, fill_value, axis\]) | Return Floating division of series and other, element-wise (binary operator *truediv*). |
| [`truncate`](pandas.Series.truncate.md#pandas.Series.truncate)(\[before, after, axis, copy\]) | Truncate a Series or DataFrame before and after some index value. |
| [`tz_convert`](pandas.Series.tz_convert.md#pandas.Series.tz_convert)(tz\[, axis, level, copy\]) | Convert tz-aware axis to target time zone. |
| [`tz_localize`](pandas.Series.tz_localize.md#pandas.Series.tz_localize)(tz\[, axis, level, copy, ...\]) | Localize tz-naive index of a Series or DataFrame to target time zone. |
| [`unique`](pandas.Series.unique.md#pandas.Series.unique)() | Return unique values of Series object. |
| [`unstack`](pandas.Series.unstack.md#pandas.Series.unstack)(\[level, fill_value, sort\]) | Unstack, also known as pivot, Series with MultiIndex to produce DataFrame. |
| [`update`](pandas.Series.update.md#pandas.Series.update)(other) | Modify Series in place using values from passed Series. |
| [`value_counts`](pandas.Series.value_counts.md#pandas.Series.value_counts)(\[normalize, sort, ascending, ...\]) | Return a Series containing counts of unique values. |
| [`var`](pandas.Series.var.md#pandas.Series.var)(\[axis, skipna, ddof, numeric_only\]) | Return unbiased variance over requested axis. |
| [`view`](pandas.Series.view.md#pandas.Series.view)(\[dtype\]) | (DEPRECATED) Create a new view of the Series. |
| [`where`](pandas.Series.where.md#pandas.Series.where)(cond\[, other, inplace, axis, level\]) | Replace values where the condition is False. |
| [`xs`](pandas.Series.xs.md#pandas.Series.xs)(key\[, axis, level, drop_level\]) | Return cross-section from the Series/DataFrame. |
