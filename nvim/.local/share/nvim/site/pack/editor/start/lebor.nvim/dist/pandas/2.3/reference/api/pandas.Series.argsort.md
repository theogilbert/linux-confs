[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.argsort

# pandas.Series.argsort

## `Series.argsort(axis=0, kind='quicksort', order=None, stable=None)`

Return the integer indices that would sort the Series values.

Override ndarray.argsort. Argsorts the value, omitting NA/null values, and places the result in the same locations as the non-NA values.

**Parameters:**

**axis** : {0 or ‘index’}

Unused. Parameter needed for compatibility with DataFrame.

**kind** : {‘mergesort’, ‘quicksort’, ‘heapsort’, ‘stable’}, default ‘quicksort’

Choice of sorting algorithm. See [`numpy.sort()`](https://numpy.org/doc/stable/reference/generated/numpy.sort.html#numpy.sort) for more information. ‘mergesort’ and ‘stable’ are the only stable algorithms.

**order** : None

Has no effect but is accepted for compatibility with numpy.

**stable** : None

Has no effect but is accepted for compatibility with numpy.

**Returns:**

**Series\[np.intp\]**

Positions of values within the sort order with -1 indicating nan values.

> **See also**
>
> **[`numpy.ndarray.argsort`](https://numpy.org/doc/stable/reference/generated/numpy.ndarray.argsort.html#numpy.ndarray.argsort)**
>
> Returns the indices that would sort this array.

**Examples**

```python
>>> s = pd.Series([3, 2, 1])
>>> s.argsort()
0    2
1    1
2    0
dtype: int64
```
