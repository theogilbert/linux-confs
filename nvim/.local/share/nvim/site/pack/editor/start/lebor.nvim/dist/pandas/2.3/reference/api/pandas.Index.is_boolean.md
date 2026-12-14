[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.is_boolean

# pandas.Index.is_boolean

## `final Index.is_boolean()`

Check if the Index only consists of booleans.

*Deprecated since version 2.0.0:* Use *pandas.api.types.is_bool_dtype* instead.

**Returns:**

**bool**

Whether or not the Index only consists of booleans.

> **See also**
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
> Check if the Index is of the object dtype (deprecated).
>
> **[`is_categorical`](pandas.Index.is_categorical.md#pandas.Index.is_categorical)**
>
> Check if the Index holds categorical data.
>
> **[`is_interval`](pandas.Index.is_interval.md#pandas.Index.is_interval)**
>
> Check if the Index holds Interval objects (deprecated).

**Examples**

```python
>>> idx = pd.Index([True, False, True])
>>> idx.is_boolean()
True
```

```python
>>> idx = pd.Index(["True", "False", "True"])
>>> idx.is_boolean()
False
```

```python
>>> idx = pd.Index([True, False, "True"])
>>> idx.is_boolean()
False
```
