[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.is_object

# pandas.Index.is_object

## `final Index.is_object()`

Check if the Index is of the object dtype.

*Deprecated since version 2.0.0:* Use *pandas.api.types.is_object_dtype* instead.

**Returns:**

**bool**

Whether or not the Index is of the object dtype.

> **See also**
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
> **[`is_categorical`](pandas.Index.is_categorical.md#pandas.Index.is_categorical)**
>
> Check if the Index holds categorical data (deprecated).
>
> **[`is_interval`](pandas.Index.is_interval.md#pandas.Index.is_interval)**
>
> Check if the Index holds Interval objects (deprecated).

**Examples**

```python
>>> idx = pd.Index(["Apple", "Mango", "Watermelon"])
>>> idx.is_object()
True
```

```python
>>> idx = pd.Index(["Apple", "Mango", 2.0])
>>> idx.is_object()
True
```

```python
>>> idx = pd.Index(["Watermelon", "Orange", "Apple",
...                 "Watermelon"]).astype("category")
>>> idx.is_object()
False
```

```python
>>> idx = pd.Index([1.0, 2.0, 3.0, 4.0])
>>> idx.is_object()
False
```
