[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index

# pandas.Index

## `class pandas.Index(data=None, dtype=None, copy=False, name=None, tupleize_cols=True)`

Immutable sequence used for indexing and alignment.

The basic object storing axis labels for all pandas objects.

*Changed in version 2.0.0:* Index can hold all numpy numeric dtypes (except float16). Previously only int64/uint64/float64 dtypes were accepted.

**Parameters:**

**data** : array-like (1-dimensional)

**dtype** : str, numpy.dtype, or ExtensionDtype, optional

Data type for the output Index. If not specified, this will be inferred from *data*. See the [user guide](../../user_guide/basics.md#basics-dtypes) for more usages.

**copy** : bool, default False

Copy input data.

**name** : object

Name to be stored in the index.

**tupleize_cols** : bool (default: True)

When True, attempt to create a MultiIndex if possible.

> **See also**
>
> **[`RangeIndex`](pandas.RangeIndex.md#pandas.RangeIndex)**
>
> Index implementing a monotonic integer range.
>
> **[`CategoricalIndex`](pandas.CategoricalIndex.md#pandas.CategoricalIndex)**
>
> Index of [`Categorical`](pandas.Categorical.md#pandas.Categorical) s.
>
> **[`MultiIndex`](pandas.MultiIndex.md#pandas.MultiIndex)**
>
> A multi-level, or hierarchical Index.
>
> **[`IntervalIndex`](pandas.IntervalIndex.md#pandas.IntervalIndex)**
>
> An Index of [`Interval`](pandas.Interval.md#pandas.Interval) s.
>
> **[`DatetimeIndex`](pandas.DatetimeIndex.md#pandas.DatetimeIndex)**
>
> Index of datetime64 data.
>
> **[`TimedeltaIndex`](pandas.TimedeltaIndex.md#pandas.TimedeltaIndex)**
>
> Index of timedelta64 data.
>
> **[`PeriodIndex`](pandas.PeriodIndex.md#pandas.PeriodIndex)**
>
> Index of Period data.

**Notes**

An Index instance can **only** contain hashable objects. An Index instance *can not* hold numpy float16 dtype.

**Examples**

```python
>>> pd.Index([1, 2, 3])
Index([1, 2, 3], dtype='int64')
```

```python
>>> pd.Index(list('abc'))
Index(['a', 'b', 'c'], dtype='object')
```

```python
>>> pd.Index([1, 2, 3], dtype="uint8")
Index([1, 2, 3], dtype='uint8')
```

**Attributes**

| [`T`](pandas.Index.T.md#pandas.Index.T) | Return the transpose, which is by definition self. |
| --- | --- |
| `array` | The ExtensionArray of the data backing this Series or Index. |
| [`dtype`](pandas.Index.dtype.md#pandas.Index.dtype) | Return the dtype object of the underlying data. |
| [`empty`](pandas.Index.empty.md#pandas.Index.empty) |  |
| [`has_duplicates`](pandas.Index.has_duplicates.md#pandas.Index.has_duplicates) | Check if the Index has duplicate values. |
| [`hasnans`](pandas.Index.hasnans.md#pandas.Index.hasnans) | Return True if there are any NaNs. |
| [`inferred_type`](pandas.Index.inferred_type.md#pandas.Index.inferred_type) | Return a string of the type inferred from the values. |
| [`is_monotonic_decreasing`](pandas.Index.is_monotonic_decreasing.md#pandas.Index.is_monotonic_decreasing) | Return a boolean if the values are equal or decreasing. |
| [`is_monotonic_increasing`](pandas.Index.is_monotonic_increasing.md#pandas.Index.is_monotonic_increasing) | Return a boolean if the values are equal or increasing. |
| [`is_unique`](pandas.Index.is_unique.md#pandas.Index.is_unique) | Return if the index has unique values. |
| [`name`](pandas.Index.name.md#pandas.Index.name) | Return Index or MultiIndex name. |
| [`names`](pandas.Index.names.md#pandas.Index.names) |  |
| [`nbytes`](pandas.Index.nbytes.md#pandas.Index.nbytes) | Return the number of bytes in the underlying data. |
| [`ndim`](pandas.Index.ndim.md#pandas.Index.ndim) | Number of dimensions of the underlying data, by definition 1. |
| `nlevels` | Number of levels. |
| [`shape`](pandas.Index.shape.md#pandas.Index.shape) | Return a tuple of the shape of the underlying data. |
| [`size`](pandas.Index.size.md#pandas.Index.size) | Return the number of elements in the underlying data. |
| [`values`](pandas.Index.values.md#pandas.Index.values) | Return an array representing the data in the Index. |

**Methods**

| [`all`](pandas.Index.all.md#pandas.Index.all)(\*args, \*\*kwargs) | Return whether all elements are Truthy. |
| --- | --- |
| [`any`](pandas.Index.any.md#pandas.Index.any)(\*args, \*\*kwargs) | Return whether any element is Truthy. |
| [`append`](pandas.Index.append.md#pandas.Index.append)(other) | Append a collection of Index options together. |
| [`argmax`](pandas.Index.argmax.md#pandas.Index.argmax)(\[axis, skipna\]) | Return int position of the largest value in the Series. |
| [`argmin`](pandas.Index.argmin.md#pandas.Index.argmin)(\[axis, skipna\]) | Return int position of the smallest value in the Series. |
| [`argsort`](pandas.Index.argsort.md#pandas.Index.argsort)(\*args, \*\*kwargs) | Return the integer indices that would sort the index. |
| [`asof`](pandas.Index.asof.md#pandas.Index.asof)(label) | Return the label from the index, or, if not present, the previous one. |
| [`asof_locs`](pandas.Index.asof_locs.md#pandas.Index.asof_locs)(where, mask) | Return the locations (indices) of labels in the index. |
| [`astype`](pandas.Index.astype.md#pandas.Index.astype)(dtype\[, copy\]) | Create an Index with values cast to dtypes. |
| [`copy`](pandas.Index.copy.md#pandas.Index.copy)(\[name, deep\]) | Make a copy of this object. |
| [`delete`](pandas.Index.delete.md#pandas.Index.delete)(loc) | Make new Index with passed location(-s) deleted. |
| `diff`(\[periods\]) | Computes the difference between consecutive values in the Index object. |
| [`difference`](pandas.Index.difference.md#pandas.Index.difference)(other\[, sort\]) | Return a new Index with elements of index not in *other*. |
| [`drop`](pandas.Index.drop.md#pandas.Index.drop)(labels\[, errors\]) | Make new Index with passed list of labels deleted. |
| [`drop_duplicates`](pandas.Index.drop_duplicates.md#pandas.Index.drop_duplicates)(\*\[, keep\]) | Return Index with duplicate values removed. |
| [`droplevel`](pandas.Index.droplevel.md#pandas.Index.droplevel)(\[level\]) | Return index with requested level(s) removed. |
| [`dropna`](pandas.Index.dropna.md#pandas.Index.dropna)(\[how\]) | Return Index without NA/NaN values. |
| [`duplicated`](pandas.Index.duplicated.md#pandas.Index.duplicated)(\[keep\]) | Indicate duplicate index values. |
| [`equals`](pandas.Index.equals.md#pandas.Index.equals)(other) | Determine if two Index object are equal. |
| [`factorize`](pandas.Index.factorize.md#pandas.Index.factorize)(\[sort, use_na_sentinel\]) | Encode the object as an enumerated type or categorical variable. |
| [`fillna`](pandas.Index.fillna.md#pandas.Index.fillna)(\[value, downcast\]) | Fill NA/NaN values with the specified value. |
| `format`(\[name, formatter, na_rep\]) | Render a string representation of the Index. |
| [`get_indexer`](pandas.Index.get_indexer.md#pandas.Index.get_indexer)(target\[, method, limit, tolerance\]) | Compute indexer and mask for new index given the current index. |
| [`get_indexer_for`](pandas.Index.get_indexer_for.md#pandas.Index.get_indexer_for)(target) | Guaranteed return of an indexer even when non-unique. |
| [`get_indexer_non_unique`](pandas.Index.get_indexer_non_unique.md#pandas.Index.get_indexer_non_unique)(target) | Compute indexer and mask for new index given the current index. |
| [`get_level_values`](pandas.Index.get_level_values.md#pandas.Index.get_level_values)(level) | Return an Index of values for requested level. |
| [`get_loc`](pandas.Index.get_loc.md#pandas.Index.get_loc)(key) | Get integer location, slice or boolean mask for requested label. |
| [`get_slice_bound`](pandas.Index.get_slice_bound.md#pandas.Index.get_slice_bound)(label, side) | Calculate slice bound that corresponds to given label. |
| `groupby`(values) | Group the index labels by a given array of values. |
| `holds_integer`() | (DEPRECATED) Whether the type is an integer type. |
| [`identical`](pandas.Index.identical.md#pandas.Index.identical)(other) | Similar to equals, but checks that object attributes and types are also equal. |
| `infer_objects`(\[copy\]) | If we have an object dtype, try to infer a non-object dtype. |
| [`insert`](pandas.Index.insert.md#pandas.Index.insert)(loc, item) | Make new Index inserting new item at location. |
| [`intersection`](pandas.Index.intersection.md#pandas.Index.intersection)(other\[, sort\]) | Form the intersection of two Index objects. |
| [`is_`](pandas.Index.is_.md#pandas.Index.is_)(other) | More flexible, faster check like `is` but that works through views. |
| [`is_boolean`](pandas.Index.is_boolean.md#pandas.Index.is_boolean)() | (DEPRECATED) Check if the Index only consists of booleans. |
| [`is_categorical`](pandas.Index.is_categorical.md#pandas.Index.is_categorical)() | (DEPRECATED) Check if the Index holds categorical data. |
| [`is_floating`](pandas.Index.is_floating.md#pandas.Index.is_floating)() | (DEPRECATED) Check if the Index is a floating type. |
| [`is_integer`](pandas.Index.is_integer.md#pandas.Index.is_integer)() | (DEPRECATED) Check if the Index only consists of integers. |
| [`is_interval`](pandas.Index.is_interval.md#pandas.Index.is_interval)() | (DEPRECATED) Check if the Index holds Interval objects. |
| [`is_numeric`](pandas.Index.is_numeric.md#pandas.Index.is_numeric)() | (DEPRECATED) Check if the Index only consists of numeric data. |
| [`is_object`](pandas.Index.is_object.md#pandas.Index.is_object)() | (DEPRECATED) Check if the Index is of the object dtype. |
| [`isin`](pandas.Index.isin.md#pandas.Index.isin)(values\[, level\]) | Return a boolean array where the index values are in *values*. |
| [`isna`](pandas.Index.isna.md#pandas.Index.isna)() | Detect missing values. |
| `isnull`() | Detect missing values. |
| [`item`](pandas.Index.item.md#pandas.Index.item)() | Return the first element of the underlying data as a Python scalar. |
| [`join`](pandas.Index.join.md#pandas.Index.join)(other, \*\[, how, level, ...\]) | Compute join_index and indexers to conform data structures to the new index. |
| [`map`](pandas.Index.map.md#pandas.Index.map)(mapper\[, na_action\]) | Map values using an input mapping or function. |
| [`max`](pandas.Index.max.md#pandas.Index.max)(\[axis, skipna\]) | Return the maximum value of the Index. |
| [`memory_usage`](pandas.Index.memory_usage.md#pandas.Index.memory_usage)(\[deep\]) | Memory usage of the values. |
| [`min`](pandas.Index.min.md#pandas.Index.min)(\[axis, skipna\]) | Return the minimum value of the Index. |
| [`notna`](pandas.Index.notna.md#pandas.Index.notna)() | Detect existing (non-missing) values. |
| `notnull`() | Detect existing (non-missing) values. |
| [`nunique`](pandas.Index.nunique.md#pandas.Index.nunique)(\[dropna\]) | Return number of unique elements in the object. |
| [`putmask`](pandas.Index.putmask.md#pandas.Index.putmask)(mask, value) | Return a new Index of the values set with the mask. |
| [`ravel`](pandas.Index.ravel.md#pandas.Index.ravel)(\[order\]) | Return a view on self. |
| [`reindex`](pandas.Index.reindex.md#pandas.Index.reindex)(target\[, method, level, limit, ...\]) | Create index with target's values. |
| [`rename`](pandas.Index.rename.md#pandas.Index.rename)(name, \*\[, inplace\]) | Alter Index or MultiIndex name. |
| [`repeat`](pandas.Index.repeat.md#pandas.Index.repeat)(repeats\[, axis\]) | Repeat elements of a Index. |
| `round`(\[decimals\]) | Round each value in the Index to the given number of decimals. |
| [`searchsorted`](pandas.Index.searchsorted.md#pandas.Index.searchsorted)(value\[, side, sorter\]) | Find indices where elements should be inserted to maintain order. |
| [`set_names`](pandas.Index.set_names.md#pandas.Index.set_names)(names, \*\[, level, inplace\]) | Set Index or MultiIndex name. |
| [`shift`](pandas.Index.shift.md#pandas.Index.shift)(\[periods, freq\]) | Shift index by desired number of time frequency increments. |
| [`slice_indexer`](pandas.Index.slice_indexer.md#pandas.Index.slice_indexer)(\[start, end, step\]) | Compute the slice indexer for input labels and step. |
| [`slice_locs`](pandas.Index.slice_locs.md#pandas.Index.slice_locs)(\[start, end, step\]) | Compute slice locations for input labels. |
| `sort`(\*args, \*\*kwargs) | Use sort_values instead. |
| [`sort_values`](pandas.Index.sort_values.md#pandas.Index.sort_values)(\*\[, return_indexer, ascending, ...\]) | Return a sorted copy of the index. |
| `sortlevel`(\[level, ascending, ...\]) | For internal compatibility with the Index API. |
| [`symmetric_difference`](pandas.Index.symmetric_difference.md#pandas.Index.symmetric_difference)(other\[, result_name, sort\]) | Compute the symmetric difference of two Index objects. |
| [`take`](pandas.Index.take.md#pandas.Index.take)(indices\[, axis, allow_fill, fill_value\]) | Return a new Index of the values selected by the indices. |
| `to_flat_index`() | Identity method. |
| [`to_frame`](pandas.Index.to_frame.md#pandas.Index.to_frame)(\[index, name\]) | Create a DataFrame with a column containing the Index. |
| [`to_list`](pandas.Index.to_list.md#pandas.Index.to_list)() | Return a list of the values. |
| `to_numpy`(\[dtype, copy, na_value\]) | A NumPy ndarray representing the values in this Series or Index. |
| [`to_series`](pandas.Index.to_series.md#pandas.Index.to_series)(\[index, name\]) | Create a Series with both index and values equal to the index keys. |
| `tolist`() | Return a list of the values. |
| `transpose`(\*args, \*\*kwargs) | Return the transpose, which is by definition self. |
| [`union`](pandas.Index.union.md#pandas.Index.union)(other\[, sort\]) | Form the union of two Index objects. |
| [`unique`](pandas.Index.unique.md#pandas.Index.unique)(\[level\]) | Return unique values in the index. |
| [`value_counts`](pandas.Index.value_counts.md#pandas.Index.value_counts)(\[normalize, sort, ascending, ...\]) | Return a Series containing counts of unique values. |
| [`view`](pandas.Index.view.md#pandas.Index.view)(\[cls\]) |  |
| [`where`](pandas.Index.where.md#pandas.Index.where)(cond\[, other\]) | Replace values where the condition is False. |
