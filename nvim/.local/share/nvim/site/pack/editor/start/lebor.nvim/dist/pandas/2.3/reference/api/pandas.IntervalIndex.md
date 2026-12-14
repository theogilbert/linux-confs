[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.IntervalIndex

# pandas.IntervalIndex

## `class pandas.IntervalIndex(data, closed=None, dtype=None, copy=False, name=None, verify_integrity=True)`

Immutable index of intervals that are closed on the same side.

**Parameters:**

**data** : array-like (1-dimensional)

Array-like (ndarray, `DateTimeArray`, `TimeDeltaArray`) containing Interval objects from which to build the IntervalIndex.

**closed** : {‘left’, ‘right’, ‘both’, ‘neither’}, default ‘right’

Whether the intervals are closed on the left-side, right-side, both or neither.

**dtype** : dtype or None, default None

If None, dtype will be inferred.

**copy** : bool, default False

Copy the input data.

**name** : object, optional

Name to be stored in the index.

**verify_integrity** : bool, default True

Verify that the IntervalIndex is valid.

**Attributes**

| [`closed`](pandas.IntervalIndex.closed.md#pandas.IntervalIndex.closed) | String describing the inclusive side the intervals. |
| --- | --- |
| [`is_empty`](pandas.IntervalIndex.is_empty.md#pandas.IntervalIndex.is_empty) | Indicates if an interval is empty, meaning it contains no points. |
| [`is_non_overlapping_monotonic`](pandas.IntervalIndex.is_non_overlapping_monotonic.md#pandas.IntervalIndex.is_non_overlapping_monotonic) | Return a boolean whether the IntervalArray is non-overlapping and monotonic. |
| [`is_overlapping`](pandas.IntervalIndex.is_overlapping.md#pandas.IntervalIndex.is_overlapping) | Return True if the IntervalIndex has overlapping intervals, else False. |
| [`values`](pandas.IntervalIndex.values.md#pandas.IntervalIndex.values) | Return an array representing the data in the Index. |

| **left** |  |
| --- | --- |
| **right** |  |
| **mid** |  |
| **length** |  |

**Methods**

| [`from_arrays`](pandas.IntervalIndex.from_arrays.md#pandas.IntervalIndex.from_arrays)(left, right\[, closed, name, ...\]) | Construct from two arrays defining the left and right bounds. |
| --- | --- |
| [`from_tuples`](pandas.IntervalIndex.from_tuples.md#pandas.IntervalIndex.from_tuples)(data\[, closed, name, copy, dtype\]) | Construct an IntervalIndex from an array-like of tuples. |
| [`from_breaks`](pandas.IntervalIndex.from_breaks.md#pandas.IntervalIndex.from_breaks)(breaks\[, closed, name, copy, dtype\]) | Construct an IntervalIndex from an array of splits. |
| [`contains`](pandas.IntervalIndex.contains.md#pandas.IntervalIndex.contains)(\*args, \*\*kwargs) | Check elementwise if the Intervals contain the value. |
| [`overlaps`](pandas.IntervalIndex.overlaps.md#pandas.IntervalIndex.overlaps)(\*args, \*\*kwargs) | Check elementwise if an Interval overlaps the values in the IntervalArray. |
| [`set_closed`](pandas.IntervalIndex.set_closed.md#pandas.IntervalIndex.set_closed)(\*args, \*\*kwargs) | Return an identical IntervalArray closed on the specified side. |
| [`to_tuples`](pandas.IntervalIndex.to_tuples.md#pandas.IntervalIndex.to_tuples)(\*args, \*\*kwargs) | Return an ndarray (if self is IntervalArray) or Index (if self is IntervalIndex) of tuples of the form (left, right). |

> **See also**
>
> **[`Index`](pandas.Index.md#pandas.Index)**
>
> The base pandas Index type.
>
> **[`Interval`](pandas.Interval.md#pandas.Interval)**
>
> A bounded slice-like interval; the elements of an IntervalIndex.
>
> **[`interval_range`](pandas.interval_range.md#pandas.interval_range)**
>
> Function to create a fixed frequency IntervalIndex.
>
> **[`cut`](pandas.cut.md#pandas.cut)**
>
> Bin values into discrete Intervals.
>
> **[`qcut`](pandas.qcut.md#pandas.qcut)**
>
> Bin values into equal-sized Intervals based on rank or sample quantiles.

**Notes**

See the [user guide](https://pandas.pydata.org/pandas-docs/stable/user_guide/advanced.html#intervalindex) for more.

**Examples**

A new `IntervalIndex` is typically constructed using [`interval_range()`](pandas.interval_range.md#pandas.interval_range):

```python
>>> pd.interval_range(start=0, end=5)
IntervalIndex([(0, 1], (1, 2], (2, 3], (3, 4], (4, 5]],
              dtype='interval[int64, right]')
```

It may also be constructed using one of the constructor methods: [`IntervalIndex.from_arrays()`](pandas.IntervalIndex.from_arrays.md#pandas.IntervalIndex.from_arrays), [`IntervalIndex.from_breaks()`](pandas.IntervalIndex.from_breaks.md#pandas.IntervalIndex.from_breaks), and [`IntervalIndex.from_tuples()`](pandas.IntervalIndex.from_tuples.md#pandas.IntervalIndex.from_tuples).

See further examples in the doc strings of `interval_range` and the mentioned constructor methods.
