[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » Index objects

# Index objects

## Index

**Many of these methods or variants thereof are available on the objects that contain an index (Series/DataFrame) and those should most likely be used before calling these methods directly.**

| [`Index`](api/pandas.Index.md#pandas.Index)(\[data, dtype, copy, name, tupleize_cols\]) | Immutable sequence used for indexing and alignment. |
| --- | --- |

### Properties

| [`Index.values`](api/pandas.Index.values.md#pandas.Index.values) | Return an array representing the data in the Index. |
| --- | --- |
| [`Index.is_monotonic_increasing`](api/pandas.Index.is_monotonic_increasing.md#pandas.Index.is_monotonic_increasing) | Return a boolean if the values are equal or increasing. |
| [`Index.is_monotonic_decreasing`](api/pandas.Index.is_monotonic_decreasing.md#pandas.Index.is_monotonic_decreasing) | Return a boolean if the values are equal or decreasing. |
| [`Index.is_unique`](api/pandas.Index.is_unique.md#pandas.Index.is_unique) | Return if the index has unique values. |
| [`Index.has_duplicates`](api/pandas.Index.has_duplicates.md#pandas.Index.has_duplicates) | Check if the Index has duplicate values. |
| [`Index.hasnans`](api/pandas.Index.hasnans.md#pandas.Index.hasnans) | Return True if there are any NaNs. |
| [`Index.dtype`](api/pandas.Index.dtype.md#pandas.Index.dtype) | Return the dtype object of the underlying data. |
| [`Index.inferred_type`](api/pandas.Index.inferred_type.md#pandas.Index.inferred_type) | Return a string of the type inferred from the values. |
| [`Index.shape`](api/pandas.Index.shape.md#pandas.Index.shape) | Return a tuple of the shape of the underlying data. |
| [`Index.name`](api/pandas.Index.name.md#pandas.Index.name) | Return Index or MultiIndex name. |
| [`Index.names`](api/pandas.Index.names.md#pandas.Index.names) |  |
| [`Index.nbytes`](api/pandas.Index.nbytes.md#pandas.Index.nbytes) | Return the number of bytes in the underlying data. |
| [`Index.ndim`](api/pandas.Index.ndim.md#pandas.Index.ndim) | Number of dimensions of the underlying data, by definition 1. |
| [`Index.size`](api/pandas.Index.size.md#pandas.Index.size) | Return the number of elements in the underlying data. |
| [`Index.empty`](api/pandas.Index.empty.md#pandas.Index.empty) |  |
| [`Index.T`](api/pandas.Index.T.md#pandas.Index.T) | Return the transpose, which is by definition self. |
| [`Index.memory_usage`](api/pandas.Index.memory_usage.md#pandas.Index.memory_usage)(\[deep\]) | Memory usage of the values. |

### Modifying and computations

| [`Index.all`](api/pandas.Index.all.md#pandas.Index.all)(\*args, \*\*kwargs) | Return whether all elements are Truthy. |
| --- | --- |
| [`Index.any`](api/pandas.Index.any.md#pandas.Index.any)(\*args, \*\*kwargs) | Return whether any element is Truthy. |
| [`Index.argmin`](api/pandas.Index.argmin.md#pandas.Index.argmin)(\[axis, skipna\]) | Return int position of the smallest value in the Series. |
| [`Index.argmax`](api/pandas.Index.argmax.md#pandas.Index.argmax)(\[axis, skipna\]) | Return int position of the largest value in the Series. |
| [`Index.copy`](api/pandas.Index.copy.md#pandas.Index.copy)(\[name, deep\]) | Make a copy of this object. |
| [`Index.delete`](api/pandas.Index.delete.md#pandas.Index.delete)(loc) | Make new Index with passed location(-s) deleted. |
| [`Index.drop`](api/pandas.Index.drop.md#pandas.Index.drop)(labels\[, errors\]) | Make new Index with passed list of labels deleted. |
| [`Index.drop_duplicates`](api/pandas.Index.drop_duplicates.md#pandas.Index.drop_duplicates)(\*\[, keep\]) | Return Index with duplicate values removed. |
| [`Index.duplicated`](api/pandas.Index.duplicated.md#pandas.Index.duplicated)(\[keep\]) | Indicate duplicate index values. |
| [`Index.equals`](api/pandas.Index.equals.md#pandas.Index.equals)(other) | Determine if two Index object are equal. |
| [`Index.factorize`](api/pandas.Index.factorize.md#pandas.Index.factorize)(\[sort, use_na_sentinel\]) | Encode the object as an enumerated type or categorical variable. |
| [`Index.identical`](api/pandas.Index.identical.md#pandas.Index.identical)(other) | Similar to equals, but checks that object attributes and types are also equal. |
| [`Index.insert`](api/pandas.Index.insert.md#pandas.Index.insert)(loc, item) | Make new Index inserting new item at location. |
| [`Index.is_`](api/pandas.Index.is_.md#pandas.Index.is_)(other) | More flexible, faster check like `is` but that works through views. |
| [`Index.is_boolean`](api/pandas.Index.is_boolean.md#pandas.Index.is_boolean)() | (DEPRECATED) Check if the Index only consists of booleans. |
| [`Index.is_categorical`](api/pandas.Index.is_categorical.md#pandas.Index.is_categorical)() | (DEPRECATED) Check if the Index holds categorical data. |
| [`Index.is_floating`](api/pandas.Index.is_floating.md#pandas.Index.is_floating)() | (DEPRECATED) Check if the Index is a floating type. |
| [`Index.is_integer`](api/pandas.Index.is_integer.md#pandas.Index.is_integer)() | (DEPRECATED) Check if the Index only consists of integers. |
| [`Index.is_interval`](api/pandas.Index.is_interval.md#pandas.Index.is_interval)() | (DEPRECATED) Check if the Index holds Interval objects. |
| [`Index.is_numeric`](api/pandas.Index.is_numeric.md#pandas.Index.is_numeric)() | (DEPRECATED) Check if the Index only consists of numeric data. |
| [`Index.is_object`](api/pandas.Index.is_object.md#pandas.Index.is_object)() | (DEPRECATED) Check if the Index is of the object dtype. |
| [`Index.min`](api/pandas.Index.min.md#pandas.Index.min)(\[axis, skipna\]) | Return the minimum value of the Index. |
| [`Index.max`](api/pandas.Index.max.md#pandas.Index.max)(\[axis, skipna\]) | Return the maximum value of the Index. |
| [`Index.reindex`](api/pandas.Index.reindex.md#pandas.Index.reindex)(target\[, method, level, ...\]) | Create index with target's values. |
| [`Index.rename`](api/pandas.Index.rename.md#pandas.Index.rename)(name, \*\[, inplace\]) | Alter Index or MultiIndex name. |
| [`Index.repeat`](api/pandas.Index.repeat.md#pandas.Index.repeat)(repeats\[, axis\]) | Repeat elements of a Index. |
| [`Index.where`](api/pandas.Index.where.md#pandas.Index.where)(cond\[, other\]) | Replace values where the condition is False. |
| [`Index.take`](api/pandas.Index.take.md#pandas.Index.take)(indices\[, axis, allow_fill, ...\]) | Return a new Index of the values selected by the indices. |
| [`Index.putmask`](api/pandas.Index.putmask.md#pandas.Index.putmask)(mask, value) | Return a new Index of the values set with the mask. |
| [`Index.unique`](api/pandas.Index.unique.md#pandas.Index.unique)(\[level\]) | Return unique values in the index. |
| [`Index.nunique`](api/pandas.Index.nunique.md#pandas.Index.nunique)(\[dropna\]) | Return number of unique elements in the object. |
| [`Index.value_counts`](api/pandas.Index.value_counts.md#pandas.Index.value_counts)(\[normalize, sort, ...\]) | Return a Series containing counts of unique values. |

### Compatibility with MultiIndex

| [`Index.set_names`](api/pandas.Index.set_names.md#pandas.Index.set_names)(names, \*\[, level, inplace\]) | Set Index or MultiIndex name. |
| --- | --- |
| [`Index.droplevel`](api/pandas.Index.droplevel.md#pandas.Index.droplevel)(\[level\]) | Return index with requested level(s) removed. |

### Missing values

| [`Index.fillna`](api/pandas.Index.fillna.md#pandas.Index.fillna)(\[value, downcast\]) | Fill NA/NaN values with the specified value. |
| --- | --- |
| [`Index.dropna`](api/pandas.Index.dropna.md#pandas.Index.dropna)(\[how\]) | Return Index without NA/NaN values. |
| [`Index.isna`](api/pandas.Index.isna.md#pandas.Index.isna)() | Detect missing values. |
| [`Index.notna`](api/pandas.Index.notna.md#pandas.Index.notna)() | Detect existing (non-missing) values. |

### Conversion

| [`Index.astype`](api/pandas.Index.astype.md#pandas.Index.astype)(dtype\[, copy\]) | Create an Index with values cast to dtypes. |
| --- | --- |
| [`Index.item`](api/pandas.Index.item.md#pandas.Index.item)() | Return the first element of the underlying data as a Python scalar. |
| [`Index.map`](api/pandas.Index.map.md#pandas.Index.map)(mapper\[, na_action\]) | Map values using an input mapping or function. |
| [`Index.ravel`](api/pandas.Index.ravel.md#pandas.Index.ravel)(\[order\]) | Return a view on self. |
| [`Index.to_list`](api/pandas.Index.to_list.md#pandas.Index.to_list)() | Return a list of the values. |
| [`Index.to_series`](api/pandas.Index.to_series.md#pandas.Index.to_series)(\[index, name\]) | Create a Series with both index and values equal to the index keys. |
| [`Index.to_frame`](api/pandas.Index.to_frame.md#pandas.Index.to_frame)(\[index, name\]) | Create a DataFrame with a column containing the Index. |
| [`Index.view`](api/pandas.Index.view.md#pandas.Index.view)(\[cls\]) |  |

### Sorting

| [`Index.argsort`](api/pandas.Index.argsort.md#pandas.Index.argsort)(\*args, \*\*kwargs) | Return the integer indices that would sort the index. |
| --- | --- |
| [`Index.searchsorted`](api/pandas.Index.searchsorted.md#pandas.Index.searchsorted)(value\[, side, sorter\]) | Find indices where elements should be inserted to maintain order. |
| [`Index.sort_values`](api/pandas.Index.sort_values.md#pandas.Index.sort_values)(\*\[, return_indexer, ...\]) | Return a sorted copy of the index. |

### Time-specific operations

| [`Index.shift`](api/pandas.Index.shift.md#pandas.Index.shift)(\[periods, freq\]) | Shift index by desired number of time frequency increments. |
| --- | --- |

### Combining / joining / set operations

| [`Index.append`](api/pandas.Index.append.md#pandas.Index.append)(other) | Append a collection of Index options together. |
| --- | --- |
| [`Index.join`](api/pandas.Index.join.md#pandas.Index.join)(other, \*\[, how, level, ...\]) | Compute join_index and indexers to conform data structures to the new index. |
| [`Index.intersection`](api/pandas.Index.intersection.md#pandas.Index.intersection)(other\[, sort\]) | Form the intersection of two Index objects. |
| [`Index.union`](api/pandas.Index.union.md#pandas.Index.union)(other\[, sort\]) | Form the union of two Index objects. |
| [`Index.difference`](api/pandas.Index.difference.md#pandas.Index.difference)(other\[, sort\]) | Return a new Index with elements of index not in *other*. |
| [`Index.symmetric_difference`](api/pandas.Index.symmetric_difference.md#pandas.Index.symmetric_difference)(other\[, ...\]) | Compute the symmetric difference of two Index objects. |

### Selecting

| [`Index.asof`](api/pandas.Index.asof.md#pandas.Index.asof)(label) | Return the label from the index, or, if not present, the previous one. |
| --- | --- |
| [`Index.asof_locs`](api/pandas.Index.asof_locs.md#pandas.Index.asof_locs)(where, mask) | Return the locations (indices) of labels in the index. |
| [`Index.get_indexer`](api/pandas.Index.get_indexer.md#pandas.Index.get_indexer)(target\[, method, limit, ...\]) | Compute indexer and mask for new index given the current index. |
| [`Index.get_indexer_for`](api/pandas.Index.get_indexer_for.md#pandas.Index.get_indexer_for)(target) | Guaranteed return of an indexer even when non-unique. |
| [`Index.get_indexer_non_unique`](api/pandas.Index.get_indexer_non_unique.md#pandas.Index.get_indexer_non_unique)(target) | Compute indexer and mask for new index given the current index. |
| [`Index.get_level_values`](api/pandas.Index.get_level_values.md#pandas.Index.get_level_values)(level) | Return an Index of values for requested level. |
| [`Index.get_loc`](api/pandas.Index.get_loc.md#pandas.Index.get_loc)(key) | Get integer location, slice or boolean mask for requested label. |
| [`Index.get_slice_bound`](api/pandas.Index.get_slice_bound.md#pandas.Index.get_slice_bound)(label, side) | Calculate slice bound that corresponds to given label. |
| [`Index.isin`](api/pandas.Index.isin.md#pandas.Index.isin)(values\[, level\]) | Return a boolean array where the index values are in *values*. |
| [`Index.slice_indexer`](api/pandas.Index.slice_indexer.md#pandas.Index.slice_indexer)(\[start, end, step\]) | Compute the slice indexer for input labels and step. |
| [`Index.slice_locs`](api/pandas.Index.slice_locs.md#pandas.Index.slice_locs)(\[start, end, step\]) | Compute slice locations for input labels. |

## Numeric Index

| [`RangeIndex`](api/pandas.RangeIndex.md#pandas.RangeIndex)(\[start, stop, step, dtype, copy, ...\]) | Immutable Index implementing a monotonic integer range. |
| --- | --- |

| [`RangeIndex.start`](api/pandas.RangeIndex.start.md#pandas.RangeIndex.start) | The value of the *start* parameter (`0` if this was not supplied). |
| --- | --- |
| [`RangeIndex.stop`](api/pandas.RangeIndex.stop.md#pandas.RangeIndex.stop) | The value of the *stop* parameter. |
| [`RangeIndex.step`](api/pandas.RangeIndex.step.md#pandas.RangeIndex.step) | The value of the *step* parameter (`1` if this was not supplied). |
| [`RangeIndex.from_range`](api/pandas.RangeIndex.from_range.md#pandas.RangeIndex.from_range)(data\[, name, dtype\]) | Create [`pandas.RangeIndex`](api/pandas.RangeIndex.md#pandas.RangeIndex) from a `range` object. |

## CategoricalIndex

| [`CategoricalIndex`](api/pandas.CategoricalIndex.md#pandas.CategoricalIndex)(\[data, categories, ...\]) | Index based on an underlying [`Categorical`](api/pandas.Categorical.md#pandas.Categorical). |
| --- | --- |

### Categorical components

| [`CategoricalIndex.codes`](api/pandas.CategoricalIndex.codes.md#pandas.CategoricalIndex.codes) | The category codes of this categorical index. |
| --- | --- |
| [`CategoricalIndex.categories`](api/pandas.CategoricalIndex.categories.md#pandas.CategoricalIndex.categories) | The categories of this categorical. |
| [`CategoricalIndex.ordered`](api/pandas.CategoricalIndex.ordered.md#pandas.CategoricalIndex.ordered) | Whether the categories have an ordered relationship. |
| [`CategoricalIndex.rename_categories`](api/pandas.CategoricalIndex.rename_categories.md#pandas.CategoricalIndex.rename_categories)(\*args, ...) | Rename categories. |
| [`CategoricalIndex.reorder_categories`](api/pandas.CategoricalIndex.reorder_categories.md#pandas.CategoricalIndex.reorder_categories)(\*args, ...) | Reorder categories as specified in new_categories. |
| [`CategoricalIndex.add_categories`](api/pandas.CategoricalIndex.add_categories.md#pandas.CategoricalIndex.add_categories)(\*args, \*\*kwargs) | Add new categories. |
| [`CategoricalIndex.remove_categories`](api/pandas.CategoricalIndex.remove_categories.md#pandas.CategoricalIndex.remove_categories)(\*args, ...) | Remove the specified categories. |
| [`CategoricalIndex.remove_unused_categories`](api/pandas.CategoricalIndex.remove_unused_categories.md#pandas.CategoricalIndex.remove_unused_categories)(...) | Remove categories which are not used. |
| [`CategoricalIndex.set_categories`](api/pandas.CategoricalIndex.set_categories.md#pandas.CategoricalIndex.set_categories)(\*args, \*\*kwargs) | Set the categories to the specified new categories. |
| [`CategoricalIndex.as_ordered`](api/pandas.CategoricalIndex.as_ordered.md#pandas.CategoricalIndex.as_ordered)(\*args, \*\*kwargs) | Set the Categorical to be ordered. |
| [`CategoricalIndex.as_unordered`](api/pandas.CategoricalIndex.as_unordered.md#pandas.CategoricalIndex.as_unordered)(\*args, \*\*kwargs) | Set the Categorical to be unordered. |

### Modifying and computations

| [`CategoricalIndex.map`](api/pandas.CategoricalIndex.map.md#pandas.CategoricalIndex.map)(mapper\[, na_action\]) | Map values using input an input mapping or function. |
| --- | --- |
| [`CategoricalIndex.equals`](api/pandas.CategoricalIndex.equals.md#pandas.CategoricalIndex.equals)(other) | Determine if two CategoricalIndex objects contain the same elements. |

## IntervalIndex

| [`IntervalIndex`](api/pandas.IntervalIndex.md#pandas.IntervalIndex)(data\[, closed, dtype, copy, ...\]) | Immutable index of intervals that are closed on the same side. |
| --- | --- |

### IntervalIndex components

| [`IntervalIndex.from_arrays`](api/pandas.IntervalIndex.from_arrays.md#pandas.IntervalIndex.from_arrays)(left, right\[, ...\]) | Construct from two arrays defining the left and right bounds. |
| --- | --- |
| [`IntervalIndex.from_tuples`](api/pandas.IntervalIndex.from_tuples.md#pandas.IntervalIndex.from_tuples)(data\[, closed, ...\]) | Construct an IntervalIndex from an array-like of tuples. |
| [`IntervalIndex.from_breaks`](api/pandas.IntervalIndex.from_breaks.md#pandas.IntervalIndex.from_breaks)(breaks\[, closed, ...\]) | Construct an IntervalIndex from an array of splits. |
| [`IntervalIndex.left`](api/pandas.IntervalIndex.left.md#pandas.IntervalIndex.left) |  |
| [`IntervalIndex.right`](api/pandas.IntervalIndex.right.md#pandas.IntervalIndex.right) |  |
| [`IntervalIndex.mid`](api/pandas.IntervalIndex.mid.md#pandas.IntervalIndex.mid) |  |
| [`IntervalIndex.closed`](api/pandas.IntervalIndex.closed.md#pandas.IntervalIndex.closed) | String describing the inclusive side the intervals. |
| [`IntervalIndex.length`](api/pandas.IntervalIndex.length.md#pandas.IntervalIndex.length) |  |
| [`IntervalIndex.values`](api/pandas.IntervalIndex.values.md#pandas.IntervalIndex.values) | Return an array representing the data in the Index. |
| [`IntervalIndex.is_empty`](api/pandas.IntervalIndex.is_empty.md#pandas.IntervalIndex.is_empty) | Indicates if an interval is empty, meaning it contains no points. |
| [`IntervalIndex.is_non_overlapping_monotonic`](api/pandas.IntervalIndex.is_non_overlapping_monotonic.md#pandas.IntervalIndex.is_non_overlapping_monotonic) | Return a boolean whether the IntervalArray is non-overlapping and monotonic. |
| [`IntervalIndex.is_overlapping`](api/pandas.IntervalIndex.is_overlapping.md#pandas.IntervalIndex.is_overlapping) | Return True if the IntervalIndex has overlapping intervals, else False. |
| [`IntervalIndex.get_loc`](api/pandas.IntervalIndex.get_loc.md#pandas.IntervalIndex.get_loc)(key) | Get integer location, slice or boolean mask for requested label. |
| [`IntervalIndex.get_indexer`](api/pandas.IntervalIndex.get_indexer.md#pandas.IntervalIndex.get_indexer)(target\[, method, ...\]) | Compute indexer and mask for new index given the current index. |
| [`IntervalIndex.set_closed`](api/pandas.IntervalIndex.set_closed.md#pandas.IntervalIndex.set_closed)(\*args, \*\*kwargs) | Return an identical IntervalArray closed on the specified side. |
| [`IntervalIndex.contains`](api/pandas.IntervalIndex.contains.md#pandas.IntervalIndex.contains)(\*args, \*\*kwargs) | Check elementwise if the Intervals contain the value. |
| [`IntervalIndex.overlaps`](api/pandas.IntervalIndex.overlaps.md#pandas.IntervalIndex.overlaps)(\*args, \*\*kwargs) | Check elementwise if an Interval overlaps the values in the IntervalArray. |
| [`IntervalIndex.to_tuples`](api/pandas.IntervalIndex.to_tuples.md#pandas.IntervalIndex.to_tuples)(\*args, \*\*kwargs) | Return an ndarray (if self is IntervalArray) or Index (if self is IntervalIndex) of tuples of the form (left, right). |

## MultiIndex

| [`MultiIndex`](api/pandas.MultiIndex.md#pandas.MultiIndex)(\[levels, codes, sortorder, ...\]) | A multi-level, or hierarchical, index object for pandas objects. |
| --- | --- |

### MultiIndex constructors

| [`MultiIndex.from_arrays`](api/pandas.MultiIndex.from_arrays.md#pandas.MultiIndex.from_arrays)(arrays\[, sortorder, ...\]) | Convert arrays to MultiIndex. |
| --- | --- |
| [`MultiIndex.from_tuples`](api/pandas.MultiIndex.from_tuples.md#pandas.MultiIndex.from_tuples)(tuples\[, sortorder, ...\]) | Convert list of tuples to MultiIndex. |
| [`MultiIndex.from_product`](api/pandas.MultiIndex.from_product.md#pandas.MultiIndex.from_product)(iterables\[, ...\]) | Make a MultiIndex from the cartesian product of multiple iterables. |
| [`MultiIndex.from_frame`](api/pandas.MultiIndex.from_frame.md#pandas.MultiIndex.from_frame)(df\[, sortorder, names\]) | Make a MultiIndex from a DataFrame. |

### MultiIndex properties

| [`MultiIndex.names`](api/pandas.MultiIndex.names.md#pandas.MultiIndex.names) | Names of levels in MultiIndex. |
| --- | --- |
| [`MultiIndex.levels`](api/pandas.MultiIndex.levels.md#pandas.MultiIndex.levels) | Levels of the MultiIndex. |
| [`MultiIndex.codes`](api/pandas.MultiIndex.codes.md#pandas.MultiIndex.codes) |  |
| [`MultiIndex.nlevels`](api/pandas.MultiIndex.nlevels.md#pandas.MultiIndex.nlevels) | Integer number of levels in this MultiIndex. |
| [`MultiIndex.levshape`](api/pandas.MultiIndex.levshape.md#pandas.MultiIndex.levshape) | A tuple with the length of each level. |
| [`MultiIndex.dtypes`](api/pandas.MultiIndex.dtypes.md#pandas.MultiIndex.dtypes) | Return the dtypes as a Series for the underlying MultiIndex. |

### MultiIndex components

| [`MultiIndex.set_levels`](api/pandas.MultiIndex.set_levels.md#pandas.MultiIndex.set_levels)(levels, \*\[, level, ...\]) | Set new levels on MultiIndex. |
| --- | --- |
| [`MultiIndex.set_codes`](api/pandas.MultiIndex.set_codes.md#pandas.MultiIndex.set_codes)(codes, \*\[, level, ...\]) | Set new codes on MultiIndex. |
| [`MultiIndex.to_flat_index`](api/pandas.MultiIndex.to_flat_index.md#pandas.MultiIndex.to_flat_index)() | Convert a MultiIndex to an Index of Tuples containing the level values. |
| [`MultiIndex.to_frame`](api/pandas.MultiIndex.to_frame.md#pandas.MultiIndex.to_frame)(\[index, name, ...\]) | Create a DataFrame with the levels of the MultiIndex as columns. |
| [`MultiIndex.sortlevel`](api/pandas.MultiIndex.sortlevel.md#pandas.MultiIndex.sortlevel)(\[level, ascending, ...\]) | Sort MultiIndex at the requested level. |
| [`MultiIndex.droplevel`](api/pandas.MultiIndex.droplevel.md#pandas.MultiIndex.droplevel)(\[level\]) | Return index with requested level(s) removed. |
| [`MultiIndex.swaplevel`](api/pandas.MultiIndex.swaplevel.md#pandas.MultiIndex.swaplevel)(\[i, j\]) | Swap level i with level j. |
| [`MultiIndex.reorder_levels`](api/pandas.MultiIndex.reorder_levels.md#pandas.MultiIndex.reorder_levels)(order) | Rearrange levels using input order. |
| [`MultiIndex.remove_unused_levels`](api/pandas.MultiIndex.remove_unused_levels.md#pandas.MultiIndex.remove_unused_levels)() | Create new MultiIndex from current that removes unused levels. |
| [`MultiIndex.drop`](api/pandas.MultiIndex.drop.md#pandas.MultiIndex.drop)(codes\[, level, errors\]) | Make a new [`pandas.MultiIndex`](api/pandas.MultiIndex.md#pandas.MultiIndex) with the passed list of codes deleted. |
| [`MultiIndex.copy`](api/pandas.MultiIndex.copy.md#pandas.MultiIndex.copy)(\[names, deep, name\]) | Make a copy of this object. |
| [`MultiIndex.append`](api/pandas.MultiIndex.append.md#pandas.MultiIndex.append)(other) | Append a collection of Index options together. |
| [`MultiIndex.truncate`](api/pandas.MultiIndex.truncate.md#pandas.MultiIndex.truncate)(\[before, after\]) | Slice index between two labels / tuples, return new MultiIndex. |

### MultiIndex selecting

| [`MultiIndex.get_loc`](api/pandas.MultiIndex.get_loc.md#pandas.MultiIndex.get_loc)(key) | Get location for a label or a tuple of labels. |
| --- | --- |
| [`MultiIndex.get_locs`](api/pandas.MultiIndex.get_locs.md#pandas.MultiIndex.get_locs)(seq) | Get location for a sequence of labels. |
| [`MultiIndex.get_loc_level`](api/pandas.MultiIndex.get_loc_level.md#pandas.MultiIndex.get_loc_level)(key\[, level, ...\]) | Get location and sliced index for requested label(s)/level(s). |
| [`MultiIndex.get_indexer`](api/pandas.MultiIndex.get_indexer.md#pandas.MultiIndex.get_indexer)(target\[, method, ...\]) | Compute indexer and mask for new index given the current index. |
| [`MultiIndex.get_level_values`](api/pandas.MultiIndex.get_level_values.md#pandas.MultiIndex.get_level_values)(level) | Return vector of label values for requested level. |

| [`IndexSlice`](api/pandas.IndexSlice.md#pandas.IndexSlice) | Create an object to more easily perform multi-index slicing. |
| --- | --- |

## DatetimeIndex

| [`DatetimeIndex`](api/pandas.DatetimeIndex.md#pandas.DatetimeIndex)(\[data, freq, tz, normalize, ...\]) | Immutable ndarray-like of datetime64 data. |
| --- | --- |

### Time/date components

| [`DatetimeIndex.year`](api/pandas.DatetimeIndex.year.md#pandas.DatetimeIndex.year) | The year of the datetime. |
| --- | --- |
| [`DatetimeIndex.month`](api/pandas.DatetimeIndex.month.md#pandas.DatetimeIndex.month) | The month as January=1, December=12. |
| [`DatetimeIndex.day`](api/pandas.DatetimeIndex.day.md#pandas.DatetimeIndex.day) | The day of the datetime. |
| [`DatetimeIndex.hour`](api/pandas.DatetimeIndex.hour.md#pandas.DatetimeIndex.hour) | The hours of the datetime. |
| [`DatetimeIndex.minute`](api/pandas.DatetimeIndex.minute.md#pandas.DatetimeIndex.minute) | The minutes of the datetime. |
| [`DatetimeIndex.second`](api/pandas.DatetimeIndex.second.md#pandas.DatetimeIndex.second) | The seconds of the datetime. |
| [`DatetimeIndex.microsecond`](api/pandas.DatetimeIndex.microsecond.md#pandas.DatetimeIndex.microsecond) | The microseconds of the datetime. |
| [`DatetimeIndex.nanosecond`](api/pandas.DatetimeIndex.nanosecond.md#pandas.DatetimeIndex.nanosecond) | The nanoseconds of the datetime. |
| [`DatetimeIndex.date`](api/pandas.DatetimeIndex.date.md#pandas.DatetimeIndex.date) | Returns numpy array of python [`datetime.date`](https://docs.python.org/3/library/datetime.html#datetime.date) objects. |
| [`DatetimeIndex.time`](api/pandas.DatetimeIndex.time.md#pandas.DatetimeIndex.time) | Returns numpy array of [`datetime.time`](https://docs.python.org/3/library/datetime.html#datetime.time) objects. |
| [`DatetimeIndex.timetz`](api/pandas.DatetimeIndex.timetz.md#pandas.DatetimeIndex.timetz) | Returns numpy array of [`datetime.time`](https://docs.python.org/3/library/datetime.html#datetime.time) objects with timezones. |
| [`DatetimeIndex.dayofyear`](api/pandas.DatetimeIndex.dayofyear.md#pandas.DatetimeIndex.dayofyear) | The ordinal day of the year. |
| [`DatetimeIndex.day_of_year`](api/pandas.DatetimeIndex.day_of_year.md#pandas.DatetimeIndex.day_of_year) | The ordinal day of the year. |
| [`DatetimeIndex.dayofweek`](api/pandas.DatetimeIndex.dayofweek.md#pandas.DatetimeIndex.dayofweek) | The day of the week with Monday=0, Sunday=6. |
| [`DatetimeIndex.day_of_week`](api/pandas.DatetimeIndex.day_of_week.md#pandas.DatetimeIndex.day_of_week) | The day of the week with Monday=0, Sunday=6. |
| [`DatetimeIndex.weekday`](api/pandas.DatetimeIndex.weekday.md#pandas.DatetimeIndex.weekday) | The day of the week with Monday=0, Sunday=6. |
| [`DatetimeIndex.quarter`](api/pandas.DatetimeIndex.quarter.md#pandas.DatetimeIndex.quarter) | The quarter of the date. |
| [`DatetimeIndex.tz`](api/pandas.DatetimeIndex.tz.md#pandas.DatetimeIndex.tz) | Return the timezone. |
| [`DatetimeIndex.freq`](api/pandas.DatetimeIndex.freq.md#pandas.DatetimeIndex.freq) |  |
| [`DatetimeIndex.freqstr`](api/pandas.DatetimeIndex.freqstr.md#pandas.DatetimeIndex.freqstr) | Return the frequency object as a string if it's set, otherwise None. |
| [`DatetimeIndex.is_month_start`](api/pandas.DatetimeIndex.is_month_start.md#pandas.DatetimeIndex.is_month_start) | Indicates whether the date is the first day of the month. |
| [`DatetimeIndex.is_month_end`](api/pandas.DatetimeIndex.is_month_end.md#pandas.DatetimeIndex.is_month_end) | Indicates whether the date is the last day of the month. |
| [`DatetimeIndex.is_quarter_start`](api/pandas.DatetimeIndex.is_quarter_start.md#pandas.DatetimeIndex.is_quarter_start) | Indicator for whether the date is the first day of a quarter. |
| [`DatetimeIndex.is_quarter_end`](api/pandas.DatetimeIndex.is_quarter_end.md#pandas.DatetimeIndex.is_quarter_end) | Indicator for whether the date is the last day of a quarter. |
| [`DatetimeIndex.is_year_start`](api/pandas.DatetimeIndex.is_year_start.md#pandas.DatetimeIndex.is_year_start) | Indicate whether the date is the first day of a year. |
| [`DatetimeIndex.is_year_end`](api/pandas.DatetimeIndex.is_year_end.md#pandas.DatetimeIndex.is_year_end) | Indicate whether the date is the last day of the year. |
| [`DatetimeIndex.is_leap_year`](api/pandas.DatetimeIndex.is_leap_year.md#pandas.DatetimeIndex.is_leap_year) | Boolean indicator if the date belongs to a leap year. |
| [`DatetimeIndex.inferred_freq`](api/pandas.DatetimeIndex.inferred_freq.md#pandas.DatetimeIndex.inferred_freq) | Tries to return a string representing a frequency generated by infer_freq. |

### Selecting

| [`DatetimeIndex.indexer_at_time`](api/pandas.DatetimeIndex.indexer_at_time.md#pandas.DatetimeIndex.indexer_at_time)(time\[, asof\]) | Return index locations of values at particular time of day. |
| --- | --- |
| [`DatetimeIndex.indexer_between_time`](api/pandas.DatetimeIndex.indexer_between_time.md#pandas.DatetimeIndex.indexer_between_time)(...\[, ...\]) | Return index locations of values between particular times of day. |

### Time-specific operations

| [`DatetimeIndex.normalize`](api/pandas.DatetimeIndex.normalize.md#pandas.DatetimeIndex.normalize)(\*args, \*\*kwargs) | Convert times to midnight. |
| --- | --- |
| [`DatetimeIndex.strftime`](api/pandas.DatetimeIndex.strftime.md#pandas.DatetimeIndex.strftime)(date_format) | Convert to Index using specified date_format. |
| [`DatetimeIndex.snap`](api/pandas.DatetimeIndex.snap.md#pandas.DatetimeIndex.snap)(\[freq\]) | Snap time stamps to nearest occurring frequency. |
| [`DatetimeIndex.tz_convert`](api/pandas.DatetimeIndex.tz_convert.md#pandas.DatetimeIndex.tz_convert)(tz) | Convert tz-aware Datetime Array/Index from one time zone to another. |
| [`DatetimeIndex.tz_localize`](api/pandas.DatetimeIndex.tz_localize.md#pandas.DatetimeIndex.tz_localize)(tz\[, ambiguous, ...\]) | Localize tz-naive Datetime Array/Index to tz-aware Datetime Array/Index. |
| [`DatetimeIndex.round`](api/pandas.DatetimeIndex.round.md#pandas.DatetimeIndex.round)(\*args, \*\*kwargs) | Perform round operation on the data to the specified *freq*. |
| [`DatetimeIndex.floor`](api/pandas.DatetimeIndex.floor.md#pandas.DatetimeIndex.floor)(\*args, \*\*kwargs) | Perform floor operation on the data to the specified *freq*. |
| [`DatetimeIndex.ceil`](api/pandas.DatetimeIndex.ceil.md#pandas.DatetimeIndex.ceil)(\*args, \*\*kwargs) | Perform ceil operation on the data to the specified *freq*. |
| [`DatetimeIndex.month_name`](api/pandas.DatetimeIndex.month_name.md#pandas.DatetimeIndex.month_name)(\*args, \*\*kwargs) | Return the month names with specified locale. |
| [`DatetimeIndex.day_name`](api/pandas.DatetimeIndex.day_name.md#pandas.DatetimeIndex.day_name)(\*args, \*\*kwargs) | Return the day names with specified locale. |

### Conversion

| [`DatetimeIndex.as_unit`](api/pandas.DatetimeIndex.as_unit.md#pandas.DatetimeIndex.as_unit)(\*args, \*\*kwargs) | Convert to a dtype with the given unit resolution. |
| --- | --- |
| [`DatetimeIndex.to_period`](api/pandas.DatetimeIndex.to_period.md#pandas.DatetimeIndex.to_period)(\*args, \*\*kwargs) | Cast to PeriodArray/PeriodIndex at a particular frequency. |
| [`DatetimeIndex.to_pydatetime`](api/pandas.DatetimeIndex.to_pydatetime.md#pandas.DatetimeIndex.to_pydatetime)(\*args, \*\*kwargs) | Return an ndarray of `datetime.datetime` objects. |
| [`DatetimeIndex.to_series`](api/pandas.DatetimeIndex.to_series.md#pandas.DatetimeIndex.to_series)(\[index, name\]) | Create a Series with both index and values equal to the index keys. |
| [`DatetimeIndex.to_frame`](api/pandas.DatetimeIndex.to_frame.md#pandas.DatetimeIndex.to_frame)(\[index, name\]) | Create a DataFrame with a column containing the Index. |

### Methods

| [`DatetimeIndex.mean`](api/pandas.DatetimeIndex.mean.md#pandas.DatetimeIndex.mean)(\*\[, skipna, axis\]) | Return the mean value of the Array. |
| --- | --- |
| [`DatetimeIndex.std`](api/pandas.DatetimeIndex.std.md#pandas.DatetimeIndex.std)(\*args, \*\*kwargs) | Return sample standard deviation over requested axis. |

## TimedeltaIndex

| [`TimedeltaIndex`](api/pandas.TimedeltaIndex.md#pandas.TimedeltaIndex)(\[data, unit, freq, closed, ...\]) | Immutable Index of timedelta64 data. |
| --- | --- |

### Components

| [`TimedeltaIndex.days`](api/pandas.TimedeltaIndex.days.md#pandas.TimedeltaIndex.days) | Number of days for each element. |
| --- | --- |
| [`TimedeltaIndex.seconds`](api/pandas.TimedeltaIndex.seconds.md#pandas.TimedeltaIndex.seconds) | Number of seconds (>= 0 and less than 1 day) for each element. |
| [`TimedeltaIndex.microseconds`](api/pandas.TimedeltaIndex.microseconds.md#pandas.TimedeltaIndex.microseconds) | Number of microseconds (>= 0 and less than 1 second) for each element. |
| [`TimedeltaIndex.nanoseconds`](api/pandas.TimedeltaIndex.nanoseconds.md#pandas.TimedeltaIndex.nanoseconds) | Number of nanoseconds (>= 0 and less than 1 microsecond) for each element. |
| [`TimedeltaIndex.components`](api/pandas.TimedeltaIndex.components.md#pandas.TimedeltaIndex.components) | Return a DataFrame of the individual resolution components of the Timedeltas. |
| [`TimedeltaIndex.inferred_freq`](api/pandas.TimedeltaIndex.inferred_freq.md#pandas.TimedeltaIndex.inferred_freq) | Tries to return a string representing a frequency generated by infer_freq. |

### Conversion

| [`TimedeltaIndex.as_unit`](api/pandas.TimedeltaIndex.as_unit.md#pandas.TimedeltaIndex.as_unit)(unit) | Convert to a dtype with the given unit resolution. |
| --- | --- |
| [`TimedeltaIndex.to_pytimedelta`](api/pandas.TimedeltaIndex.to_pytimedelta.md#pandas.TimedeltaIndex.to_pytimedelta)(\*args, \*\*kwargs) | Return an ndarray of datetime.timedelta objects. |
| [`TimedeltaIndex.to_series`](api/pandas.TimedeltaIndex.to_series.md#pandas.TimedeltaIndex.to_series)(\[index, name\]) | Create a Series with both index and values equal to the index keys. |
| [`TimedeltaIndex.round`](api/pandas.TimedeltaIndex.round.md#pandas.TimedeltaIndex.round)(\*args, \*\*kwargs) | Perform round operation on the data to the specified *freq*. |
| [`TimedeltaIndex.floor`](api/pandas.TimedeltaIndex.floor.md#pandas.TimedeltaIndex.floor)(\*args, \*\*kwargs) | Perform floor operation on the data to the specified *freq*. |
| [`TimedeltaIndex.ceil`](api/pandas.TimedeltaIndex.ceil.md#pandas.TimedeltaIndex.ceil)(\*args, \*\*kwargs) | Perform ceil operation on the data to the specified *freq*. |
| [`TimedeltaIndex.to_frame`](api/pandas.TimedeltaIndex.to_frame.md#pandas.TimedeltaIndex.to_frame)(\[index, name\]) | Create a DataFrame with a column containing the Index. |

### Methods

| [`TimedeltaIndex.mean`](api/pandas.TimedeltaIndex.mean.md#pandas.TimedeltaIndex.mean)(\*\[, skipna, axis\]) | Return the mean value of the Array. |
| --- | --- |

## PeriodIndex

| [`PeriodIndex`](api/pandas.PeriodIndex.md#pandas.PeriodIndex)(\[data, ordinal, freq, dtype, ...\]) | Immutable ndarray holding ordinal values indicating regular periods in time. |
| --- | --- |

### Properties

| [`PeriodIndex.day`](api/pandas.PeriodIndex.day.md#pandas.PeriodIndex.day) | The days of the period. |
| --- | --- |
| [`PeriodIndex.dayofweek`](api/pandas.PeriodIndex.dayofweek.md#pandas.PeriodIndex.dayofweek) | The day of the week with Monday=0, Sunday=6. |
| [`PeriodIndex.day_of_week`](api/pandas.PeriodIndex.day_of_week.md#pandas.PeriodIndex.day_of_week) | The day of the week with Monday=0, Sunday=6. |
| [`PeriodIndex.dayofyear`](api/pandas.PeriodIndex.dayofyear.md#pandas.PeriodIndex.dayofyear) | The ordinal day of the year. |
| [`PeriodIndex.day_of_year`](api/pandas.PeriodIndex.day_of_year.md#pandas.PeriodIndex.day_of_year) | The ordinal day of the year. |
| [`PeriodIndex.days_in_month`](api/pandas.PeriodIndex.days_in_month.md#pandas.PeriodIndex.days_in_month) | The number of days in the month. |
| [`PeriodIndex.daysinmonth`](api/pandas.PeriodIndex.daysinmonth.md#pandas.PeriodIndex.daysinmonth) | The number of days in the month. |
| [`PeriodIndex.end_time`](api/pandas.PeriodIndex.end_time.md#pandas.PeriodIndex.end_time) | Get the Timestamp for the end of the period. |
| [`PeriodIndex.freq`](api/pandas.PeriodIndex.freq.md#pandas.PeriodIndex.freq) |  |
| [`PeriodIndex.freqstr`](api/pandas.PeriodIndex.freqstr.md#pandas.PeriodIndex.freqstr) | Return the frequency object as a string if it's set, otherwise None. |
| [`PeriodIndex.hour`](api/pandas.PeriodIndex.hour.md#pandas.PeriodIndex.hour) | The hour of the period. |
| [`PeriodIndex.is_leap_year`](api/pandas.PeriodIndex.is_leap_year.md#pandas.PeriodIndex.is_leap_year) | Logical indicating if the date belongs to a leap year. |
| [`PeriodIndex.minute`](api/pandas.PeriodIndex.minute.md#pandas.PeriodIndex.minute) | The minute of the period. |
| [`PeriodIndex.month`](api/pandas.PeriodIndex.month.md#pandas.PeriodIndex.month) | The month as January=1, December=12. |
| [`PeriodIndex.quarter`](api/pandas.PeriodIndex.quarter.md#pandas.PeriodIndex.quarter) | The quarter of the date. |
| [`PeriodIndex.qyear`](api/pandas.PeriodIndex.qyear.md#pandas.PeriodIndex.qyear) |  |
| [`PeriodIndex.second`](api/pandas.PeriodIndex.second.md#pandas.PeriodIndex.second) | The second of the period. |
| [`PeriodIndex.start_time`](api/pandas.PeriodIndex.start_time.md#pandas.PeriodIndex.start_time) | Get the Timestamp for the start of the period. |
| [`PeriodIndex.week`](api/pandas.PeriodIndex.week.md#pandas.PeriodIndex.week) | The week ordinal of the year. |
| [`PeriodIndex.weekday`](api/pandas.PeriodIndex.weekday.md#pandas.PeriodIndex.weekday) | The day of the week with Monday=0, Sunday=6. |
| [`PeriodIndex.weekofyear`](api/pandas.PeriodIndex.weekofyear.md#pandas.PeriodIndex.weekofyear) | The week ordinal of the year. |
| [`PeriodIndex.year`](api/pandas.PeriodIndex.year.md#pandas.PeriodIndex.year) | The year of the period. |

### Methods

| [`PeriodIndex.asfreq`](api/pandas.PeriodIndex.asfreq.md#pandas.PeriodIndex.asfreq)(\[freq, how\]) | Convert the PeriodArray to the specified frequency *freq*. |
| --- | --- |
| [`PeriodIndex.strftime`](api/pandas.PeriodIndex.strftime.md#pandas.PeriodIndex.strftime)(\*args, \*\*kwargs) | Convert to Index using specified date_format. |
| [`PeriodIndex.to_timestamp`](api/pandas.PeriodIndex.to_timestamp.md#pandas.PeriodIndex.to_timestamp)(\[freq, how\]) | Cast to DatetimeArray/Index. |
| [`PeriodIndex.from_fields`](api/pandas.PeriodIndex.from_fields.md#pandas.PeriodIndex.from_fields)(\*\[, year, quarter, ...\]) |  |
| [`PeriodIndex.from_ordinals`](api/pandas.PeriodIndex.from_ordinals.md#pandas.PeriodIndex.from_ordinals)(ordinals, \*, freq) |  |
