[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.arrays.IntervalArray

# pandas.arrays.IntervalArray

## `class pandas.arrays.IntervalArray(data, closed=None, dtype=None, copy=False, verify_integrity=True)`

Pandas array for interval data that are closed on the same side.

**Parameters:**

**data** : array-like (1-dimensional)

Array-like (ndarray, `DateTimeArray`, `TimeDeltaArray`) containing Interval objects from which to build the IntervalArray.

**closed** : {‘left’, ‘right’, ‘both’, ‘neither’}, default ‘right’

Whether the intervals are closed on the left-side, right-side, both or neither.

**dtype** : dtype or None, default None

If None, dtype will be inferred.

**copy** : bool, default False

Copy the input data.

**verify_integrity** : bool, default True

Verify that the IntervalArray is valid.

**Attributes**

| [`left`](pandas.arrays.IntervalArray.left.md#pandas.arrays.IntervalArray.left) | Return the left endpoints of each Interval in the IntervalArray as an Index. |
| --- | --- |
| [`right`](pandas.arrays.IntervalArray.right.md#pandas.arrays.IntervalArray.right) | Return the right endpoints of each Interval in the IntervalArray as an Index. |
| [`closed`](pandas.arrays.IntervalArray.closed.md#pandas.arrays.IntervalArray.closed) | String describing the inclusive side the intervals. |
| [`mid`](pandas.arrays.IntervalArray.mid.md#pandas.arrays.IntervalArray.mid) | Return the midpoint of each Interval in the IntervalArray as an Index. |
| [`length`](pandas.arrays.IntervalArray.length.md#pandas.arrays.IntervalArray.length) | Return an Index with entries denoting the length of each Interval. |
| [`is_empty`](pandas.arrays.IntervalArray.is_empty.md#pandas.arrays.IntervalArray.is_empty) | Indicates if an interval is empty, meaning it contains no points. |
| [`is_non_overlapping_monotonic`](pandas.arrays.IntervalArray.is_non_overlapping_monotonic.md#pandas.arrays.IntervalArray.is_non_overlapping_monotonic) | Return a boolean whether the IntervalArray is non-overlapping and monotonic. |

**Methods**

| [`from_arrays`](pandas.arrays.IntervalArray.from_arrays.md#pandas.arrays.IntervalArray.from_arrays)(left, right\[, closed, copy, dtype\]) | Construct from two arrays defining the left and right bounds. |
| --- | --- |
| [`from_tuples`](pandas.arrays.IntervalArray.from_tuples.md#pandas.arrays.IntervalArray.from_tuples)(data\[, closed, copy, dtype\]) | Construct an IntervalArray from an array-like of tuples. |
| [`from_breaks`](pandas.arrays.IntervalArray.from_breaks.md#pandas.arrays.IntervalArray.from_breaks)(breaks\[, closed, copy, dtype\]) | Construct an IntervalArray from an array of splits. |
| [`contains`](pandas.arrays.IntervalArray.contains.md#pandas.arrays.IntervalArray.contains)(other) | Check elementwise if the Intervals contain the value. |
| [`overlaps`](pandas.arrays.IntervalArray.overlaps.md#pandas.arrays.IntervalArray.overlaps)(other) | Check elementwise if an Interval overlaps the values in the IntervalArray. |
| [`set_closed`](pandas.arrays.IntervalArray.set_closed.md#pandas.arrays.IntervalArray.set_closed)(closed) | Return an identical IntervalArray closed on the specified side. |
| [`to_tuples`](pandas.arrays.IntervalArray.to_tuples.md#pandas.arrays.IntervalArray.to_tuples)(\[na_tuple\]) | Return an ndarray (if self is IntervalArray) or Index (if self is IntervalIndex) of tuples of the form (left, right). |

> **See also**
>
> **`Index`**
>
> The base pandas Index type.
>
> **`Interval`**
>
> A bounded slice-like interval; the elements of an IntervalArray.
>
> **`interval_range`**
>
> Function to create a fixed frequency IntervalIndex.
>
> **`cut`**
>
> Bin values into discrete Intervals.
>
> **`qcut`**
>
> Bin values into equal-sized Intervals based on rank or sample quantiles.

**Notes**

See the [user guide](https://pandas.pydata.org/pandas-docs/stable/user_guide/advanced.html#intervalindex) for more.

**Examples**

A new `IntervalArray` can be constructed directly from an array-like of `Interval` objects:

```python
>>> pd.arrays.IntervalArray([pd.Interval(0, 1), pd.Interval(1, 5)])
<IntervalArray>
[(0, 1], (1, 5]]
Length: 2, dtype: interval[int64, right]
```

It may also be constructed using one of the constructor methods: [`IntervalArray.from_arrays()`](pandas.arrays.IntervalArray.from_arrays.md#pandas.arrays.IntervalArray.from_arrays), [`IntervalArray.from_breaks()`](pandas.arrays.IntervalArray.from_breaks.md#pandas.arrays.IntervalArray.from_breaks), and [`IntervalArray.from_tuples()`](pandas.arrays.IntervalArray.from_tuples.md#pandas.arrays.IntervalArray.from_tuples).
