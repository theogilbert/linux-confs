[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.is_interval

# pandas.Index.is_interval

## `final Index.is_interval()`

Check if the Index holds Interval objects.

*Deprecated since version 2.0.0:* Use *isinstance(index.dtype, pd.IntervalDtype)* instead.

**Returns:**

**bool**

Whether or not the Index holds Interval objects.

> **See also**
>
> **[`IntervalIndex`](pandas.IntervalIndex.md#pandas.IntervalIndex)**
>
> Index for Interval objects.
>
> **[`is_boolean`](pandas.Index.is_boolean.md#pandas.Index.is_boolean)**
>
> Check if the Index only consists of booleans (deprecated).
>
> **[`is_integer`](pandas.Index.is_integer.md#pandas.Index.is_integer)**
>
> Check if the Index only consists of integers (deprecated).
>
> **[`is_floating`](pandas.Index.is_floating.md#pandas.Index.is_floating)**
>
> Check if the Index is a floating type (deprecated).
>
> **[`is_numeric`](pandas.Index.is_numeric.md#pandas.Index.is_numeric)**
>
> Check if the Index only consists of numeric data (deprecated).
>
> **[`is_object`](pandas.Index.is_object.md#pandas.Index.is_object)**
>
> Check if the Index is of the object dtype. (deprecated).
>
> **[`is_categorical`](pandas.Index.is_categorical.md#pandas.Index.is_categorical)**
>
> Check if the Index holds categorical data (deprecated).

**Examples**

```python
>>> idx = pd.Index([pd.Interval(left=0, right=5),
...                 pd.Interval(left=5, right=10)])
>>> idx.is_interval()
True
```

```python
>>> idx = pd.Index([1, 3, 5, 7])
>>> idx.is_interval()
False
```
