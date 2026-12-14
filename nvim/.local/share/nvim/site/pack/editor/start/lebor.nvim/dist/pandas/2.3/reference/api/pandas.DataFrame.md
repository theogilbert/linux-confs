[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame

# pandas.DataFrame

## `class pandas.DataFrame(data=None, index=None, columns=None, dtype=None, copy=None)`

Two-dimensional, size-mutable, potentially heterogeneous tabular data.

Data structure also contains labeled axes (rows and columns). Arithmetic operations align on both row and column labels. Can be thought of as a dict-like container for Series objects. The primary pandas data structure.

**Parameters:**

**data** : ndarray (structured or homogeneous), Iterable, dict, or DataFrame

Dict can contain Series, arrays, constants, dataclass or list-like objects. If data is a dict, column order follows insertion-order. If a dict contains Series which have an index defined, it is aligned by its index. This alignment also occurs if data is a Series or a DataFrame itself. Alignment is done on Series/DataFrame inputs.

If data is a list of dicts, column order follows insertion-order.

**index** : Index or array-like

Index to use for resulting frame. Will default to RangeIndex if no indexing information part of input data and no index provided.

**columns** : Index or array-like

Column labels to use for resulting frame when data does not have them, defaulting to RangeIndex(0, 1, 2, …, n). If data contains column labels, will perform column selection instead.

**dtype** : dtype, default None

Data type to force. Only a single dtype is allowed. If None, infer.

**copy** : bool or None, default None

Copy data from inputs. For dict data, the default of None behaves like `copy=True`. For DataFrame or 2d ndarray input, the default of None behaves like `copy=False`. If data is a dict containing one or more Series (possibly of different dtypes), `copy=False` will ensure that these inputs are not copied.

*Changed in version 1.3.0.*

> **See also**
>
> **[`DataFrame.from_records`](pandas.DataFrame.from_records.md#pandas.DataFrame.from_records)**
>
> Constructor from tuples, also record arrays.
>
> **[`DataFrame.from_dict`](pandas.DataFrame.from_dict.md#pandas.DataFrame.from_dict)**
>
> From dicts of Series, arrays, or dicts.
>
> **[`read_csv`](pandas.read_csv.md#pandas.read_csv)**
>
> Read a comma-separated values (csv) file into DataFrame.
>
> **[`read_table`](pandas.read_table.md#pandas.read_table)**
>
> Read general delimited file into DataFrame.
>
> **[`read_clipboard`](pandas.read_clipboard.md#pandas.read_clipboard)**
>
> Read text from clipboard into DataFrame.

**Notes**

Please reference the [User Guide](../../user_guide/dsintro.md#basics-dataframe) for more information.

**Examples**

Constructing DataFrame from a dictionary.

```python
>>> d = {'col1': [1, 2], 'col2': [3, 4]}
>>> df = pd.DataFrame(data=d)
>>> df
   col1  col2
0     1     3
1     2     4
```

Notice that the inferred dtype is int64.

```python
>>> df.dtypes
col1    int64
col2    int64
dtype: object
```

To enforce a single dtype:

```python
>>> df = pd.DataFrame(data=d, dtype=np.int8)
>>> df.dtypes
col1    int8
col2    int8
dtype: object
```

Constructing DataFrame from a dictionary including Series:

```python
>>> d = {'col1': [0, 1, 2, 3], 'col2': pd.Series([2, 3], index=[2, 3])}
>>> pd.DataFrame(data=d, index=[0, 1, 2, 3])
   col1  col2
0     0   NaN
1     1   NaN
2     2   2.0
3     3   3.0
```

Constructing DataFrame from numpy ndarray:

```python
>>> df2 = pd.DataFrame(np.array([[1, 2, 3], [4, 5, 6], [7, 8, 9]]),
...                    columns=['a', 'b', 'c'])
>>> df2
   a  b  c
0  1  2  3
1  4  5  6
2  7  8  9
```

Constructing DataFrame from a numpy ndarray that has labeled columns:

```python
>>> data = np.array([(1, 2, 3), (4, 5, 6), (7, 8, 9)],
...                 dtype=[("a", "i4"), ("b", "i4"), ("c", "i4")])
>>> df3 = pd.DataFrame(data, columns=['c', 'a'])
...
>>> df3
   c  a
0  3  1
1  6  4
2  9  7
```

Constructing DataFrame from dataclass:

```python
>>> from dataclasses import make_dataclass
>>> Point = make_dataclass("Point", [("x", int), ("y", int)])
>>> pd.DataFrame([Point(0, 0), Point(0, 3), Point(2, 3)])
   x  y
0  0  0
1  0  3
2  2  3
```

Constructing DataFrame from Series/DataFrame:

```python
>>> ser = pd.Series([1, 2, 3], index=["a", "b", "c"])
>>> df = pd.DataFrame(data=ser, index=["a", "c"])
>>> df
   0
a  1
c  3
```

```python
>>> df1 = pd.DataFrame([1, 2, 3], index=["a", "b", "c"], columns=["x"])
>>> df2 = pd.DataFrame(data=df1, index=["a", "c"])
>>> df2
   x
a  1
c  3
```

**Attributes**

| [`T`](pandas.DataFrame.T.md#pandas.DataFrame.T) | The transpose of the DataFrame. |
| --- | --- |
| [`at`](pandas.DataFrame.at.md#pandas.DataFrame.at) | Access a single value for a row/column label pair. |
| [`attrs`](pandas.DataFrame.attrs.md#pandas.DataFrame.attrs) | Dictionary of global attributes of this dataset. |
| [`axes`](pandas.DataFrame.axes.md#pandas.DataFrame.axes) | Return a list representing the axes of the DataFrame. |
| [`columns`](pandas.DataFrame.columns.md#pandas.DataFrame.columns) | The column labels of the DataFrame. |
| [`dtypes`](pandas.DataFrame.dtypes.md#pandas.DataFrame.dtypes) | Return the dtypes in the DataFrame. |
| [`empty`](pandas.DataFrame.empty.md#pandas.DataFrame.empty) | Indicator whether Series/DataFrame is empty. |
| `flags` | Get the properties associated with this pandas object. |
| [`iat`](pandas.DataFrame.iat.md#pandas.DataFrame.iat) | Access a single value for a row/column pair by integer position. |
| [`iloc`](pandas.DataFrame.iloc.md#pandas.DataFrame.iloc) | (DEPRECATED) Purely integer-location based indexing for selection by position. |
| [`index`](pandas.DataFrame.index.md#pandas.DataFrame.index) | The index (row labels) of the DataFrame. |
| [`loc`](pandas.DataFrame.loc.md#pandas.DataFrame.loc) | Access a group of rows and columns by label(s) or a boolean array. |
| [`ndim`](pandas.DataFrame.ndim.md#pandas.DataFrame.ndim) | Return an int representing the number of axes / array dimensions. |
| [`shape`](pandas.DataFrame.shape.md#pandas.DataFrame.shape) | Return a tuple representing the dimensionality of the DataFrame. |
| [`size`](pandas.DataFrame.size.md#pandas.DataFrame.size) | Return an int representing the number of elements in this object. |
| [`style`](pandas.DataFrame.style.md#pandas.DataFrame.style) | Returns a Styler object. |
| [`values`](pandas.DataFrame.values.md#pandas.DataFrame.values) | Return a Numpy representation of the DataFrame. |

**Methods**

| [`abs`](pandas.DataFrame.abs.md#pandas.DataFrame.abs)() | Return a Series/DataFrame with absolute numeric value of each element. |
| --- | --- |
| [`add`](pandas.DataFrame.add.md#pandas.DataFrame.add)(other\[, axis, level, fill_value\]) | Get Addition of dataframe and other, element-wise (binary operator *add*). |
| [`add_prefix`](pandas.DataFrame.add_prefix.md#pandas.DataFrame.add_prefix)(prefix\[, axis\]) | Prefix labels with string *prefix*. |
| [`add_suffix`](pandas.DataFrame.add_suffix.md#pandas.DataFrame.add_suffix)(suffix\[, axis\]) | Suffix labels with string *suffix*. |
| [`agg`](pandas.DataFrame.agg.md#pandas.DataFrame.agg)(\[func, axis\]) | Aggregate using one or more operations over the specified axis. |
| [`aggregate`](pandas.DataFrame.aggregate.md#pandas.DataFrame.aggregate)(\[func, axis\]) | Aggregate using one or more operations over the specified axis. |
| [`align`](pandas.DataFrame.align.md#pandas.DataFrame.align)(other\[, join, axis, level, copy, ...\]) | Align two objects on their axes with the specified join method. |
| [`all`](pandas.DataFrame.all.md#pandas.DataFrame.all)(\[axis, bool_only, skipna\]) | Return whether all elements are True, potentially over an axis. |
| [`any`](pandas.DataFrame.any.md#pandas.DataFrame.any)(\*\[, axis, bool_only, skipna\]) | Return whether any element is True, potentially over an axis. |
| [`apply`](pandas.DataFrame.apply.md#pandas.DataFrame.apply)(func\[, axis, raw, result_type, args, ...\]) | Apply a function along an axis of the DataFrame. |
| [`applymap`](pandas.DataFrame.applymap.md#pandas.DataFrame.applymap)(func\[, na_action\]) | (DEPRECATED) Apply a function to a Dataframe elementwise. |
| [`asfreq`](pandas.DataFrame.asfreq.md#pandas.DataFrame.asfreq)(freq\[, method, how, normalize, ...\]) | Convert time series to specified frequency. |
| [`asof`](pandas.DataFrame.asof.md#pandas.DataFrame.asof)(where\[, subset\]) | Return the last row(s) without any NaNs before *where*. |
| [`assign`](pandas.DataFrame.assign.md#pandas.DataFrame.assign)(\*\*kwargs) | Assign new columns to a DataFrame. |
| [`astype`](pandas.DataFrame.astype.md#pandas.DataFrame.astype)(dtype\[, copy, errors\]) | Cast a pandas object to a specified dtype `dtype`. |
| [`at_time`](pandas.DataFrame.at_time.md#pandas.DataFrame.at_time)(time\[, asof, axis\]) | Select values at particular time of day (e.g., 9:30AM). |
| [`backfill`](pandas.DataFrame.backfill.md#pandas.DataFrame.backfill)(\*\[, axis, inplace, limit, downcast\]) | (DEPRECATED) Fill NA/NaN values by using the next valid observation to fill the gap. |
| [`between_time`](pandas.DataFrame.between_time.md#pandas.DataFrame.between_time)(start_time, end_time\[, ...\]) | Select values between particular times of the day (e.g., 9:00-9:30 AM). |
| [`bfill`](pandas.DataFrame.bfill.md#pandas.DataFrame.bfill)(\*\[, axis, inplace, limit, limit_area, ...\]) | Fill NA/NaN values by using the next valid observation to fill the gap. |
| [`bool`](pandas.DataFrame.bool.md#pandas.DataFrame.bool)() | (DEPRECATED) Return the bool of a single element Series or DataFrame. |
| [`boxplot`](pandas.DataFrame.boxplot.md#pandas.DataFrame.boxplot)(\[column, by, ax, fontsize, rot, ...\]) | Make a box plot from DataFrame columns. |
| [`clip`](pandas.DataFrame.clip.md#pandas.DataFrame.clip)(\[lower, upper, axis, inplace\]) | Trim values at input threshold(s). |
| [`combine`](pandas.DataFrame.combine.md#pandas.DataFrame.combine)(other, func\[, fill_value, overwrite\]) | Perform column-wise combine with another DataFrame. |
| [`combine_first`](pandas.DataFrame.combine_first.md#pandas.DataFrame.combine_first)(other) | Update null elements with value in the same location in *other*. |
| [`compare`](pandas.DataFrame.compare.md#pandas.DataFrame.compare)(other\[, align_axis, keep_shape, ...\]) | Compare to another DataFrame and show the differences. |
| [`convert_dtypes`](pandas.DataFrame.convert_dtypes.md#pandas.DataFrame.convert_dtypes)(\[infer_objects, ...\]) | Convert columns to the best possible dtypes using dtypes supporting `pd.NA`. |
| [`copy`](pandas.DataFrame.copy.md#pandas.DataFrame.copy)(\[deep\]) | Make a copy of this object's indices and data. |
| [`corr`](pandas.DataFrame.corr.md#pandas.DataFrame.corr)(\[method, min_periods, numeric_only\]) | Compute pairwise correlation of columns, excluding NA/null values. |
| [`corrwith`](pandas.DataFrame.corrwith.md#pandas.DataFrame.corrwith)(other\[, axis, drop, method, ...\]) | Compute pairwise correlation. |
| [`count`](pandas.DataFrame.count.md#pandas.DataFrame.count)(\[axis, numeric_only\]) | Count non-NA cells for each column or row. |
| [`cov`](pandas.DataFrame.cov.md#pandas.DataFrame.cov)(\[min_periods, ddof, numeric_only\]) | Compute pairwise covariance of columns, excluding NA/null values. |
| [`cummax`](pandas.DataFrame.cummax.md#pandas.DataFrame.cummax)(\[axis, skipna\]) | Return cumulative maximum over a DataFrame or Series axis. |
| [`cummin`](pandas.DataFrame.cummin.md#pandas.DataFrame.cummin)(\[axis, skipna\]) | Return cumulative minimum over a DataFrame or Series axis. |
| [`cumprod`](pandas.DataFrame.cumprod.md#pandas.DataFrame.cumprod)(\[axis, skipna\]) | Return cumulative product over a DataFrame or Series axis. |
| [`cumsum`](pandas.DataFrame.cumsum.md#pandas.DataFrame.cumsum)(\[axis, skipna\]) | Return cumulative sum over a DataFrame or Series axis. |
| [`describe`](pandas.DataFrame.describe.md#pandas.DataFrame.describe)(\[percentiles, include, exclude\]) | Generate descriptive statistics. |
| [`diff`](pandas.DataFrame.diff.md#pandas.DataFrame.diff)(\[periods, axis\]) | First discrete difference of element. |
| [`div`](pandas.DataFrame.div.md#pandas.DataFrame.div)(other\[, axis, level, fill_value\]) | Get Floating division of dataframe and other, element-wise (binary operator *truediv*). |
| `divide`(other\[, axis, level, fill_value\]) | Get Floating division of dataframe and other, element-wise (binary operator *truediv*). |
| [`dot`](pandas.DataFrame.dot.md#pandas.DataFrame.dot)(other) | Compute the matrix multiplication between the DataFrame and other. |
| [`drop`](pandas.DataFrame.drop.md#pandas.DataFrame.drop)(\[labels, axis, index, columns, level, ...\]) | Drop specified labels from rows or columns. |
| [`drop_duplicates`](pandas.DataFrame.drop_duplicates.md#pandas.DataFrame.drop_duplicates)(\[subset, keep, inplace, ...\]) | Return DataFrame with duplicate rows removed. |
| [`droplevel`](pandas.DataFrame.droplevel.md#pandas.DataFrame.droplevel)(level\[, axis\]) | Return Series/DataFrame with requested index / column level(s) removed. |
| [`dropna`](pandas.DataFrame.dropna.md#pandas.DataFrame.dropna)(\*\[, axis, how, thresh, subset, ...\]) | Remove missing values. |
| [`duplicated`](pandas.DataFrame.duplicated.md#pandas.DataFrame.duplicated)(\[subset, keep\]) | Return boolean Series denoting duplicate rows. |
| [`eq`](pandas.DataFrame.eq.md#pandas.DataFrame.eq)(other\[, axis, level\]) | Get Equal to of dataframe and other, element-wise (binary operator *eq*). |
| [`equals`](pandas.DataFrame.equals.md#pandas.DataFrame.equals)(other) | Test whether two objects contain the same elements. |
| [`eval`](pandas.DataFrame.eval.md#pandas.DataFrame.eval)(expr, \*\[, inplace\]) | Evaluate a string describing operations on DataFrame columns. |
| [`ewm`](pandas.DataFrame.ewm.md#pandas.DataFrame.ewm)(\[com, span, halflife, alpha, ...\]) | Provide exponentially weighted (EW) calculations. |
| [`expanding`](pandas.DataFrame.expanding.md#pandas.DataFrame.expanding)(\[min_periods, axis, method\]) | Provide expanding window calculations. |
| [`explode`](pandas.DataFrame.explode.md#pandas.DataFrame.explode)(column\[, ignore_index\]) | Transform each element of a list-like to a row, replicating index values. |
| [`ffill`](pandas.DataFrame.ffill.md#pandas.DataFrame.ffill)(\*\[, axis, inplace, limit, limit_area, ...\]) | Fill NA/NaN values by propagating the last valid observation to next valid. |
| [`fillna`](pandas.DataFrame.fillna.md#pandas.DataFrame.fillna)(\[value, method, axis, inplace, ...\]) | Fill NA/NaN values using the specified method. |
| [`filter`](pandas.DataFrame.filter.md#pandas.DataFrame.filter)(\[items, like, regex, axis\]) | Subset the dataframe rows or columns according to the specified index labels. |
| [`first`](pandas.DataFrame.first.md#pandas.DataFrame.first)(offset) | (DEPRECATED) Select initial periods of time series data based on a date offset. |
| [`first_valid_index`](pandas.DataFrame.first_valid_index.md#pandas.DataFrame.first_valid_index)() | Return index for first non-NA value or None, if no non-NA value is found. |
| [`floordiv`](pandas.DataFrame.floordiv.md#pandas.DataFrame.floordiv)(other\[, axis, level, fill_value\]) | Get Integer division of dataframe and other, element-wise (binary operator *floordiv*). |
| [`from_dict`](pandas.DataFrame.from_dict.md#pandas.DataFrame.from_dict)(data\[, orient, dtype, columns\]) | Construct DataFrame from dict of array-like or dicts. |
| [`from_records`](pandas.DataFrame.from_records.md#pandas.DataFrame.from_records)(data\[, index, exclude, ...\]) | Convert structured or record ndarray to DataFrame. |
| [`ge`](pandas.DataFrame.ge.md#pandas.DataFrame.ge)(other\[, axis, level\]) | Get Greater than or equal to of dataframe and other, element-wise (binary operator *ge*). |
| [`get`](pandas.DataFrame.get.md#pandas.DataFrame.get)(key\[, default\]) | Get item from object for given key (ex​: DataFrame column). |
| [`groupby`](pandas.DataFrame.groupby.md#pandas.DataFrame.groupby)(\[by, axis, level, as_index, sort, ...\]) | Group DataFrame using a mapper or by a Series of columns. |
| [`gt`](pandas.DataFrame.gt.md#pandas.DataFrame.gt)(other\[, axis, level\]) | Get Greater than of dataframe and other, element-wise (binary operator *gt*). |
| [`head`](pandas.DataFrame.head.md#pandas.DataFrame.head)(\[n\]) | Return the first *n* rows. |
| [`hist`](pandas.DataFrame.hist.md#pandas.DataFrame.hist)(\[column, by, grid, xlabelsize, xrot, ...\]) | Make a histogram of the DataFrame's columns. |
| [`idxmax`](pandas.DataFrame.idxmax.md#pandas.DataFrame.idxmax)(\[axis, skipna, numeric_only\]) | Return index of first occurrence of maximum over requested axis. |
| [`idxmin`](pandas.DataFrame.idxmin.md#pandas.DataFrame.idxmin)(\[axis, skipna, numeric_only\]) | Return index of first occurrence of minimum over requested axis. |
| [`infer_objects`](pandas.DataFrame.infer_objects.md#pandas.DataFrame.infer_objects)(\[copy\]) | Attempt to infer better dtypes for object columns. |
| [`info`](pandas.DataFrame.info.md#pandas.DataFrame.info)(\[verbose, buf, max_cols, memory_usage, ...\]) | Print a concise summary of a DataFrame. |
| [`insert`](pandas.DataFrame.insert.md#pandas.DataFrame.insert)(loc, column, value\[, allow_duplicates\]) | Insert column into DataFrame at specified location. |
| [`interpolate`](pandas.DataFrame.interpolate.md#pandas.DataFrame.interpolate)(\[method, axis, limit, inplace, ...\]) | Fill NaN values using an interpolation method. |
| `isetitem`(loc, value) | Set the given value in the column with position *loc*. |
| [`isin`](pandas.DataFrame.isin.md#pandas.DataFrame.isin)(values) | Whether each element in the DataFrame is contained in values. |
| [`isna`](pandas.DataFrame.isna.md#pandas.DataFrame.isna)() | Detect missing values. |
| [`isnull`](pandas.DataFrame.isnull.md#pandas.DataFrame.isnull)() | DataFrame.isnull is an alias for DataFrame.isna. |
| [`items`](pandas.DataFrame.items.md#pandas.DataFrame.items)() | Iterate over (column name, Series) pairs. |
| [`iterrows`](pandas.DataFrame.iterrows.md#pandas.DataFrame.iterrows)() | Iterate over DataFrame rows as (index, Series) pairs. |
| [`itertuples`](pandas.DataFrame.itertuples.md#pandas.DataFrame.itertuples)(\[index, name\]) | Iterate over DataFrame rows as namedtuples. |
| [`join`](pandas.DataFrame.join.md#pandas.DataFrame.join)(other\[, on, how, lsuffix, rsuffix, ...\]) | Join columns of another DataFrame. |
| [`keys`](pandas.DataFrame.keys.md#pandas.DataFrame.keys)() | Get the 'info axis' (see Indexing for more). |
| [`kurt`](pandas.DataFrame.kurt.md#pandas.DataFrame.kurt)(\[axis, skipna, numeric_only\]) | Return unbiased kurtosis over requested axis. |
| [`kurtosis`](pandas.DataFrame.kurtosis.md#pandas.DataFrame.kurtosis)(\[axis, skipna, numeric_only\]) | Return unbiased kurtosis over requested axis. |
| [`last`](pandas.DataFrame.last.md#pandas.DataFrame.last)(offset) | (DEPRECATED) Select final periods of time series data based on a date offset. |
| [`last_valid_index`](pandas.DataFrame.last_valid_index.md#pandas.DataFrame.last_valid_index)() | Return index for last non-NA value or None, if no non-NA value is found. |
| [`le`](pandas.DataFrame.le.md#pandas.DataFrame.le)(other\[, axis, level\]) | Get Less than or equal to of dataframe and other, element-wise (binary operator *le*). |
| [`lt`](pandas.DataFrame.lt.md#pandas.DataFrame.lt)(other\[, axis, level\]) | Get Less than of dataframe and other, element-wise (binary operator *lt*). |
| [`map`](pandas.DataFrame.map.md#pandas.DataFrame.map)(func\[, na_action\]) | Apply a function to a Dataframe elementwise. |
| [`mask`](pandas.DataFrame.mask.md#pandas.DataFrame.mask)(cond\[, other, inplace, axis, level\]) | Replace values where the condition is True. |
| [`max`](pandas.DataFrame.max.md#pandas.DataFrame.max)(\[axis, skipna, numeric_only\]) | Return the maximum of the values over the requested axis. |
| [`mean`](pandas.DataFrame.mean.md#pandas.DataFrame.mean)(\[axis, skipna, numeric_only\]) | Return the mean of the values over the requested axis. |
| [`median`](pandas.DataFrame.median.md#pandas.DataFrame.median)(\[axis, skipna, numeric_only\]) | Return the median of the values over the requested axis. |
| [`melt`](pandas.DataFrame.melt.md#pandas.DataFrame.melt)(\[id_vars, value_vars, var_name, ...\]) | Unpivot a DataFrame from wide to long format, optionally leaving identifiers set. |
| [`memory_usage`](pandas.DataFrame.memory_usage.md#pandas.DataFrame.memory_usage)(\[index, deep\]) | Return the memory usage of each column in bytes. |
| [`merge`](pandas.DataFrame.merge.md#pandas.DataFrame.merge)(right\[, how, on, left_on, right_on, ...\]) | Merge DataFrame or named Series objects with a database-style join. |
| [`min`](pandas.DataFrame.min.md#pandas.DataFrame.min)(\[axis, skipna, numeric_only\]) | Return the minimum of the values over the requested axis. |
| [`mod`](pandas.DataFrame.mod.md#pandas.DataFrame.mod)(other\[, axis, level, fill_value\]) | Get Modulo of dataframe and other, element-wise (binary operator *mod*). |
| [`mode`](pandas.DataFrame.mode.md#pandas.DataFrame.mode)(\[axis, numeric_only, dropna\]) | Get the mode(s) of each element along the selected axis. |
| [`mul`](pandas.DataFrame.mul.md#pandas.DataFrame.mul)(other\[, axis, level, fill_value\]) | Get Multiplication of dataframe and other, element-wise (binary operator *mul*). |
| `multiply`(other\[, axis, level, fill_value\]) | Get Multiplication of dataframe and other, element-wise (binary operator *mul*). |
| [`ne`](pandas.DataFrame.ne.md#pandas.DataFrame.ne)(other\[, axis, level\]) | Get Not equal to of dataframe and other, element-wise (binary operator *ne*). |
| [`nlargest`](pandas.DataFrame.nlargest.md#pandas.DataFrame.nlargest)(n, columns\[, keep\]) | Return the first *n* rows ordered by *columns* in descending order. |
| [`notna`](pandas.DataFrame.notna.md#pandas.DataFrame.notna)() | Detect existing (non-missing) values. |
| [`notnull`](pandas.DataFrame.notnull.md#pandas.DataFrame.notnull)() | DataFrame.notnull is an alias for DataFrame.notna. |
| [`nsmallest`](pandas.DataFrame.nsmallest.md#pandas.DataFrame.nsmallest)(n, columns\[, keep\]) | Return the first *n* rows ordered by *columns* in ascending order. |
| [`nunique`](pandas.DataFrame.nunique.md#pandas.DataFrame.nunique)(\[axis, dropna\]) | Count number of distinct elements in specified axis. |
| [`pad`](pandas.DataFrame.pad.md#pandas.DataFrame.pad)(\*\[, axis, inplace, limit, downcast\]) | (DEPRECATED) Fill NA/NaN values by propagating the last valid observation to next valid. |
| [`pct_change`](pandas.DataFrame.pct_change.md#pandas.DataFrame.pct_change)(\[periods, fill_method, limit, freq\]) | Fractional change between the current and a prior element. |
| [`pipe`](pandas.DataFrame.pipe.md#pandas.DataFrame.pipe)(func, \*args, \*\*kwargs) | Apply chainable functions that expect Series or DataFrames. |
| [`pivot`](pandas.DataFrame.pivot.md#pandas.DataFrame.pivot)(\*, columns\[, index, values\]) | Return reshaped DataFrame organized by given index / column values. |
| [`pivot_table`](pandas.DataFrame.pivot_table.md#pandas.DataFrame.pivot_table)(\[values, index, columns, ...\]) | Create a spreadsheet-style pivot table as a DataFrame. |
| [`pop`](pandas.DataFrame.pop.md#pandas.DataFrame.pop)(item) | Return item and drop from frame. |
| [`pow`](pandas.DataFrame.pow.md#pandas.DataFrame.pow)(other\[, axis, level, fill_value\]) | Get Exponential power of dataframe and other, element-wise (binary operator *pow*). |
| [`prod`](pandas.DataFrame.prod.md#pandas.DataFrame.prod)(\[axis, skipna, numeric_only, min_count\]) | Return the product of the values over the requested axis. |
| [`product`](pandas.DataFrame.product.md#pandas.DataFrame.product)(\[axis, skipna, numeric_only, min_count\]) | Return the product of the values over the requested axis. |
| [`quantile`](pandas.DataFrame.quantile.md#pandas.DataFrame.quantile)(\[q, axis, numeric_only, ...\]) | Return values at the given quantile over requested axis. |
| [`query`](pandas.DataFrame.query.md#pandas.DataFrame.query)(expr, \*\[, inplace\]) | Query the columns of a DataFrame with a boolean expression. |
| [`radd`](pandas.DataFrame.radd.md#pandas.DataFrame.radd)(other\[, axis, level, fill_value\]) | Get Addition of dataframe and other, element-wise (binary operator *radd*). |
| [`rank`](pandas.DataFrame.rank.md#pandas.DataFrame.rank)(\[axis, method, numeric_only, ...\]) | Compute numerical data ranks (1 through n) along axis. |
| [`rdiv`](pandas.DataFrame.rdiv.md#pandas.DataFrame.rdiv)(other\[, axis, level, fill_value\]) | Get Floating division of dataframe and other, element-wise (binary operator *rtruediv*). |
| [`reindex`](pandas.DataFrame.reindex.md#pandas.DataFrame.reindex)(\[labels, index, columns, axis, ...\]) | Conform DataFrame to new index with optional filling logic. |
| [`reindex_like`](pandas.DataFrame.reindex_like.md#pandas.DataFrame.reindex_like)(other\[, method, copy, limit, ...\]) | Return an object with matching indices as other object. |
| [`rename`](pandas.DataFrame.rename.md#pandas.DataFrame.rename)(\[mapper, index, columns, axis, copy, ...\]) | Rename columns or index labels. |
| [`rename_axis`](pandas.DataFrame.rename_axis.md#pandas.DataFrame.rename_axis)(\[mapper, index, columns, axis, ...\]) | Set the name of the axis for the index or columns. |
| [`reorder_levels`](pandas.DataFrame.reorder_levels.md#pandas.DataFrame.reorder_levels)(order\[, axis\]) | Rearrange index levels using input order. |
| [`replace`](pandas.DataFrame.replace.md#pandas.DataFrame.replace)(\[to_replace, value, inplace, limit, ...\]) | Replace values given in *to_replace* with *value*. |
| [`resample`](pandas.DataFrame.resample.md#pandas.DataFrame.resample)(rule\[, axis, closed, label, ...\]) | Resample time-series data. |
| [`reset_index`](pandas.DataFrame.reset_index.md#pandas.DataFrame.reset_index)(\[level, drop, inplace, ...\]) | Reset the index, or a level of it. |
| [`rfloordiv`](pandas.DataFrame.rfloordiv.md#pandas.DataFrame.rfloordiv)(other\[, axis, level, fill_value\]) | Get Integer division of dataframe and other, element-wise (binary operator *rfloordiv*). |
| [`rmod`](pandas.DataFrame.rmod.md#pandas.DataFrame.rmod)(other\[, axis, level, fill_value\]) | Get Modulo of dataframe and other, element-wise (binary operator *rmod*). |
| [`rmul`](pandas.DataFrame.rmul.md#pandas.DataFrame.rmul)(other\[, axis, level, fill_value\]) | Get Multiplication of dataframe and other, element-wise (binary operator *rmul*). |
| [`rolling`](pandas.DataFrame.rolling.md#pandas.DataFrame.rolling)(window\[, min_periods, center, ...\]) | Provide rolling window calculations. |
| [`round`](pandas.DataFrame.round.md#pandas.DataFrame.round)(\[decimals\]) | Round a DataFrame to a variable number of decimal places. |
| [`rpow`](pandas.DataFrame.rpow.md#pandas.DataFrame.rpow)(other\[, axis, level, fill_value\]) | Get Exponential power of dataframe and other, element-wise (binary operator *rpow*). |
| [`rsub`](pandas.DataFrame.rsub.md#pandas.DataFrame.rsub)(other\[, axis, level, fill_value\]) | Get Subtraction of dataframe and other, element-wise (binary operator *rsub*). |
| [`rtruediv`](pandas.DataFrame.rtruediv.md#pandas.DataFrame.rtruediv)(other\[, axis, level, fill_value\]) | Get Floating division of dataframe and other, element-wise (binary operator *rtruediv*). |
| [`sample`](pandas.DataFrame.sample.md#pandas.DataFrame.sample)(\[n, frac, replace, weights, ...\]) | Return a random sample of items from an axis of object. |
| [`select_dtypes`](pandas.DataFrame.select_dtypes.md#pandas.DataFrame.select_dtypes)(\[include, exclude\]) | Return a subset of the DataFrame's columns based on the column dtypes. |
| [`sem`](pandas.DataFrame.sem.md#pandas.DataFrame.sem)(\[axis, skipna, ddof, numeric_only\]) | Return unbiased standard error of the mean over requested axis. |
| [`set_axis`](pandas.DataFrame.set_axis.md#pandas.DataFrame.set_axis)(labels, \*\[, axis, copy\]) | Assign desired index to given axis. |
| [`set_flags`](pandas.DataFrame.set_flags.md#pandas.DataFrame.set_flags)(\*\[, copy, allows_duplicate_labels\]) | Return a new object with updated flags. |
| [`set_index`](pandas.DataFrame.set_index.md#pandas.DataFrame.set_index)(keys, \*\[, drop, append, inplace, ...\]) | Set the DataFrame index using existing columns. |
| [`shift`](pandas.DataFrame.shift.md#pandas.DataFrame.shift)(\[periods, freq, axis, fill_value, suffix\]) | Shift index by desired number of periods with an optional time *freq*. |
| [`skew`](pandas.DataFrame.skew.md#pandas.DataFrame.skew)(\[axis, skipna, numeric_only\]) | Return unbiased skew over requested axis. |
| [`sort_index`](pandas.DataFrame.sort_index.md#pandas.DataFrame.sort_index)(\*\[, axis, level, ascending, ...\]) | Sort object by labels (along an axis). |
| [`sort_values`](pandas.DataFrame.sort_values.md#pandas.DataFrame.sort_values)(by, \*\[, axis, ascending, ...\]) | Sort by the values along either axis. |
| [`squeeze`](pandas.DataFrame.squeeze.md#pandas.DataFrame.squeeze)(\[axis\]) | Squeeze 1 dimensional axis objects into scalars. |
| [`stack`](pandas.DataFrame.stack.md#pandas.DataFrame.stack)(\[level, dropna, sort, future_stack\]) | Stack the prescribed level(s) from columns to index. |
| [`std`](pandas.DataFrame.std.md#pandas.DataFrame.std)(\[axis, skipna, ddof, numeric_only\]) | Return sample standard deviation over requested axis. |
| [`sub`](pandas.DataFrame.sub.md#pandas.DataFrame.sub)(other\[, axis, level, fill_value\]) | Get Subtraction of dataframe and other, element-wise (binary operator *sub*). |
| `subtract`(other\[, axis, level, fill_value\]) | Get Subtraction of dataframe and other, element-wise (binary operator *sub*). |
| [`sum`](pandas.DataFrame.sum.md#pandas.DataFrame.sum)(\[axis, skipna, numeric_only, min_count\]) | Return the sum of the values over the requested axis. |
| [`swapaxes`](pandas.DataFrame.swapaxes.md#pandas.DataFrame.swapaxes)(axis1, axis2\[, copy\]) | (DEPRECATED) Interchange axes and swap values axes appropriately. |
| [`swaplevel`](pandas.DataFrame.swaplevel.md#pandas.DataFrame.swaplevel)(\[i, j, axis\]) | Swap levels i and j in a [`MultiIndex`](pandas.MultiIndex.md#pandas.MultiIndex). |
| [`tail`](pandas.DataFrame.tail.md#pandas.DataFrame.tail)(\[n\]) | Return the last *n* rows. |
| [`take`](pandas.DataFrame.take.md#pandas.DataFrame.take)(indices\[, axis\]) | Return the elements in the given *positional* indices along an axis. |
| [`to_clipboard`](pandas.DataFrame.to_clipboard.md#pandas.DataFrame.to_clipboard)(\*\[, excel, sep\]) | Copy object to the system clipboard. |
| [`to_csv`](pandas.DataFrame.to_csv.md#pandas.DataFrame.to_csv)(\[path_or_buf, sep, na_rep, ...\]) | Write object to a comma-separated values (csv) file. |
| [`to_dict`](pandas.DataFrame.to_dict.md#pandas.DataFrame.to_dict)(\[orient, into, index\]) | Convert the DataFrame to a dictionary. |
| [`to_excel`](pandas.DataFrame.to_excel.md#pandas.DataFrame.to_excel)(excel_writer, \*\[, sheet_name, ...\]) | Write object to an Excel sheet. |
| [`to_feather`](pandas.DataFrame.to_feather.md#pandas.DataFrame.to_feather)(path, \*\*kwargs) | Write a DataFrame to the binary Feather format. |
| [`to_gbq`](pandas.DataFrame.to_gbq.md#pandas.DataFrame.to_gbq)(destination_table, \*\[, project_id, ...\]) | (DEPRECATED) Write a DataFrame to a Google BigQuery table. |
| [`to_hdf`](pandas.DataFrame.to_hdf.md#pandas.DataFrame.to_hdf)(path_or_buf, \*, key\[, mode, ...\]) | Write the contained data to an HDF5 file using HDFStore. |
| [`to_html`](pandas.DataFrame.to_html.md#pandas.DataFrame.to_html)(\[buf, columns, col_space, header, ...\]) | Render a DataFrame as an HTML table. |
| [`to_json`](pandas.DataFrame.to_json.md#pandas.DataFrame.to_json)(\[path_or_buf, orient, date_format, ...\]) | Convert the object to a JSON string. |
| [`to_latex`](pandas.DataFrame.to_latex.md#pandas.DataFrame.to_latex)(\[buf, columns, header, index, ...\]) | Render object to a LaTeX tabular, longtable, or nested table. |
| [`to_markdown`](pandas.DataFrame.to_markdown.md#pandas.DataFrame.to_markdown)(\[buf, mode, index, storage_options\]) | Print DataFrame in Markdown-friendly format. |
| [`to_numpy`](pandas.DataFrame.to_numpy.md#pandas.DataFrame.to_numpy)(\[dtype, copy, na_value\]) | Convert the DataFrame to a NumPy array. |
| [`to_orc`](pandas.DataFrame.to_orc.md#pandas.DataFrame.to_orc)(\[path, engine, index, engine_kwargs\]) | Write a DataFrame to the ORC format. |
| [`to_parquet`](pandas.DataFrame.to_parquet.md#pandas.DataFrame.to_parquet)(\[path, engine, compression, ...\]) | Write a DataFrame to the binary parquet format. |
| [`to_period`](pandas.DataFrame.to_period.md#pandas.DataFrame.to_period)(\[freq, axis, copy\]) | Convert DataFrame from DatetimeIndex to PeriodIndex. |
| [`to_pickle`](pandas.DataFrame.to_pickle.md#pandas.DataFrame.to_pickle)(path, \*\[, compression, protocol, ...\]) | Pickle (serialize) object to file. |
| [`to_records`](pandas.DataFrame.to_records.md#pandas.DataFrame.to_records)(\[index, column_dtypes, index_dtypes\]) | Convert DataFrame to a NumPy record array. |
| [`to_sql`](pandas.DataFrame.to_sql.md#pandas.DataFrame.to_sql)(name, con, \*\[, schema, if_exists, ...\]) | Write records stored in a DataFrame to a SQL database. |
| [`to_stata`](pandas.DataFrame.to_stata.md#pandas.DataFrame.to_stata)(path, \*\[, convert_dates, ...\]) | Export DataFrame object to Stata dta format. |
| [`to_string`](pandas.DataFrame.to_string.md#pandas.DataFrame.to_string)(\[buf, columns, col_space, header, ...\]) | Render a DataFrame to a console-friendly tabular output. |
| [`to_timestamp`](pandas.DataFrame.to_timestamp.md#pandas.DataFrame.to_timestamp)(\[freq, how, axis, copy\]) | Cast to DatetimeIndex of timestamps, at *beginning* of period. |
| [`to_xarray`](pandas.DataFrame.to_xarray.md#pandas.DataFrame.to_xarray)() | Return an xarray object from the pandas object. |
| [`to_xml`](pandas.DataFrame.to_xml.md#pandas.DataFrame.to_xml)(\[path_or_buffer, index, root_name, ...\]) | Render a DataFrame to an XML document. |
| [`transform`](pandas.DataFrame.transform.md#pandas.DataFrame.transform)(func\[, axis\]) | Call `func` on self producing a DataFrame with the same axis shape as self. |
| [`transpose`](pandas.DataFrame.transpose.md#pandas.DataFrame.transpose)(\*args\[, copy\]) | Transpose index and columns. |
| [`truediv`](pandas.DataFrame.truediv.md#pandas.DataFrame.truediv)(other\[, axis, level, fill_value\]) | Get Floating division of dataframe and other, element-wise (binary operator *truediv*). |
| [`truncate`](pandas.DataFrame.truncate.md#pandas.DataFrame.truncate)(\[before, after, axis, copy\]) | Truncate a Series or DataFrame before and after some index value. |
| [`tz_convert`](pandas.DataFrame.tz_convert.md#pandas.DataFrame.tz_convert)(tz\[, axis, level, copy\]) | Convert tz-aware axis to target time zone. |
| [`tz_localize`](pandas.DataFrame.tz_localize.md#pandas.DataFrame.tz_localize)(tz\[, axis, level, copy, ...\]) | Localize tz-naive index of a Series or DataFrame to target time zone. |
| [`unstack`](pandas.DataFrame.unstack.md#pandas.DataFrame.unstack)(\[level, fill_value, sort\]) | Pivot a level of the (necessarily hierarchical) index labels. |
| [`update`](pandas.DataFrame.update.md#pandas.DataFrame.update)(other\[, join, overwrite, ...\]) | Modify in place using non-NA values from another DataFrame. |
| [`value_counts`](pandas.DataFrame.value_counts.md#pandas.DataFrame.value_counts)(\[subset, normalize, sort, ...\]) | Return a Series containing the frequency of each distinct row in the Dataframe. |
| [`var`](pandas.DataFrame.var.md#pandas.DataFrame.var)(\[axis, skipna, ddof, numeric_only\]) | Return unbiased variance over requested axis. |
| [`where`](pandas.DataFrame.where.md#pandas.DataFrame.where)(cond\[, other, inplace, axis, level\]) | Replace values where the condition is False. |
| [`xs`](pandas.DataFrame.xs.md#pandas.DataFrame.xs)(key\[, axis, level, drop_level\]) | Return cross-section from the Series/DataFrame. |
