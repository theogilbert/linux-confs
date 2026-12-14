[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.is_categorical

# pandas.Index.is_categorical

## `final Index.is_categorical()`

Check if the Index holds categorical data.

*Deprecated since version 2.0.0:* Use *isinstance(index.dtype, pd.CategoricalDtype)* instead.

**Returns:**

**bool**

True if the Index is categorical.

> **See also**
>
> **[`CategoricalIndex`](pandas.CategoricalIndex.md#pandas.CategoricalIndex)**
>
> Index for categorical data.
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
> **[`is_interval`](pandas.Index.is_interval.md#pandas.Index.is_interval)**
>
> Check if the Index holds Interval objects (deprecated).

**Examples**

```python
>>> idx = pd.Index(["Watermelon", "Orange", "Apple",
...                 "Watermelon"]).astype("category")
>>> idx.is_categorical()
True
```

```python
>>> idx = pd.Index([1, 3, 5, 7])
>>> idx.is_categorical()
False
```

```python
>>> s = pd.Series(["Peter", "Victor", "Elisabeth", "Mar"])
>>> s
0        Peter
1       Victor
2    Elisabeth
3          Mar
dtype: object
>>> s.index.is_categorical()
False
```
