[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.is_unique

# pandas.Index.is_unique

## `Index.is_unique`

Return if the index has unique values.

**Returns:**

**bool**

> **See also**
>
> **[`Index.has_duplicates`](pandas.Index.has_duplicates.md#pandas.Index.has_duplicates)**
>
> Inverse method that checks if it has duplicate values.

**Examples**

```python
>>> idx = pd.Index([1, 5, 7, 7])
>>> idx.is_unique
False
```

```python
>>> idx = pd.Index([1, 5, 7])
>>> idx.is_unique
True
```

```python
>>> idx = pd.Index(["Watermelon", "Orange", "Apple",
...                 "Watermelon"]).astype("category")
>>> idx.is_unique
False
```

```python
>>> idx = pd.Index(["Orange", "Apple",
...                 "Watermelon"]).astype("category")
>>> idx.is_unique
True
```
