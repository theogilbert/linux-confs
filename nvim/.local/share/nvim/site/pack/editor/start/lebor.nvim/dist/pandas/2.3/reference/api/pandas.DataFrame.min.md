[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.min

# pandas.DataFrame.min

## `DataFrame.min(axis=0, skipna=True, numeric_only=False, **kwargs)`

Return the minimum of the values over the requested axis.

If you want the *index* of the minimum, use `idxmin`. This is the equivalent of the `numpy.ndarray` method `argmin`.

**Parameters:**

**axis** : {index (0), columns (1)}

Axis for the function to be applied on. For *Series* this parameter is unused and defaults to 0.

For DataFrames, specifying `axis=None` will apply the aggregation across both axes.

*Added in version 2.0.0.*

**skipna** : bool, default True

Exclude NA/null values when computing the result.

**numeric_only** : bool, default False

Include only float, int, boolean columns. Not implemented for Series.

**\*\*kwargs**

Additional keyword arguments to be passed to the function.

**Returns:**

**Series or scalar**

> **See also**
>
> **[`Series.sum`](pandas.Series.sum.md#pandas.Series.sum)**
>
> Return the sum.
>
> **[`Series.min`](pandas.Series.min.md#pandas.Series.min)**
>
> Return the minimum.
>
> **[`Series.max`](pandas.Series.max.md#pandas.Series.max)**
>
> Return the maximum.
>
> **[`Series.idxmin`](pandas.Series.idxmin.md#pandas.Series.idxmin)**
>
> Return the index of the minimum.
>
> **[`Series.idxmax`](pandas.Series.idxmax.md#pandas.Series.idxmax)**
>
> Return the index of the maximum.
>
> **[`DataFrame.sum`](pandas.DataFrame.sum.md#pandas.DataFrame.sum)**
>
> Return the sum over the requested axis.
>
> **[`DataFrame.min`](#pandas.DataFrame.min)**
>
> Return the minimum over the requested axis.
>
> **[`DataFrame.max`](pandas.DataFrame.max.md#pandas.DataFrame.max)**
>
> Return the maximum over the requested axis.
>
> **[`DataFrame.idxmin`](pandas.DataFrame.idxmin.md#pandas.DataFrame.idxmin)**
>
> Return the index of the minimum over the requested axis.
>
> **[`DataFrame.idxmax`](pandas.DataFrame.idxmax.md#pandas.DataFrame.idxmax)**
>
> Return the index of the maximum over the requested axis.

**Examples**

```python
>>> idx = pd.MultiIndex.from_arrays([
...     ['warm', 'warm', 'cold', 'cold'],
...     ['dog', 'falcon', 'fish', 'spider']],
...     names=['blooded', 'animal'])
>>> s = pd.Series([4, 2, 0, 8], name='legs', index=idx)
>>> s
blooded  animal
warm     dog       4
         falcon    2
cold     fish      0
         spider    8
Name: legs, dtype: int64
```

```python
>>> s.min()
0
```
