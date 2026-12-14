[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » [pandas.arrays.IntervalArray](pandas.arrays.IntervalArray.md) » pandas.arrays.IntervalArray.contains

# pandas.arrays.IntervalArray.contains

## `IntervalArray.contains(other)`

Check elementwise if the Intervals contain the value.

Return a boolean mask whether the value is contained in the Intervals of the IntervalArray.

**Parameters:**

**other** : scalar

The value to check whether it is contained in the Intervals.

**Returns:**

**boolean array**

> **See also**
>
> **`Interval.contains`**
>
> Check whether Interval object contains value.
>
> **[`IntervalArray.overlaps`](pandas.arrays.IntervalArray.overlaps.md#pandas.arrays.IntervalArray.overlaps)**
>
> Check if an Interval overlaps the values in the IntervalArray.

**Examples**

```python
>>> intervals = pd.arrays.IntervalArray.from_tuples([(0, 1), (1, 3), (2, 4)])
>>> intervals
<IntervalArray>
[(0, 1], (1, 3], (2, 4]]
Length: 3, dtype: interval[int64, right]
```

```python
>>> intervals.contains(0.5)
array([ True, False, False])
```
